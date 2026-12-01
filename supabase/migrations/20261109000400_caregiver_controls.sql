-- Caregiver progress, PIN reset and unlink controls.
-- These RPCs are callable only by the trusted learner-api Edge Function.
create or replace function public.mb_caregiver_learner_progress(p_caregiver_id uuid)
returns table (
  learner_id uuid,
  display_name text,
  grade smallint,
  linked_since timestamptz,
  total_attempts bigint,
  correct_attempts bigint,
  accuracy_percent numeric,
  last_activity timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  select l.id, l.display_name, l.grade, cl.created_at,
    count(a.id)::bigint,
    count(a.id) filter (where a.is_correct)::bigint,
    case when count(a.id)=0 then 0::numeric
      else round(100.0 * count(a.id) filter (where a.is_correct) / count(a.id), 1) end,
    max(a.submitted_at)
  from public.caregiver_learners cl
  join public.learners l on l.id=cl.learner_id
  left join public.attempts a on a.learner_id=l.id
  where cl.caregiver_id=p_caregiver_id and cl.status='Active' and l.status='Active'
  group by l.id,l.display_name,l.grade,cl.created_at
  order by cl.created_at desc;
$$;

create or replace function public.mb_caregiver_reset_learner_pin(
  p_caregiver_id uuid, p_learner_id uuid, p_pin_hash text
) returns boolean
language plpgsql security definer set search_path = ''
as $$
begin
  if p_pin_hash is null or p_pin_hash not like '$argon2id$%' then
    raise exception 'Invalid PIN hash';
  end if;
  if not exists (
    select 1 from public.caregiver_learners cl
    where cl.caregiver_id=p_caregiver_id and cl.learner_id=p_learner_id and cl.status='Active'
  ) then raise exception 'Learner link unavailable'; end if;
  update public.learners set pin_hash=p_pin_hash, pin_changed_at=now(),
    pin_failed_attempts=0,pin_locked_until=null,
    learner_session_token_hash=null,learner_session_expires_at=null,learner_session_last_seen_at=null
  where id=p_learner_id and status='Active';
  return found;
end;
$$;

create or replace function public.mb_caregiver_unlink_learner(
  p_caregiver_id uuid, p_learner_id uuid
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare v_updated integer;
begin
  update public.caregiver_learners set status='Unlinked',pairing_code_hash=null,code_expires_at=null,
    pairing_failed_attempts=0,pairing_locked_until=null
  where caregiver_id=p_caregiver_id and learner_id=p_learner_id and status='Active';
  get diagnostics v_updated=row_count;
  if v_updated=0 then return false; end if;
  -- Revoke any active learner session when a caregiver unlinks the learner.
  update public.learners set learner_session_token_hash=null,learner_session_expires_at=null,
    learner_session_last_seen_at=null where id=p_learner_id;
  return true;
end;
$$;

revoke all on function public.mb_caregiver_learner_progress(uuid) from public,anon,authenticated;
revoke all on function public.mb_caregiver_reset_learner_pin(uuid,uuid,text) from public,anon,authenticated;
revoke all on function public.mb_caregiver_unlink_learner(uuid,uuid) from public,anon,authenticated;
grant execute on function public.mb_caregiver_learner_progress(uuid) to service_role;
grant execute on function public.mb_caregiver_reset_learner_pin(uuid,uuid,text) to service_role;
grant execute on function public.mb_caregiver_unlink_learner(uuid,uuid) to service_role;

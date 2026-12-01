-- Redeem pairing and issue the first learner session in one transaction.
create or replace function public.mb_redeem_pairing_session(
  p_code_digest text,p_pin_hash text,p_token_digest text
)
returns table(learner_id uuid,display_name text,grade smallint,expires_at timestamptz)
language plpgsql security definer set search_path = ''
as $$
declare v_link public.caregiver_learners%rowtype; v_learner public.learners%rowtype; v_expiry timestamptz:=now()+interval '12 hours';
begin
  if p_code_digest !~ '^[0-9a-f]{64}$'
    or p_token_digest !~ '^[0-9a-f]{64}$'
    or p_pin_hash not like '$argon2id$%' then
    raise exception 'Invalid pairing request';
  end if;
  select * into v_link from public.caregiver_learners cl
  where cl.pairing_code_digest=p_code_digest and cl.status='Active'
  for update;
  if not found or v_link.code_expires_at is null or v_link.code_expires_at<=now()
    or (v_link.pairing_locked_until is not null and v_link.pairing_locked_until>now()) then
    raise exception 'Pairing code invalid or expired';
  end if;
  select * into v_learner from public.learners l
  where l.id=v_link.learner_id and l.status='Active'
  for update;
  if not found or v_learner.pin_hash is not null then raise exception 'Pairing code invalid or expired'; end if;
  update public.learners set pin_hash=p_pin_hash,pin_changed_at=now(),
    pin_failed_attempts=0,pin_locked_until=null,
    learner_session_token_hash=p_token_digest,
    learner_session_expires_at=v_expiry,learner_session_last_seen_at=now()
  where id=v_learner.id;
  update public.caregiver_learners set pairing_code_digest=null,code_expires_at=null,
    pairing_failed_attempts=0,pairing_locked_until=null where id=v_link.id;
  return query select v_learner.id,v_learner.display_name,v_learner.grade,v_expiry;
end;
$$;
revoke all on function public.mb_redeem_pairing_session(text,text,text) from public,anon,authenticated;
grant execute on function public.mb_redeem_pairing_session(text,text,text) to service_role;

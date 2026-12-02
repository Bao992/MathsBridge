begin;

create or replace function public.mb_issue_learner_session(
  p_learner_id uuid,
  p_token_digest text
)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_expiry timestamptz := now() + interval '12 hours';
begin
  if p_token_digest !~ '^[0-9a-f]{64}$' then
    raise exception 'Invalid session';
  end if;

  update public.learners l
  set learner_session_token_hash = p_token_digest,
      learner_session_expires_at = v_expiry,
      learner_session_last_seen_at = now(),
      pin_failed_attempts = 0,
      pin_locked_until = null
  where l.id = p_learner_id
    and l.status = 'Active'
    and l.pin_hash is not null
    and (
      l.pin_locked_until is null
      or l.pin_locked_until <= now()
    )
    and exists (
      select 1
      from public.caregiver_learners cl
      where cl.learner_id = l.id
        and cl.status = 'Active'
    );

  if not found then
    raise exception 'Learner unavailable';
  end if;

  return v_expiry;
end;
$function$;

revoke all on function public.mb_issue_learner_session(uuid, text)
  from public, anon, authenticated;

grant execute on function public.mb_issue_learner_session(uuid, text)
  to service_role;

commit;

begin;

create or replace function public.mb_revoke_learner_session(
  p_learner_id uuid,
  p_token_digest text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_revoked boolean;
begin
  if p_token_digest !~ '^[0-9a-f]{64}$' then
    raise exception 'Invalid session';
  end if;

  update public.learners
  set learner_session_token_hash = null,
      learner_session_expires_at = null,
      learner_session_last_seen_at = null
  where id = p_learner_id
    and learner_session_token_hash = p_token_digest;

  v_revoked := found;
  return v_revoked;
end;
$function$;

revoke all on function public.mb_revoke_learner_session(uuid, text)
  from public, anon, authenticated;

grant execute on function public.mb_revoke_learner_session(uuid, text)
  to service_role;

-- Remove the older function that could revoke any current session by learner ID.
drop function public.mb_revoke_learner_session(uuid);

commit;

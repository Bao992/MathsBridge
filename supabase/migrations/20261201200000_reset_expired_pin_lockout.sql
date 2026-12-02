begin;

create or replace function public.mb_record_pin_failure(
  p_learner_id uuid
)
returns table(
  failed_attempts smallint,
  locked_until timestamptz
)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_attempts smallint;
  v_locked_until timestamptz;
  v_new_lock timestamptz;
begin
  select l.pin_failed_attempts, l.pin_locked_until
  into v_attempts, v_locked_until
  from public.learners l
  where l.id = p_learner_id
    and l.status = 'Active'
  for update;

  if not found then
    raise exception 'Learner unavailable';
  end if;

  -- Do not extend an existing active lockout.
  if v_locked_until is not null
     and v_locked_until > now() then
    return query select v_attempts, v_locked_until;
    return;
  end if;

  -- Start a fresh attempt window after lockout expiry.
  if v_locked_until is not null
     and v_locked_until <= now() then
    v_attempts := 0;
  end if;

  v_attempts := least(coalesce(v_attempts, 0) + 1, 5);

  v_new_lock := case
    when v_attempts >= 5
      then now() + interval '15 minutes'
    else null
  end;

  update public.learners
  set pin_failed_attempts = v_attempts,
      pin_locked_until = v_new_lock
  where id = p_learner_id;

  return query select v_attempts, v_new_lock;
end;
$function$;

revoke all on function public.mb_record_pin_failure(uuid)
  from public, anon, authenticated;

grant execute on function public.mb_record_pin_failure(uuid)
  to service_role;

commit;

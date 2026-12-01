-- MathsBridge: stable pairing identity and failed-code lockout.
-- Apply only to the local Supabase database after reviewing this migration.
-- The pairing ID is an identifier, not a secret; the 8-character code remains the secret.

begin;

-- Return the caregiver_learner relationship ID so the learner can submit it
-- alongside the secret code. Drop is required because the table return shape changes.
drop function if exists public.mb_create_learner_pairing(uuid, text, smallint, text);

create function public.mb_create_learner_pairing(
  p_caregiver_id uuid,
  p_display_name text,
  p_grade smallint,
  p_code_digest text
)
returns table(
  pairing_id uuid,
  learner_id uuid,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_learner uuid;
  v_pairing uuid;
  v_expiry timestamptz := now() + interval '24 hours';
begin
  if p_caregiver_id is null
    or p_code_digest is null
    or p_code_digest !~ '^[0-9a-f]{64}$'
    or p_display_name is null
    or char_length(btrim(p_display_name)) not between 1 and 60
    or p_grade is null
    or p_grade not between 4 and 7 then
    raise exception 'Invalid learner details';
  end if;

  if not exists (
    select 1
    from public.caregivers c
    where c.id = p_caregiver_id
      and c.privacy_notice_accepted_at is not null
      and c.privacy_notice_version is not null
  ) then
    raise exception 'Caregiver consent required';
  end if;

  insert into public.learners(display_name, grade)
  values (btrim(p_display_name), p_grade)
  returning id into v_learner;

  insert into public.caregiver_learners(
    caregiver_id,
    learner_id,
    pairing_code_digest,
    code_expires_at,
    status
  )
  values (
    p_caregiver_id,
    v_learner,
    p_code_digest,
    v_expiry,
    'Active'
  )
  returning id into v_pairing;

  return query select v_pairing, v_learner, v_expiry;
end;
$function$;

revoke all on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  from public, anon, authenticated;
grant execute on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  to service_role;

-- Change the redemption RPC to require the stable pairing relationship ID.
drop function if exists public.mb_redeem_pairing_session(text, text, text);

create function public.mb_redeem_pairing_session(
  p_pairing_id uuid,
  p_code_digest text,
  p_pin_hash text,
  p_token_digest text
)
returns table(
  learner_id uuid,
  display_name text,
  grade smallint,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_link public.caregiver_learners%rowtype;
  v_learner public.learners%rowtype;
  v_attempts smallint;
  v_expiry timestamptz := now() + interval '12 hours';
begin
  if p_pairing_id is null
    or p_code_digest is null
    or p_code_digest !~ '^[0-9a-f]{64}$'
    or p_token_digest is null
    or p_token_digest !~ '^[0-9a-f]{64}$'
    or p_pin_hash is null
    or p_pin_hash not like '$argon2id$%' then
    raise exception 'Invalid pairing request';
  end if;

  -- Lock the exact pairing row so concurrent guesses cannot race the counter.
  select *
  into v_link
  from public.caregiver_learners cl
  where cl.id = p_pairing_id
    and cl.status = 'Active'
  for update;

  if not found
    or v_link.code_expires_at is null
    or v_link.code_expires_at <= now()
    or (v_link.pairing_locked_until is not null and v_link.pairing_locked_until > now()) then
    return;
  end if;

  -- A wrong code increments the selected pairing's counter. Returning no rows
  -- (rather than raising) is deliberate: it allows the update to commit.
  if v_link.pairing_code_digest is distinct from p_code_digest then
    if v_link.pairing_locked_until is not null
      and v_link.pairing_locked_until <= now() then
      v_attempts := 0;
    else
      v_attempts := v_link.pairing_failed_attempts;
    end if;

    v_attempts := least(v_attempts + 1, 5);

    update public.caregiver_learners
    set pairing_failed_attempts = v_attempts,
        pairing_locked_until = case
          when v_attempts >= 5 then now() + interval '15 minutes'
          else null
        end
    where id = v_link.id;

    return;
  end if;

  select *
  into v_learner
  from public.learners l
  where l.id = v_link.learner_id
    and l.status = 'Active'
  for update;

  if not found or v_learner.pin_hash is not null then
    return;
  end if;

  update public.learners
  set pin_hash = p_pin_hash,
      pin_changed_at = now(),
      pin_failed_attempts = 0,
      pin_locked_until = null,
      learner_session_token_hash = p_token_digest,
      learner_session_expires_at = v_expiry,
      learner_session_last_seen_at = now()
  where id = v_learner.id;

  update public.caregiver_learners
  set pairing_code_digest = null,
      code_expires_at = null,
      pairing_failed_attempts = 0,
      pairing_locked_until = null
  where id = v_link.id;

  return query
  select v_learner.id, v_learner.display_name, v_learner.grade, v_expiry;
end;
$function$;

revoke all on function public.mb_redeem_pairing_session(uuid, text, text, text)
  from public, anon, authenticated;
grant execute on function public.mb_redeem_pairing_session(uuid, text, text, text)
  to service_role;

commit;

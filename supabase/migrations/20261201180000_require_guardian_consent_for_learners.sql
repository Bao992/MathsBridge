-- MathsBridge Phase 2: require a guardian-attested receipt for consent checks
-- and learner creation. Earlier non-attested receipts remain historical only.
-- Re-versioned to follow the locally applied 1300/1400 migrations.
-- REVIEW ONLY: do not apply until the 1500-1800 sequence is reviewed and tested.

begin;

create or replace function public.mb_has_current_privacy_consent(p_caregiver_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $function$
  select exists (
    select 1
    from private.caregiver_consent_receipts r
    where r.caregiver_id = p_caregiver_id
      and r.notice_version = 'mathsbridge-privacy-notice-v1'
      and r.guardian_attested is true
  );
$function$;

revoke all on function public.mb_has_current_privacy_consent(uuid)
  from public, anon, authenticated;
grant execute on function public.mb_has_current_privacy_consent(uuid)
  to service_role;

create or replace function public.mb_create_learner_pairing(
  p_caregiver_id uuid, p_display_name text, p_grade smallint, p_code_digest text
)
returns table(pairing_id uuid, learner_id uuid, expires_at timestamptz)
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
    from private.caregiver_consent_receipts r
    where r.caregiver_id = p_caregiver_id
      and r.notice_version = 'mathsbridge-privacy-notice-v1'
      and r.guardian_attested is true
  ) then
    raise exception 'Current guardian-attested caregiver consent required';
  end if;

  insert into public.learners(display_name, grade)
  values (btrim(p_display_name), p_grade)
  returning id into v_learner;

  insert into public.caregiver_learners(
    caregiver_id, learner_id, pairing_code_digest, code_expires_at, status
  ) values (
    p_caregiver_id, v_learner, p_code_digest, v_expiry, 'Active'
  ) returning id into v_pairing;

  return query select v_pairing, v_learner, v_expiry;
end;
$function$;

revoke all on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  from public, anon, authenticated;
grant execute on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  to service_role;

commit;

-- Record affirmative Privacy Notice acceptance through an authenticated action.
-- Client-supplied signup metadata is not evidence of consent.
-- Apply only to the dedicated local/development database after review.

begin;

create table if not exists private.caregiver_consent_receipts (
  id uuid primary key default gen_random_uuid(),
  caregiver_id uuid not null references public.caregivers(id) on delete cascade,
  notice_version text not null,
  guardian_attested boolean not null default false,
  accepted_at timestamptz not null default now(),
  source text not null default 'authenticated_app_action'
    check (source = 'authenticated_app_action')
);

revoke all on private.caregiver_consent_receipts from public, anon, authenticated;
create index if not exists caregiver_consent_receipts_caregiver_time_idx
  on private.caregiver_consent_receipts(caregiver_id, accepted_at desc);

-- Auth signup metadata is user-controlled. Never derive consent from it.
create or replace function public.handle_new_caregiver()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  insert into public.caregivers (
    id,
    full_name,
    email,
    privacy_notice_accepted_at,
    privacy_notice_version
  )
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), 'Caregiver'),
    lower(new.email),
    null,
    null
  )
  on conflict (id) do update
    set email = excluded.email;

  return new;
end;
$function$;

-- This RPC is called only after the signed-in caregiver affirmatively accepts
-- the currently displayed notice in the application UI.
create or replace function public.mb_accept_privacy_notice(
  p_notice_version text,
  p_guardian_attested boolean
)
returns table(accepted_at timestamptz, notice_version text)
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_caregiver uuid := auth.uid();
  v_accepted_at timestamptz := now();
  v_version constant text := 'mathsbridge-privacy-notice-v1';
begin
  if v_caregiver is null then
    raise exception 'Caregiver authentication required';
  end if;

  if p_notice_version is distinct from v_version then
    raise exception 'Privacy Notice version is not current';
  end if;

  if p_guardian_attested is distinct from true then
    raise exception 'Adult parent or legal guardian attestation is required';
  end if;

  update public.caregivers
  set privacy_notice_accepted_at = v_accepted_at,
      privacy_notice_version = v_version
  where id = v_caregiver;

  if not found then
    raise exception 'Caregiver profile unavailable';
  end if;

  insert into private.caregiver_consent_receipts (
    caregiver_id,
    notice_version,
    guardian_attested,
    accepted_at
  )
  values (v_caregiver, v_version, true, v_accepted_at);

  return query select v_accepted_at, v_version;
end;
$function$;

revoke all on function public.mb_accept_privacy_notice(text, boolean)
  from public, anon;
grant execute on function public.mb_accept_privacy_notice(text, boolean)
  to authenticated;

-- Learner creation requires a server-recorded acceptance receipt, not metadata.
create or replace function public.mb_create_learner_pairing(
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
    from private.caregiver_consent_receipts r
    where r.caregiver_id = p_caregiver_id
      and r.notice_version = 'mathsbridge-privacy-notice-v1'
  ) then
    raise exception 'Caregiver consent required';
  end if;

  insert into public.learners(display_name, grade)
  values (btrim(p_display_name), p_grade)
  returning id into v_learner;

  insert into public.caregiver_learners(
    caregiver_id, learner_id, pairing_code_digest, code_expires_at, status
  )
  values (p_caregiver_id, v_learner, p_code_digest, v_expiry, 'Active')
  returning id into v_pairing;

  return query select v_pairing, v_learner, v_expiry;
end;
$function$;

revoke all on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  from public, anon, authenticated;
grant execute on function public.mb_create_learner_pairing(uuid, text, smallint, text)
  to service_role;

commit;

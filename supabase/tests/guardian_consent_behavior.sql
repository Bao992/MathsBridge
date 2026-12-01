-- Behavioural integration checks for server-recorded guardian consent.
-- Run only against a disposable database after applying all migrations.
-- Every fixture is rolled back; no persistent test user or learner is created.

begin;

do $$
declare
  v_caregiver uuid := gen_random_uuid();
  v_pairing_count integer;
  v_learner_count integer;
  v_receipt_count integer;
  v_pairing_id uuid;
  v_learner_id uuid;
  v_expiry timestamptz;
begin
  -- Deliberately spoof consent in user-controlled signup metadata. The Auth
  -- trigger must ignore it and must not create a consent receipt.
  insert into auth.users (
    id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  ) values (
    v_caregiver, 'authenticated', 'authenticated',
    'guardian-consent-test-' || v_caregiver::text || '@example.invalid',
    '', now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Disposable Test Guardian","privacy_notice_accepted":"true","privacy_notice_version":"mathsbridge-privacy-notice-v1"}'::jsonb,
    now(), now()
  );

  if not exists (
    select 1 from public.caregivers c
    where c.id = v_caregiver
      and c.privacy_notice_accepted_at is null
      and c.privacy_notice_version is null
  ) then
    raise exception 'Signup metadata incorrectly established caregiver consent';
  end if;

  select count(*) into v_receipt_count
  from private.caregiver_consent_receipts r
  where r.caregiver_id = v_caregiver;

  if v_receipt_count <> 0 then
    raise exception 'Signup metadata created a consent receipt';
  end if;

  -- Exercise the authenticated caregiver RPC with a JWT subject.
  perform set_config('request.jwt.claim.sub', v_caregiver::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';

  begin
    perform * from public.mb_accept_privacy_notice(
      'mathsbridge-privacy-notice-v1', false
    );
    raise exception 'Consent RPC accepted a missing guardian attestation';
  exception
    when raise_exception then
      if sqlerrm = 'Consent RPC accepted a missing guardian attestation' then
        raise;
      end if;
      if position('attestation is required' in sqlerrm) = 0 then
        raise exception 'Unexpected rejection for false guardian attestation: %', sqlerrm;
      end if;
  end;

  begin
    perform * from public.mb_accept_privacy_notice(
      'outdated-privacy-notice', true
    );
    raise exception 'Consent RPC accepted an obsolete notice version';
  exception
    when raise_exception then
      if sqlerrm = 'Consent RPC accepted an obsolete notice version' then
        raise;
      end if;
      if position('not current' in sqlerrm) = 0 then
        raise exception 'Unexpected rejection for obsolete notice: %', sqlerrm;
      end if;
  end;

  execute 'reset role';

  -- The privileged learner-creation boundary must reject a caregiver who has
  -- no server-recorded guardian-attested receipt.
  execute 'set local role service_role';
  begin
    perform * from public.mb_create_learner_pairing(
      v_caregiver, 'Must Not Be Created', 4::smallint,
      repeat('a', 64)
    );
    raise exception 'Learner creation succeeded without guardian consent';
  exception
    when raise_exception then
      if sqlerrm = 'Learner creation succeeded without guardian consent' then
        raise;
      end if;
      if position('guardian-attested' in sqlerrm) = 0 then
        raise exception 'Unexpected learner-creation rejection: %', sqlerrm;
      end if;
  end;
  execute 'reset role';

  -- Explicit affirmative attestation records a private receipt.
  execute 'set local role authenticated';
  perform * from public.mb_accept_privacy_notice(
    'mathsbridge-privacy-notice-v1', true
  );
  execute 'reset role';

  select count(*) into v_receipt_count
  from private.caregiver_consent_receipts r
  where r.caregiver_id = v_caregiver
    and r.notice_version = 'mathsbridge-privacy-notice-v1'
    and r.guardian_attested is true;

  if v_receipt_count <> 1 then
    raise exception 'Affirmative guardian attestation did not create exactly one receipt';
  end if;

  execute 'set local role service_role';
  if not public.mb_has_current_privacy_consent(v_caregiver) then
    raise exception 'Current consent check did not recognise guardian-attested receipt';
  end if;

  select p.pairing_id, p.learner_id, p.expires_at
    into v_pairing_id, v_learner_id, v_expiry
  from public.mb_create_learner_pairing(
    v_caregiver, 'Approved Test Learner', 4::smallint, repeat('b', 64)
  ) p;

  if v_pairing_id is null or v_learner_id is null or v_expiry <= now() then
    raise exception 'Learner pairing did not return a valid identity and expiry';
  end if;

  select count(*) into v_pairing_count
  from public.caregiver_learners cl
  where cl.id = v_pairing_id
    and cl.caregiver_id = v_caregiver
    and cl.learner_id = v_learner_id
    and cl.status = 'Active';

  select count(*) into v_learner_count
  from public.learners l
  where l.id = v_learner_id
    and l.display_name = 'Approved Test Learner'
    and l.grade = 4;

  if v_pairing_count <> 1 or v_learner_count <> 1 then
    raise exception 'Guardian-approved learner and pairing were not persisted consistently';
  end if;

  execute 'reset role';
end;
$$;

rollback;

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
  v_attempt smallint;
  v_other_caregiver uuid;
  v_lockout_pairing uuid;
  v_lockout_learner uuid;
  v_expired_pairing uuid;
  v_expired_learner uuid;
  v_attempt_number integer;
  v_result_count integer;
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

  -- A receipt without affirmative guardian attestation must not satisfy the
  -- consent-status check or authorize learner creation.
  insert into private.caregiver_consent_receipts (
    caregiver_id, notice_version, guardian_attested, accepted_at
  ) values (
    v_caregiver, 'mathsbridge-privacy-notice-v1', false, now()
  );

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
      'mathsbridge-privacy-notice-v1', null
    );
    raise exception 'Consent RPC accepted a null guardian attestation';
  exception
    when raise_exception then
      if sqlerrm = 'Consent RPC accepted a null guardian attestation' then
        raise;
      end if;
      if position('attestation is required' in sqlerrm) = 0 then
        raise exception 'Unexpected rejection for null guardian attestation: %', sqlerrm;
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
  if public.mb_has_current_privacy_consent(v_caregiver) then
    raise exception 'Non-attested consent receipt satisfied current-consent status';
  end if;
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

  -- Wrong pairing attempts are counted against the stable pairing identity.
  perform * from public.mb_redeem_pairing_session(
    v_pairing_id, repeat('d', 64), '$argon2id$test-pin-hash', repeat('c', 64)
  );
  select pairing_failed_attempts into v_attempt
  from public.caregiver_learners where id = v_pairing_id;
  if v_attempt <> 1 then
    raise exception 'Incorrect pairing code did not increment the failure counter';
  end if;

  -- Correct redemption is one-time, installs a PIN hash and issues a scoped session.
  select count(*) into v_result_count
  from public.mb_redeem_pairing_session(
    v_pairing_id, repeat('b', 64), '$argon2id$test-pin-hash', repeat('c', 64)
  );
  if v_result_count <> 1 then
    raise exception 'Valid pairing code did not redeem successfully';
  end if;

  if not exists (
    select 1 from public.learners
    where id = v_learner_id
      and pin_hash = '$argon2id$test-pin-hash'
      and learner_session_token_hash = repeat('c', 64)
      and learner_session_expires_at > now()
  ) then
    raise exception 'Pairing redemption did not establish PIN and learner session';
  end if;

  if exists (
    select 1 from public.caregiver_learners
    where id = v_pairing_id and pairing_code_digest is not null
  ) then
    raise exception 'Redeemed pairing code was not consumed';
  end if;

  -- A second redemption of the same pairing must not create another session.
  select count(*) into v_result_count
  from public.mb_redeem_pairing_session(
    v_pairing_id, repeat('b', 64), '$argon2id$replay-test-pin', repeat('1', 64)
  );
  if v_result_count <> 0 then
    raise exception 'A consumed pairing code was redeemed a second time';
  end if;
  if not exists (
    select 1 from public.learners
    where id = v_learner_id
      and learner_session_token_hash = repeat('c', 64)
      and pin_hash = '$argon2id$test-pin-hash'
  ) then
    raise exception 'Second redemption changed the established learner session or PIN';
  end if;

  -- An expired code must not install a PIN or issue a learner session.
  select p.pairing_id, p.learner_id
    into v_expired_pairing, v_expired_learner
  from public.mb_create_learner_pairing(
    v_caregiver, 'Expired Pairing Test Learner', 4::smallint, repeat('2', 64)
  ) p;
  update public.caregiver_learners
  set code_expires_at = now() - interval '1 minute'
  where id = v_expired_pairing;

  select count(*) into v_result_count
  from public.mb_redeem_pairing_session(
    v_expired_pairing, repeat('2', 64), '$argon2id$expired-test-pin', repeat('3', 64)
  );
  if v_result_count <> 0 then
    raise exception 'An expired pairing code was redeemed';
  end if;
  if not exists (
    select 1 from public.learners
    where id = v_expired_learner
      and pin_hash is null
      and learner_session_token_hash is null
  ) then
    raise exception 'Expired pairing installed a PIN or learner session';
  end if;

  if (select count(*) from public.mb_validate_learner_session(repeat('c', 64))) <> 1 then
    raise exception 'Newly issued learner session could not be validated';
  end if;

  -- Idle learner sessions expire after the inactivity window.
  update public.learners
  set learner_session_last_seen_at = now() - interval '31 minutes'
  where id = v_learner_id;
  begin
    perform * from public.mb_validate_learner_session(repeat('c', 64));
    raise exception 'Inactive learner session remained valid beyond its timeout';
  exception
    when raise_exception then
      if sqlerrm = 'Inactive learner session remained valid beyond its timeout' then raise; end if;
      if position('session expired' in lower(sqlerrm)) = 0 then raise; end if;
  end;
  perform public.mb_issue_learner_session(v_learner_id, repeat('f', 64));

  -- Five incorrect guesses lock the specific pairing for the cooldown period.
  select p.pairing_id, p.learner_id
    into v_lockout_pairing, v_lockout_learner
  from public.mb_create_learner_pairing(
    v_caregiver, 'Lockout Test Learner', 4::smallint, repeat('9', 64)
  ) p;
  for v_attempt_number in 1..5 loop
    perform * from public.mb_redeem_pairing_session(
      v_lockout_pairing, repeat('8', 64), '$argon2id$lockout-test', repeat('7', 64)
    );
  end loop;
  if not exists (
    select 1 from public.caregiver_learners
    where id = v_lockout_pairing
      and pairing_failed_attempts = 5
      and pairing_locked_until > now()
  ) then
    raise exception 'Five failed pairing attempts did not activate the lockout';
  end if;
  if (select count(*) from public.mb_redeem_pairing_session(
    v_lockout_pairing, repeat('9', 64), '$argon2id$lockout-test', repeat('6', 64)
  )) <> 0 then
    raise exception 'A locked pairing accepted the correct code during cooldown';
  end if;

  -- A caregiver PIN reset must invalidate every existing learner session.
  if not public.mb_caregiver_reset_learner_pin(
    v_caregiver, v_learner_id, '$argon2id$reset-pin-hash'
  ) then
    raise exception 'Caregiver PIN reset did not update the linked learner';
  end if;
  if exists (
    select 1 from public.learners
    where id = v_learner_id and learner_session_token_hash is not null
  ) then
    raise exception 'Caregiver PIN reset did not revoke the old learner session';
  end if;

  begin
    perform * from public.mb_validate_learner_session(repeat('f', 64));
    raise exception 'Old learner session remained valid after PIN reset';
  exception
    when raise_exception then
      if sqlerrm = 'Old learner session remained valid after PIN reset' then raise; end if;
      if position('session expired' in lower(sqlerrm)) = 0 then raise; end if;
  end;

  -- Session revocation is also enforced when the caregiver unlinks the learner.
  perform public.mb_issue_learner_session(v_learner_id, repeat('e', 64));
  if not public.mb_caregiver_unlink_learner(v_caregiver, v_learner_id) then
    raise exception 'Caregiver could not unlink their own learner';
  end if;
  if exists (
    select 1 from public.learners
    where id = v_learner_id and learner_session_token_hash is not null
  ) or exists (
    select 1 from public.caregiver_learners
    where id = v_pairing_id and status <> 'Unlinked'
  ) then
    raise exception 'Unlinking did not revoke the learner session and link';
  end if;

  begin
    perform * from public.mb_validate_learner_session(repeat('e', 64));
    raise exception 'Unlinked learner session remained valid';
  exception
    when raise_exception then
      if sqlerrm = 'Unlinked learner session remained valid' then raise; end if;
      if position('session expired' in lower(sqlerrm)) = 0 then raise; end if;
  end;

  -- An unrelated caregiver must not be able to unlink another caregiver's learner.
  v_other_caregiver := gen_random_uuid();
  if public.mb_caregiver_unlink_learner(v_other_caregiver, v_learner_id) then
    raise exception 'Unrelated caregiver unlinked another caregiver learner';
  end if;

  execute 'reset role';
end;
$$;

rollback;

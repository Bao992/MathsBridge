-- Prove learner creation rolls back if caregiver-link creation fails.
-- Run as the database owner against a disposable database.
-- The surrounding transaction is rolled back; no persistent test data remains.

BEGIN;

DO $$
DECLARE
  v_caregiver uuid := gen_random_uuid();
  v_before integer;
  v_after integer;
BEGIN
  INSERT INTO auth.users (
    id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  ) VALUES (
    v_caregiver, 'authenticated', 'authenticated',
    'pairing-atomicity-' || v_caregiver::text || '@example.invalid',
    '', now(), '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Atomicity Test Guardian","privacy_notice_accepted":"true"}'::jsonb,
    now(), now()
  );

  INSERT INTO private.caregiver_consent_receipts (
    caregiver_id, notice_version, guardian_attested, accepted_at
  ) VALUES (
    v_caregiver, 'mathsbridge-privacy-notice-v1', true, now()
  );

  SELECT count(*) INTO v_before FROM public.learners;

  EXECUTE $ddl$
    CREATE FUNCTION public.mb_test_fail_pairing_link_insert()
    RETURNS trigger
    LANGUAGE plpgsql
    AS $trigger$
    BEGIN
      RAISE EXCEPTION 'forced test failure during caregiver-link insert';
    END;
    $trigger$
  $ddl$;

  EXECUTE $ddl$
    CREATE TRIGGER mb_test_fail_pairing_link_insert
    BEFORE INSERT ON public.caregiver_learners
    FOR EACH ROW EXECUTE FUNCTION public.mb_test_fail_pairing_link_insert()
  $ddl$;

  BEGIN
    PERFORM *
    FROM public.mb_create_learner_pairing(
      v_caregiver, 'Atomicity Test Learner', 4::smallint, repeat('a', 64)
    );

    RAISE EXCEPTION 'pairing creation unexpectedly succeeded';
  EXCEPTION
    WHEN raise_exception THEN
      IF SQLERRM = 'pairing creation unexpectedly succeeded' THEN
        RAISE;
      END IF;

      IF position('forced test failure' IN SQLERRM) = 0 THEN
        RAISE EXCEPTION 'unexpected pairing failure: %', SQLERRM;
      END IF;
  END;

  EXECUTE 'DROP TRIGGER mb_test_fail_pairing_link_insert ON public.caregiver_learners';
  EXECUTE 'DROP FUNCTION public.mb_test_fail_pairing_link_insert()';

  SELECT count(*) INTO v_after FROM public.learners;

  IF v_after <> v_before THEN
    RAISE EXCEPTION 'failed pairing left an orphan learner (before %, after %)', v_before, v_after;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.caregiver_learners
    WHERE caregiver_id = v_caregiver
  ) THEN
    RAISE EXCEPTION 'failed pairing left a caregiver-link row';
  END IF;
END;
$$;

ROLLBACK;

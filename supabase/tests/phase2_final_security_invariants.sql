-- Final consent and learner ACL invariants.
-- Run after all migrations on a disposable database.

DO $$
DECLARE
  v_signup_definition text;
  v_accept_definition text;
  v_attested_not_null boolean;
BEGIN
  IF to_regprocedure('public.mb_accept_privacy_notice(text)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy one-argument consent RPC remains callable';
  END IF;

  IF to_regprocedure('public.mb_accept_privacy_notice(text,boolean)') IS NULL THEN
    RAISE EXCEPTION 'Guardian-attested consent RPC is missing';
  END IF;

  v_accept_definition := pg_get_functiondef(
    'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
  );
  IF position('p_guardian_attested' IN v_accept_definition) = 0
    OR position('IS DISTINCT FROM TRUE' IN upper(v_accept_definition)) = 0 THEN
    RAISE EXCEPTION 'Consent RPC does not reject absent/false guardian attestation';
  END IF;

  SELECT is_nullable = 'NO'
    INTO v_attested_not_null
  FROM information_schema.columns
  WHERE table_schema = 'private'
    AND table_name = 'caregiver_consent_receipts'
    AND column_name = 'guardian_attested';

  IF v_attested_not_null IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Consent receipt guardian_attested must be NOT NULL';
  END IF;

  IF position('guardian_attested' IN pg_get_functiondef(
    'public.mb_create_learner_pairing(uuid,text,smallint,text)'::regprocedure
  )) = 0 THEN
    RAISE EXCEPTION 'Learner creation does not require guardian attestation';
  END IF;

  IF position('guardian_attested' IN pg_get_functiondef(
    'public.mb_has_current_privacy_consent(uuid)'::regprocedure
  )) = 0 THEN
    RAISE EXCEPTION 'Current consent check does not require guardian attestation';
  END IF;

  v_signup_definition := pg_get_functiondef(
    'public.handle_new_caregiver()'::regprocedure
  );

  IF position('privacy_notice_accepted_at' IN v_signup_definition) = 0
    OR position('privacy_notice_version' IN v_signup_definition) = 0
    OR position('NULL' IN upper(v_signup_definition)) = 0 THEN
    RAISE EXCEPTION 'Caregiver signup trigger must explicitly initialize consent as absent';
  END IF;

  IF has_table_privilege('anon', 'public.learners', 'UPDATE')
    OR has_table_privilege('authenticated', 'public.learners', 'UPDATE') THEN
    RAISE EXCEPTION 'Browser role retains table-level UPDATE on learners';
  END IF;

  IF has_column_privilege('authenticated', 'public.learners', 'status', 'UPDATE')
    OR has_column_privilege('authenticated', 'public.learners', 'pin_hash', 'UPDATE')
    OR has_column_privilege('authenticated', 'public.learners', 'learner_session_token_hash', 'UPDATE') THEN
    RAISE EXCEPTION 'Authenticated browser role can update protected learner fields';
  END IF;

  IF NOT has_column_privilege('authenticated', 'public.learners', 'display_name', 'UPDATE')
    OR NOT has_column_privilege('authenticated', 'public.learners', 'grade', 'UPDATE') THEN
    RAISE EXCEPTION 'Authenticated browser role lost permitted learner profile updates';
  END IF;
END;
$$;

-- Answer submission idempotency must use the existing Attempt entity.
DO $$
DECLARE
  v_submission_key_exists boolean;
  v_unique_index_exists boolean;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'attempts'
      AND column_name = 'submission_key'
      AND data_type = 'uuid'
  ) INTO v_submission_key_exists;

  IF NOT v_submission_key_exists THEN
    RAISE EXCEPTION 'Attempt submission_key UUID column is missing';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM pg_indexes
    WHERE schemaname = 'public'
      AND tablename = 'attempts'
      AND indexname = 'attempts_learner_submission_key_uidx'
      AND indexdef ILIKE '%UNIQUE INDEX%'
      AND indexdef ILIKE '%(learner_id, submission_key)%'
      AND indexdef ILIKE '%WHERE (submission_key IS NOT NULL)%'
  ) INTO v_unique_index_exists;

  IF NOT v_unique_index_exists THEN
    RAISE EXCEPTION 'Attempt learner/submission-key uniqueness index is missing';
  END IF;

  IF to_regprocedure('public.mb_submit_answer(uuid,uuid,text)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy non-idempotent answer RPC remains installed';
  END IF;

  IF to_regprocedure('public.mb_submit_answer(uuid,uuid,text,uuid)') IS NULL THEN
    RAISE EXCEPTION 'Idempotent answer RPC signature is missing';
  END IF;

  IF has_function_privilege('anon', 'public.mb_submit_answer(uuid,uuid,text,uuid)', 'EXECUTE')
    OR has_function_privilege('authenticated', 'public.mb_submit_answer(uuid,uuid,text,uuid)', 'EXECUTE')
    OR NOT has_function_privilege('service_role', 'public.mb_submit_answer(uuid,uuid,text,uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Answer RPC execution privileges are not service-role only';
  END IF;
END;
$$;

-- PIN hashes, session-token digests and pairing-code digests must never be
-- readable by browser roles. These assertions deliberately do not prescribe
-- hash algorithms, parameters or encodings.

DO $$
DECLARE
  v_role text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_column_privilege(v_role, 'public.learners', 'pin_hash', 'SELECT') THEN
      RAISE EXCEPTION '% can read PIN hashes', v_role;
    END IF;

    IF has_column_privilege(v_role, 'public.learners', 'learner_session_token_hash', 'SELECT') THEN
      RAISE EXCEPTION '% can read learner session digests', v_role;
    END IF;

    IF has_column_privilege(v_role, 'public.caregiver_learners', 'pairing_code_digest', 'SELECT') THEN
      RAISE EXCEPTION '% can read pairing-code digests', v_role;
    END IF;
  END LOOP;
END;
$$;

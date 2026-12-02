-- Learner authentication lifecycle regression checks.
-- Run only after all migrations in a disposable database.
BEGIN;
DO $$
DECLARE
  v_caregiver uuid := 'a2400000-0000-4000-8000-000000000001';
  v_learner uuid := 'a2400000-0000-4000-8000-000000000002';
  v_attempts smallint;
  v_locked_until timestamptz;
  v_original_lock timestamptz;
  v_revoked boolean;
  i integer;
BEGIN
  INSERT INTO auth.users (
    id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  ) VALUES (
    v_caregiver, 'authenticated', 'authenticated',
    'learner-auth-lifecycle@example.invalid', '', now(),
    '{"provider":"email","providers":["email"]}'::jsonb,
    '{"full_name":"Disposable Lifecycle Guardian"}'::jsonb, now(), now()
  );

  INSERT INTO public.learners(id, display_name, grade, pin_hash)
  VALUES (v_learner, 'Lifecycle Test Learner', 4, '$argon2id$test');

  INSERT INTO public.caregiver_learners(caregiver_id, learner_id, status)
  VALUES (v_caregiver, v_learner, 'Active');

  FOR i IN 1..4 LOOP
    SELECT failed_attempts, locked_until INTO v_attempts, v_locked_until
    FROM public.mb_record_pin_failure(v_learner);
    IF v_attempts <> i OR v_locked_until IS NOT NULL THEN
      RAISE EXCEPTION 'Unexpected PIN failure state at attempt %', i;
    END IF;
  END LOOP;

  SELECT failed_attempts, locked_until INTO v_attempts, v_locked_until
  FROM public.mb_record_pin_failure(v_learner);
  IF v_attempts <> 5 OR v_locked_until IS NULL
    OR v_locked_until <= now()
    OR v_locked_until > now() + interval '15 minutes' THEN
    RAISE EXCEPTION 'Fifth PIN failure did not start the expected lockout';
  END IF;
  v_original_lock := v_locked_until;

  SELECT failed_attempts, locked_until INTO v_attempts, v_locked_until
  FROM public.mb_record_pin_failure(v_learner);
  IF v_attempts <> 5 OR v_locked_until IS DISTINCT FROM v_original_lock THEN
    RAISE EXCEPTION 'An active PIN lockout was extended';
  END IF;

  UPDATE public.learners SET pin_failed_attempts = 5,
    pin_locked_until = now() - interval '1 second' WHERE id = v_learner;
  SELECT failed_attempts, locked_until INTO v_attempts, v_locked_until
  FROM public.mb_record_pin_failure(v_learner);
  IF v_attempts <> 1 OR v_locked_until IS NOT NULL THEN
    RAISE EXCEPTION 'Expired PIN lockout did not reset the failure window';
  END IF;

  UPDATE public.learners SET pin_failed_attempts = 5,
    pin_locked_until = now() + interval '15 minutes' WHERE id = v_learner;
  BEGIN
    PERFORM public.mb_issue_learner_session(v_learner, repeat('c', 64));
    RAISE EXCEPTION 'Session issuance succeeded during an active PIN lockout';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM = 'Session issuance succeeded during an active PIN lockout' THEN RAISE; END IF;
    IF SQLERRM <> 'Learner unavailable' THEN
      RAISE EXCEPTION 'Unexpected PIN-lockout issuance rejection: %', SQLERRM;
    END IF;
  END;

  UPDATE public.learners SET pin_failed_attempts = 5,
    pin_locked_until = now() - interval '1 second' WHERE id = v_learner;
  PERFORM public.mb_issue_learner_session(v_learner, repeat('a', 64));
  PERFORM public.mb_issue_learner_session(v_learner, repeat('b', 64));

  v_revoked := public.mb_revoke_learner_session(v_learner, repeat('a', 64));
  IF v_revoked IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'Stale token logout unexpectedly revoked the current session';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.learners WHERE id = v_learner
      AND learner_session_token_hash = repeat('b', 64)
      AND learner_session_expires_at IS NOT NULL
      AND learner_session_last_seen_at IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Stale token logout changed the newer learner session';
  END IF;

  BEGIN
    PERFORM public.mb_revoke_learner_session(v_learner, NULL);
    RAISE EXCEPTION 'NULL token digest was accepted';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM = 'NULL token digest was accepted' THEN RAISE; END IF;
    IF SQLERRM <> 'Invalid session' THEN
      RAISE EXCEPTION 'Unexpected NULL digest rejection: %', SQLERRM;
    END IF;
  END;

  v_revoked := public.mb_revoke_learner_session(v_learner, repeat('b', 64));
  IF v_revoked IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'Current token logout did not revoke the session';
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.learners WHERE id = v_learner AND (
      learner_session_token_hash IS NOT NULL
      OR learner_session_expires_at IS NOT NULL
      OR learner_session_last_seen_at IS NOT NULL
    )
  ) THEN
    RAISE EXCEPTION 'Token logout did not clear the complete learner session';
  END IF;

  IF to_regprocedure('public.mb_revoke_learner_session(uuid)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy learner-ID-only logout RPC remains installed';
  END IF;
END;
$$;
ROLLBACK;

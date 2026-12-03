-- Run after all migrations in a disposable Supabase database.
-- Plain SQL assertions intentionally fail the script if an access boundary regresses.
do $$
declare fn text;
begin
  if has_column_privilege('anon','public.learners','pin_hash','SELECT')
    or has_column_privilege('authenticated','public.learners','pin_hash','SELECT') then
    raise exception 'PIN hash is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.learners','learner_session_token_hash','SELECT')
    or has_column_privilege('authenticated','public.learners','learner_session_token_hash','SELECT') then
    raise exception 'Learner session digest is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.learners','learner_session_revoked_token_hash','SELECT')
    or has_column_privilege('authenticated','public.learners','learner_session_revoked_token_hash','SELECT')
    or has_column_privilege('anon','public.learners','learner_session_revocation_reason','SELECT')
    or has_column_privilege('authenticated','public.learners','learner_session_revocation_reason','SELECT') then
    raise exception 'Learner session revocation metadata is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.lesson_feedback','submission_key','SELECT')
    or has_column_privilege('authenticated','public.lesson_feedback','submission_key','SELECT') then
    raise exception 'Feedback idempotency key is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.caregiver_learners','pairing_code_digest','SELECT')
    or has_column_privilege('authenticated','public.caregiver_learners','pairing_code_digest','SELECT') then
    raise exception 'Pairing digest is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.practice_questions','correct_option','SELECT')
    or has_column_privilege('authenticated','public.practice_questions','correct_option','SELECT') then
    raise exception 'Correct answer is readable by a browser role';
  end if;
  if has_column_privilege('anon','public.practice_questions','explanation','SELECT')
    or has_column_privilege('authenticated','public.practice_questions','explanation','SELECT') then
    raise exception 'Question explanation is readable before answer submission';
  end if;
  foreach fn in array array[
        'public.mb_redeem_pairing_session(uuid,text,text,text)',
    'public.mb_create_learner_pairing(uuid,text,smallint,text)',
    'public.mb_issue_learner_session(uuid,text)',
    'public.mb_validate_learner_session(text)',
    'public.mb_learner_session_failure(text)',
    'public.mb_record_pin_failure(uuid)',
    'public.mb_revoke_learner_session(uuid,text)',
    'public.mb_submit_answer(uuid,uuid,text,uuid)',
    'public.mb_submit_lesson_feedback(uuid,uuid,text,text,uuid)',
    'public.mb_get_learner_auth(uuid)',
    'public.mb_learner_lessons(uuid,uuid)',
    'public.mb_learner_questions(uuid,uuid)',
    'public.mb_learner_progress(uuid)',
    'public.mb_learner_home_activities(uuid)',
    'public.mb_caregiver_learner_progress(uuid)',
    'public.mb_caregiver_topic_progress(uuid)',
    'public.mb_caregiver_home_activities(uuid)',
    'public.mb_caregiver_reset_learner_pin(uuid,uuid,text)',
    'public.mb_caregiver_unlink_learner(uuid,uuid)',
    'public.mb_has_current_privacy_consent(uuid)',
    'public.mb_content_release_readiness()',
    'public.mb_publish_topic(uuid)'
  ] loop
    if has_function_privilege('anon',fn,'EXECUTE')
      or has_function_privilege('authenticated',fn,'EXECUTE') then
      raise exception 'Browser role can execute protected function %',fn;
    end if;
    if not has_function_privilege('service_role',fn,'EXECUTE') then
      raise exception 'service_role cannot execute required function %',fn;
    end if;
  end loop;
end $$;

-- ASSERT_LEGACY_PAIRING_RPC_REMOVED
DO $$
BEGIN
  IF to_regprocedure('public.mb_redeem_pairing(text,text)') IS NOT NULL THEN
    RAISE EXCEPTION 'Obsolete pairing RPC must not exist';
  END IF;

  IF to_regprocedure('public.mb_redeem_pairing_session(uuid,text,text,text)') IS NULL THEN
    RAISE EXCEPTION 'Secure pairing redemption RPC is missing';
  END IF;
END;
$$;

-- Consent must be recorded through the authenticated action, not signup metadata.
DO $$
BEGIN
  IF has_table_privilege('anon', 'private.caregiver_consent_receipts', 'SELECT')
    OR has_table_privilege('authenticated', 'private.caregiver_consent_receipts', 'SELECT') THEN
    RAISE EXCEPTION 'Consent receipts are exposed to browser roles';
  END IF;

  IF has_function_privilege('anon', 'public.mb_accept_privacy_notice(text,boolean)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Anonymous role can record caregiver consent';
  END IF;

  IF NOT has_function_privilege('authenticated', 'public.mb_accept_privacy_notice(text,boolean)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Authenticated caregiver cannot record consent';
  END IF;

  -- This is the one intentional browser-callable SECURITY DEFINER endpoint:
  -- it writes only the current caregiver's consent after validating the exact
  -- notice version and explicit adult/legal-guardian attestation.
  IF NOT EXISTS (
    SELECT 1
    FROM pg_proc p
    WHERE p.oid = 'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
      AND p.prosecdef
      AND coalesce(p.proconfig, ARRAY[]::text[]) @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'Caregiver consent RPC must remain SECURITY DEFINER with an empty search_path';
  END IF;

  IF position('v_caregiver uuid := auth.uid()' in lower(pg_get_functiondef(
      'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
    ))) = 0
    OR position('if p_notice_version is distinct from v_version then' in lower(pg_get_functiondef(
      'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
    ))) = 0
    OR position('if p_guardian_attested is distinct from true then' in lower(pg_get_functiondef(
      'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
    ))) = 0
    OR position('where id = v_caregiver' in lower(pg_get_functiondef(
      'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
    ))) = 0
    OR position('insert into private.caregiver_consent_receipts' in lower(pg_get_functiondef(
      'public.mb_accept_privacy_notice(text,boolean)'::regprocedure
    ))) = 0 THEN
    RAISE EXCEPTION 'Caregiver consent RPC lost caller identity, exact notice-version, guardian-attestation, caregiver-ownership or private-receipt enforcement';
  END IF;

  IF to_regprocedure('public.mb_accept_privacy_notice(text)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy consent RPC without guardian attestation must not exist';
  END IF;

  IF has_column_privilege('anon', 'private.caregiver_consent_receipts', 'guardian_attested', 'SELECT')
    OR has_column_privilege('authenticated', 'private.caregiver_consent_receipts', 'guardian_attested', 'SELECT') THEN
    RAISE EXCEPTION 'Guardian attestation receipts are exposed to browser roles';
  END IF;

  IF has_function_privilege('anon', 'public.mb_create_learner_pairing(uuid,text,smallint,text)', 'EXECUTE')
    OR has_function_privilege('authenticated', 'public.mb_create_learner_pairing(uuid,text,smallint,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Browser role can bypass the learner creation service boundary';
  END IF;

  IF NOT has_function_privilege('service_role', 'public.mb_create_learner_pairing(uuid,text,smallint,text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'service_role cannot create learner pairings';
  END IF;

  IF position('guardian_attested' in pg_get_functiondef(
    'public.mb_create_learner_pairing(uuid,text,smallint,text)'::regprocedure
  )) = 0 THEN
    RAISE EXCEPTION 'Learner creation does not enforce guardian attestation';
  END IF;

  IF position('guardian_attested' in pg_get_functiondef(
    'public.mb_has_current_privacy_consent(uuid)'::regprocedure
  )) = 0 THEN
    RAISE EXCEPTION 'Current consent status does not enforce guardian attestation';
  END IF;
END;
$$;

DO $$
BEGIN
  IF to_regprocedure('public.mb_revoke_learner_session(uuid)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy learner logout RPC must not exist';
  END IF;
  IF to_regprocedure('public.mb_revoke_learner_session(uuid,text)') IS NULL THEN
    RAISE EXCEPTION 'Token-specific learner logout RPC is missing';
  END IF;
  IF to_regprocedure('public.mb_learner_session_failure(text)') IS NULL THEN
    RAISE EXCEPTION 'Token-bound learner session failure diagnostic is missing';
  END IF;
  IF to_regprocedure('public.mb_submit_lesson_feedback(uuid,uuid,text,text)') IS NOT NULL THEN
    RAISE EXCEPTION 'Legacy non-idempotent feedback RPC must not exist';
  END IF;
  IF to_regprocedure('public.mb_submit_lesson_feedback(uuid,uuid,text,text,uuid)') IS NULL THEN
    RAISE EXCEPTION 'Idempotent feedback RPC is missing';
  END IF;
END;
$$;


-- Internal trigger helpers must not be callable through the exposed Data API.
DO $$
BEGIN
  IF has_function_privilege('anon', 'public.handle_new_caregiver()', 'EXECUTE')
    OR has_function_privilege('authenticated', 'public.handle_new_caregiver()', 'EXECUTE') THEN
    RAISE EXCEPTION 'Browser role can invoke caregiver trigger helper';
  END IF;

  IF NOT has_function_privilege('postgres', 'public.handle_new_caregiver()', 'EXECUTE') THEN
    RAISE EXCEPTION 'Database owner lost execute permission on caregiver trigger helper';
  END IF;

  IF to_regprocedure('public.rls_auto_enable()') IS NOT NULL THEN
    IF has_function_privilege('anon', 'public.rls_auto_enable()', 'EXECUTE')
      OR has_function_privilege('authenticated', 'public.rls_auto_enable()', 'EXECUTE')
      OR NOT has_function_privilege('postgres', 'public.rls_auto_enable()', 'EXECUTE') THEN
      RAISE EXCEPTION 'Obsolete RLS event-trigger helper retains unsafe browser privileges';
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    WHERE p.oid = 'private.current_learner_id()'::regprocedure
      AND coalesce(p.proconfig, ARRAY[]::text[]) @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'private.current_learner_id must pin an empty search_path';
  END IF;
END;
$$;


-- Published-content boundary: browser roles must never read Draft curriculum.
DO $$
DECLARE
  item record;
  v_policy_qual text;
BEGIN
  FOR item IN
    SELECT * FROM (VALUES
      ('topics', 'topics_read_published'),
      ('lessons', 'lessons_read_published'),
      ('practice_questions', 'questions_read_published'),
      ('home_activities', 'home_activities_read_published')
    ) AS expected(table_name, policy_name)
  LOOP
    IF NOT (
      SELECT c.relrowsecurity
      FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public' AND c.relname = item.table_name
    ) THEN
      RAISE EXCEPTION 'RLS is not enabled on public.%', item.table_name;
    END IF;

    IF has_table_privilege('anon', format('public.%I', item.table_name), 'SELECT') THEN
      RAISE EXCEPTION 'anon can directly read public.%', item.table_name;
    END IF;

    SELECT qual INTO v_policy_qual
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = item.table_name
      AND policyname = item.policy_name
      AND cmd = 'SELECT';

    IF v_policy_qual IS NULL OR position('Published' in v_policy_qual) = 0 THEN
      RAISE EXCEPTION 'Missing published-only SELECT policy for public.%', item.table_name;
    END IF;

    IF item.table_name <> 'topics'
      AND position('topics' in lower(v_policy_qual)) = 0 THEN
      RAISE EXCEPTION 'Child content policy does not require a Published parent topic: %', item.table_name;
    END IF;

    IF item.table_name = 'practice_questions'
      AND position('lessons' in lower(v_policy_qual)) = 0 THEN
      RAISE EXCEPTION 'Practice question policy does not require a Published parent lesson';
    END IF;
  END LOOP;

  IF NOT has_table_privilege('authenticated', 'public.topics', 'SELECT')
    OR NOT has_table_privilege('authenticated', 'public.lessons', 'SELECT')
    OR NOT has_table_privilege('authenticated', 'public.home_activities', 'SELECT') THEN
    RAISE EXCEPTION 'Authenticated learner catalogue is missing required published-content SELECT grants';
  END IF;

  IF has_table_privilege('authenticated', 'public.practice_questions', 'SELECT') THEN
    RAISE EXCEPTION 'Browser role can bypass the trusted learner-question API';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    WHERE p.oid = 'public.mb_publish_topic(uuid)'::regprocedure
      AND p.prosecdef
      AND coalesce(p.proconfig, ARRAY[]::text[]) @> ARRAY['search_path=""']
  ) THEN
    RAISE EXCEPTION 'Topic publication gate must remain SECURITY DEFINER with an empty search_path';
  END IF;
END;
$$;


-- Dual curriculum approval records are private and publication remains trusted-only.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='private' AND c.relname='lesson_review_approvals' AND c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'Lesson review approvals must remain RLS-enabled in the private schema';
  END IF;

  IF has_table_privilege('anon','private.lesson_review_approvals','SELECT')
    OR has_table_privilege('authenticated','private.lesson_review_approvals','SELECT')
    OR has_table_privilege('anon','private.lesson_review_approvals','INSERT')
    OR has_table_privilege('authenticated','private.lesson_review_approvals','INSERT') THEN
    RAISE EXCEPTION 'Browser role can read or write private curriculum review approvals';
  END IF;

  IF NOT has_table_privilege('service_role','private.lesson_review_approvals','INSERT')
    OR NOT has_table_privilege('service_role','private.lesson_review_approvals','SELECT') THEN
    RAISE EXCEPTION 'Trusted service role cannot record and verify curriculum review approvals';
  END IF;

  IF has_function_privilege('anon','private.mb_is_translation_placeholder(text)','EXECUTE')
    OR has_function_privilege('authenticated','private.mb_is_translation_placeholder(text)','EXECUTE') THEN
    RAISE EXCEPTION 'Browser role can execute internal translation placeholder helper';
  END IF;

  IF NOT has_function_privilege('service_role','public.mb_publish_topic(uuid)','EXECUTE')
    OR has_function_privilege('anon','public.mb_publish_topic(uuid)','EXECUTE')
    OR has_function_privilege('authenticated','public.mb_publish_topic(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'Publication gate must remain service-role-only';
  END IF;
END;
$$;


-- Approval records must be bound to a SHA-256 snapshot of reviewed curriculum.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema='private' AND table_name='lesson_review_approvals'
      AND column_name='content_sha256' AND data_type='text'
  ) THEN
    RAISE EXCEPTION 'Curriculum approval content fingerprint is missing';
  END IF;

  IF has_function_privilege('anon','private.mb_lesson_content_sha256(uuid)','EXECUTE')
    OR has_function_privilege('authenticated','private.mb_lesson_content_sha256(uuid)','EXECUTE')
    OR NOT has_function_privilege('service_role','private.mb_lesson_content_sha256(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'Curriculum fingerprint helper privileges are not restricted to trusted service code';
  END IF;
END;
$$;

-- Final consent and learner ACL invariants.
-- Run after all migrations on a disposable database.

DO $$
BEGIN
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

  IF position('privacy_notice_accepted_at' IN pg_get_functiondef(
    'public.handle_new_caregiver()'::regprocedure
  )) = 0 THEN
    RAISE EXCEPTION 'Caregiver signup trigger no longer explicitly sets consent fields';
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

-- PIN hashes, session-token digests and pairing-code digests must never be
-- readable by browser roles. The assertion deliberately does not prescribe
-- the hash algorithm or encoding parameters.
DO $$
BEGIN
  IF has_column_privilege('anon', 'public.learners', 'pin_hash', 'SELECT')
    OR has_column_privilege('authenticated', 'public.learners', 'pin_hash', 'SELECT') THEN
    RAISE EXCEPTION 'PIN hash is readable by a browser role';
  END IF;

  IF has_column_privilege('anon', 'public.learners', 'learner_session_token_hash', 'SELECT')
    OR has_column_privilege('authenticated', 'public.learners', 'learner_session_token_hash', 'SELECT') THEN
    RAISE EXCEPTION 'Learner session digest is readable by a browser role';
  END IF;

  IF has_column_privilege('anon', 'public.caregiver_learners', 'pairing_code_digest', 'SELECT')
    OR has_column_privilege('authenticated', 'public.caregiver_learners', 'pairing_code_digest', 'SELECT') THEN
    RAISE EXCEPTION 'Pairing-code digest is readable by a browser role';
  END IF;
END;
$$;

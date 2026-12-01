-- Regression assertions for learner update permissions.
-- Run after all Phase 2 migrations against a disposable local database.
-- This intentionally uses effective PostgreSQL privilege checks.

DO $$
DECLARE
  v_role text;
  v_column text;
BEGIN
  FOREACH v_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF has_table_privilege(v_role, 'public.learners', 'UPDATE') THEN
      RAISE EXCEPTION '% retains table-level UPDATE on public.learners', v_role;
    END IF;

    FOREACH v_column IN ARRAY ARRAY[
      'status',
      'pin_hash',
      'pin_changed_at',
      'pin_failed_attempts',
      'pin_locked_until',
      'learner_session_token_hash',
      'learner_session_expires_at',
      'learner_session_last_seen_at'
    ] LOOP
      IF has_column_privilege(v_role, 'public.learners', v_column, 'UPDATE') THEN
        RAISE EXCEPTION '% can update protected learners.%', v_role, v_column;
      END IF;
    END LOOP;
  END LOOP;

  IF NOT has_column_privilege('authenticated', 'public.learners', 'display_name', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated cannot update learners.display_name';
  END IF;

  IF NOT has_column_privilege('authenticated', 'public.learners', 'grade', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated cannot update learners.grade';
  END IF;

  IF has_column_privilege('anon', 'public.learners', 'display_name', 'UPDATE')
    OR has_column_privilege('anon', 'public.learners', 'grade', 'UPDATE') THEN
    RAISE EXCEPTION 'anon can update learner profile fields';
  END IF;
END;
$$;

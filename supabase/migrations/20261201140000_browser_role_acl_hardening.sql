BEGIN;

-- Remove broad table privileges from browser-facing roles.
REVOKE ALL PRIVILEGES ON TABLE
  public.caregivers,
  public.caregiver_learners,
  public.learners,
  public.topics,
  public.lessons,
  public.practice_questions,
  public.attempts,
  public.home_activities,
  public.lesson_feedback
FROM anon, authenticated;

-- Table-level revokes do not remove column-level grants.
DO $$
DECLARE
  item record;
BEGIN
  FOR item IN
    SELECT table_name, column_name
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name IN (
        'caregivers', 'caregiver_learners', 'learners',
        'topics', 'lessons', 'practice_questions',
        'attempts', 'home_activities', 'lesson_feedback'
      )
  LOOP
    EXECUTE format(
      'REVOKE ALL PRIVILEGES (%I) ON TABLE public.%I FROM anon, authenticated',
      item.column_name,
      item.table_name
    );
  END LOOP;
END;
$$;

-- Remove browser-role access to public sequences and functions.
REVOKE ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public
FROM anon, authenticated;

REVOKE ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public
FROM anon, authenticated;

-- Restore only the established caregiver profile access.
GRANT SELECT (
  id, email, full_name,
  privacy_notice_accepted_at, privacy_notice_version, created_at
) ON public.caregivers TO authenticated;

GRANT UPDATE (full_name)
ON public.caregivers TO authenticated;

-- Caregiver may inspect their own relationship metadata.
GRANT SELECT (
  id, caregiver_id, learner_id, status, code_expires_at, created_at
) ON public.caregiver_learners TO authenticated;

-- Restore limited learner profile access.
GRANT SELECT (id, display_name, grade, status, created_at)
ON public.learners TO authenticated;

GRANT UPDATE (display_name, grade, status)
ON public.learners TO authenticated;

-- Attempts remain read-only and are scoped by RLS.
GRANT SELECT ON public.attempts TO authenticated;

-- Published learning content remains read-only and RLS protected.
GRANT SELECT ON public.topics TO authenticated;
GRANT SELECT ON public.lessons TO authenticated;
GRANT SELECT ON public.home_activities TO authenticated;

-- Never expose correct answers or explanations through direct table reads.
GRANT SELECT (
  id, lesson_id, question_text, options, status
) ON public.practice_questions TO authenticated;

-- Prevent future objects created by postgres in public from inheriting
-- broad browser-role privileges. Explicit grants must be added when needed.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON TABLES FROM anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON SEQUENCES FROM anon, authenticated;

ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public
  REVOKE ALL ON FUNCTIONS FROM anon, authenticated;

COMMIT;

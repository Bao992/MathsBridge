BEGIN;

-- Remove broad browser-role table permissions.
REVOKE ALL PRIVILEGES
ON TABLE public.practice_questions
FROM anon, authenticated;

-- Remove any existing column-level SELECT grants too.
REVOKE SELECT (
  id,
  lesson_id,
  question_text,
  options,
  correct_option,
  explanation,
  status
)
ON TABLE public.practice_questions
FROM anon, authenticated;

-- Restore only the safe learner-facing question fields.
GRANT SELECT (
  id,
  lesson_id,
  question_text,
  options,
  status
)
ON TABLE public.practice_questions
TO authenticated;

COMMIT;

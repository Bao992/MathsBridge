BEGIN;

REVOKE ALL PRIVILEGES ON TABLE public.learners, public.attempts
FROM anon, authenticated;

REVOKE ALL PRIVILEGES (
  id, display_name, grade, status, pin_hash, pin_changed_at,
  pin_failed_attempts, pin_locked_until, learner_session_token_hash,
  learner_session_expires_at, learner_session_last_seen_at, created_at
) ON TABLE public.learners FROM anon, authenticated;

REVOKE ALL PRIVILEGES (
  id, learner_id, question_id, selected_option, is_correct, submitted_at
) ON TABLE public.attempts FROM anon, authenticated;

GRANT SELECT (id, display_name, grade, status, created_at)
ON TABLE public.learners TO authenticated;

GRANT UPDATE (display_name, grade, status)
ON TABLE public.learners TO authenticated;

GRANT SELECT ON TABLE public.attempts TO authenticated;

COMMIT;

-- Make a rendered question submission idempotent without restricting
-- intentional later attempts on the same question. The key identifies one
-- question presentation; a newly rendered presentation receives a new key.
BEGIN;

ALTER TABLE public.attempts
  ADD COLUMN IF NOT EXISTS submission_key uuid;

CREATE UNIQUE INDEX IF NOT EXISTS attempts_learner_submission_key_uidx
  ON public.attempts (learner_id, submission_key)
  WHERE submission_key IS NOT NULL;

DROP FUNCTION IF EXISTS public.mb_submit_answer(uuid, uuid, text);

CREATE OR REPLACE FUNCTION public.mb_submit_answer(
  p_learner_id uuid,
  p_question_id uuid,
  p_selected_option text,
  p_submission_key uuid
)
RETURNS TABLE(attempt_id uuid, is_correct boolean, explanation text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_question public.practice_questions%rowtype;
  v_count integer;
  v_correct boolean;
  v_attempt uuid;
  v_existing public.attempts%rowtype;
BEGIN
  IF p_submission_key IS NULL THEN
    RAISE EXCEPTION 'Submission key is required';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(p_learner_id::text, 0));

  IF NOT EXISTS (
    SELECT 1 FROM public.learners l
    WHERE l.id = p_learner_id
      AND l.status = 'Active'
      AND l.learner_session_expires_at > now()
      AND l.learner_session_last_seen_at > now() - interval '30 minutes'
      AND EXISTS (
        SELECT 1 FROM public.caregiver_learners cl
        WHERE cl.learner_id = l.id AND cl.status = 'Active'
      )
  ) THEN
    RAISE EXCEPTION 'Learner session expired';
  END IF;

  SELECT q.* INTO v_question
  FROM public.practice_questions q
  JOIN public.lessons le ON le.id = q.lesson_id
  JOIN public.topics t ON t.id = le.topic_id
  JOIN public.learners l ON l.id = p_learner_id AND l.grade = t.grade
  WHERE q.id = p_question_id
    AND q.status = 'Published'
    AND le.status = 'Published'
    AND t.status = 'Published';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Question unavailable';
  END IF;

  IF p_selected_option IS NULL
    OR NOT (v_question.options @> jsonb_build_array(p_selected_option)) THEN
    RAISE EXCEPTION 'Invalid answer';
  END IF;

  SELECT a.* INTO v_existing
  FROM public.attempts a
  WHERE a.learner_id = p_learner_id
    AND a.submission_key = p_submission_key;

  IF FOUND THEN
    IF v_existing.question_id <> p_question_id
      OR v_existing.selected_option <> p_selected_option THEN
      RAISE EXCEPTION 'Submission key was already used for a different answer';
    END IF;
    RETURN QUERY SELECT v_existing.id, v_existing.is_correct, v_question.explanation;
    RETURN;
  END IF;

  SELECT count(*) INTO v_count
  FROM public.attempts a
  WHERE a.learner_id = p_learner_id
    AND a.submitted_at > now() - interval '10 minutes';

  IF v_count >= 20 THEN
    RAISE EXCEPTION 'Answer submission limit reached';
  END IF;

  v_correct := p_selected_option = v_question.correct_option;

  INSERT INTO public.attempts (
    learner_id, question_id, selected_option, is_correct, submission_key
  )
  VALUES (
    p_learner_id, p_question_id, p_selected_option, v_correct, p_submission_key
  )
  RETURNING id INTO v_attempt;

  UPDATE public.learners
  SET learner_session_last_seen_at = now()
  WHERE id = p_learner_id;

  RETURN QUERY SELECT v_attempt, v_correct, v_question.explanation;
END;
$function$;

REVOKE ALL ON FUNCTION public.mb_submit_answer(uuid, uuid, text, uuid)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mb_submit_answer(uuid, uuid, text, uuid)
  TO service_role;

COMMIT;

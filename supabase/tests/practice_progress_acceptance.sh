#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL must point to the disposable CI database}"
export PGPASSWORD="${PGPASSWORD:-postgres}"

caregiver="a1200000-0000-4000-8000-000000000001"
learner="a1200000-0000-4000-8000-000000000002"
link="a1200000-0000-4000-8000-000000000003"
topic="a1200000-0000-4000-8000-000000000004"
lesson="a1200000-0000-4000-8000-000000000005"
question="a1200000-0000-4000-8000-000000000006"
correct_submission="a1200000-0000-4000-8000-000000000007"
incorrect_submission="a1200000-0000-4000-8000-000000000008"

cleanup() {
  psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
DELETE FROM public.caregiver_learners WHERE id = '$link';
DELETE FROM public.learners WHERE id = '$learner';
DELETE FROM public.practice_questions WHERE id = '$question';
DELETE FROM public.lessons WHERE id = '$lesson';
DELETE FROM public.topics WHERE id = '$topic';
DELETE FROM auth.users WHERE id = '$caregiver';
SQL
}
trap cleanup EXIT

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
INSERT INTO auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES (
  '$caregiver', 'authenticated', 'authenticated',
  'practice-progress-test@example.invalid', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
);

INSERT INTO private.caregiver_consent_receipts (
  caregiver_id, notice_version, guardian_attested
) VALUES ('$caregiver', 'mathsbridge-privacy-notice-v1', true);

INSERT INTO public.learners (
  id, display_name, grade, status, learner_session_token_hash,
  learner_session_expires_at, learner_session_last_seen_at
) VALUES (
  '$learner', 'Disposable Progress Test Learner', 4, 'Active', repeat('d', 64),
  now() + interval '1 hour', now()
);

INSERT INTO public.caregiver_learners (id, caregiver_id, learner_id, status)
VALUES ('$link', '$caregiver', '$learner', 'Active');

INSERT INTO public.topics (id, grade, title, description, topic_order, status)
VALUES (
  '$topic', 4, 'Disposable Progress Acceptance Fixture',
  'Synthetic CI-only content; not curriculum for learners.',
  (SELECT COALESCE(max(topic_order), 0) + 1 FROM public.topics WHERE grade = 4),
  'Published'
);

INSERT INTO public.lessons (
  id, topic_id, sepedi_explanation, english_terms, worked_example, reviewer_note, status
) VALUES (
  '$lesson', '$topic', 'CI fixture only', 'fraction', '1/2',
  'Synthetic fixture; never publish to a learner-facing environment.', 'Published'
);

INSERT INTO public.practice_questions (
  id, lesson_id, question_text, options, correct_option, explanation, status
) VALUES (
  '$question', '$lesson', 'CI fixture: select one half',
  '["1/2","1/3"]'::jsonb, '1/2', 'Synthetic acceptance fixture.', 'Published'
);
SQL

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
DO \$\$
DECLARE
  v_topic_count integer;
  v_lesson_count integer;
  v_question_count integer;
BEGIN
  SELECT count(*) INTO v_topic_count
  FROM public.topics WHERE id = '$topic' AND grade = 4 AND status = 'Published';
  SELECT count(*) INTO v_lesson_count
  FROM public.mb_learner_lessons('$learner', '$topic');
  SELECT count(*) INTO v_question_count
  FROM public.mb_learner_questions('$learner', '$lesson');

  IF v_topic_count <> 1 OR v_lesson_count <> 1 OR v_question_count <> 1 THEN
    RAISE EXCEPTION 'Published learner catalogue path mismatch: topics %, lessons %, questions %',
      v_topic_count, v_lesson_count, v_question_count;
  END IF;
END;
\$\$;
SQL

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q -c \
  "SELECT * FROM public.mb_submit_answer('$learner', '$question', '1/2', '$correct_submission');"
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q -c \
  "SELECT * FROM public.mb_submit_answer('$learner', '$question', '1/3', '$incorrect_submission');"

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
DO \$\$
DECLARE
  v_total bigint;
  v_correct bigint;
  v_accuracy integer;
  v_topic_total bigint;
  v_topic_correct bigint;
  v_caregiver_accuracy integer;
BEGIN
  SELECT total_attempts, correct_attempts, accuracy_percent
    INTO v_total, v_correct, v_accuracy
  FROM public.mb_learner_progress('$learner')
  WHERE topic_id = '$topic';

  IF v_total <> 2 OR v_correct <> 1 OR v_accuracy <> 50 THEN
    RAISE EXCEPTION 'Learner progress mismatch: total %, correct %, accuracy %',
      v_total, v_correct, v_accuracy;
  END IF;

  SELECT total_attempts, correct_attempts, accuracy_percent
    INTO v_topic_total, v_topic_correct, v_caregiver_accuracy
  FROM public.mb_caregiver_topic_progress('$caregiver')
  WHERE learner_id = '$learner' AND topic_id = '$topic';

  IF v_topic_total <> 2 OR v_topic_correct <> 1 OR v_caregiver_accuracy <> 50 THEN
    RAISE EXCEPTION 'Caregiver topic progress mismatch: total %, correct %, accuracy %',
      v_topic_total, v_topic_correct, v_caregiver_accuracy;
  END IF;
END;
\$\$;
SQL

echo "PASS: disposable published fixture accepted correct and incorrect attempts; learner and linked-caregiver topic progress both report 2 attempts, 1 correct, 50% accuracy."

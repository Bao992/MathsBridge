#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL must point to the disposable CI database}"
export PGPASSWORD="${PGPASSWORD:-postgres}"

caregiver="a1100000-0000-4000-8000-000000000001"
learner="a1100000-0000-4000-8000-000000000002"
link="a1100000-0000-4000-8000-000000000003"
topic="a1100000-0000-4000-8000-000000000004"
lesson="a1100000-0000-4000-8000-000000000005"
question="a1100000-0000-4000-8000-000000000006"
submission="a1100000-0000-4000-8000-000000000007"

tmp="$(mktemp -d)"
cleanup() {
  psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
DROP TRIGGER IF EXISTS mb_test_pause_attempt_insert ON public.attempts;
DROP FUNCTION IF EXISTS public.mb_test_pause_attempt_insert();
DELETE FROM public.caregiver_learners WHERE id = '$link';
DELETE FROM public.learners WHERE id = '$learner';
DELETE FROM public.practice_questions WHERE id = '$question';
DELETE FROM public.lessons WHERE id = '$lesson';
DELETE FROM public.topics WHERE id = '$topic';
DELETE FROM auth.users WHERE id = '$caregiver';
SQL
  rm -rf "$tmp"
}
trap cleanup EXIT

psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
INSERT INTO auth.users (
  id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
) VALUES (
  '$caregiver', 'authenticated', 'authenticated',
  'concurrent-answer-test@example.invalid', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
);

INSERT INTO private.caregiver_consent_receipts (
  caregiver_id, notice_version, guardian_attested
) VALUES ('$caregiver', 'mathsbridge-privacy-notice-v1', true);

INSERT INTO public.learners (
  id, display_name, grade, status, learner_session_token_hash,
  learner_session_expires_at, learner_session_last_seen_at
) VALUES (
  '$learner', 'Concurrent Test Learner', 4, 'Active', repeat('a', 64),
  now() + interval '1 hour', now()
);

INSERT INTO public.caregiver_learners (id, caregiver_id, learner_id, status)
VALUES ('$link', '$caregiver', '$learner', 'Active');

INSERT INTO public.topics (id, grade, title, description, topic_order, status)
VALUES (
  '$topic', 4, 'Concurrent submission fixture', 'Disposable concurrency test',
  (SELECT COALESCE(max(topic_order), 0) + 1 FROM public.topics WHERE grade = 4),
  'Published'
);

INSERT INTO public.lessons (
  id, topic_id, sepedi_explanation, english_terms, worked_example, reviewer_note, status
) VALUES (
  '$lesson', '$topic', 'Karolwana', 'Fraction', '1/2', 'Test fixture reviewed', 'Published'
);

INSERT INTO public.practice_questions (
  id, lesson_id, question_text, options, correct_option, explanation, status
) VALUES (
  '$question', '$lesson', 'Choose one half', '["1/2","1/3"]'::jsonb,
  '1/2', 'One of two equal parts.', 'Published'
);

CREATE OR REPLACE FUNCTION public.mb_test_pause_attempt_insert()
RETURNS trigger
LANGUAGE plpgsql
AS \$function\$
BEGIN
  PERFORM pg_sleep(1);
  RETURN NEW;
END;
\$function\$;

CREATE TRIGGER mb_test_pause_attempt_insert
BEFORE INSERT ON public.attempts
FOR EACH ROW EXECUTE FUNCTION public.mb_test_pause_attempt_insert();
SQL

submit_sql="SELECT attempt_id FROM public.mb_submit_answer('$learner', '$question', '1/2', '$submission');"
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c "$submit_sql" > "$tmp/first" &
first_pid=$!
psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c "$submit_sql" > "$tmp/second" &
second_pid=$!
wait "$first_pid"
wait "$second_pid"

first_id="$(tr -d '[:space:]' < "$tmp/first")"
second_id="$(tr -d '[:space:]' < "$tmp/second")"
if [[ -z "$first_id" || "$first_id" != "$second_id" ]]; then
  echo "Concurrent retries returned different or empty Attempt IDs: '$first_id' / '$second_id'" >&2
  exit 1
fi

count="$(psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c \
  "SELECT count(*) FROM public.attempts WHERE learner_id = '$learner' AND submission_key = '$submission';")"
if [[ "$count" != "1" ]]; then
  echo "Expected exactly one Attempt for concurrent same-key submissions; found $count" >&2
  exit 1
fi

echo "PASS: two overlapping submissions with the same key returned Attempt $first_id and persisted exactly one row."

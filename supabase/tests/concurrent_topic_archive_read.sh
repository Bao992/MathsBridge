#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?DATABASE_URL must point to the disposable CI database}"
export PGPASSWORD="${PGPASSWORD:-postgres}"

caregiver="a2300000-0000-4000-8000-000000000001"
learner="a2300000-0000-4000-8000-000000000002"
link="a2300000-0000-4000-8000-000000000003"
topic="a2200000-0000-4000-8000-000000000002"
lesson="a2200000-0000-4000-8000-000000000003"
question="a2200000-0000-4000-8000-000000000004"

cleanup() {
  psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q <<SQL
DROP TRIGGER IF EXISTS mb_test_pause_topic_archive ON public.topics;
DROP FUNCTION IF EXISTS public.mb_test_pause_topic_archive();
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
  'concurrent-archive-test@example.invalid', '', now(),
  '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now()
);

INSERT INTO public.learners (
  id, display_name, grade, status, learner_session_token_hash,
  learner_session_expires_at, learner_session_last_seen_at
) VALUES (
  '$learner', 'Archive Race Test Learner', 4, 'Active', repeat('b', 64),
  now() + interval '1 hour', now()
);

INSERT INTO public.caregiver_learners (id, caregiver_id, learner_id, status)
VALUES ('$link', '$caregiver', '$learner', 'Active');

INSERT INTO public.topics (id, grade, title, description, topic_order, status)
VALUES (
  '$topic', 4, 'Concurrent archive fixture', 'Disposable archive/read race test',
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

CREATE OR REPLACE FUNCTION public.mb_test_pause_topic_archive()
RETURNS trigger
LANGUAGE plpgsql
AS \$function\$
BEGIN
  IF OLD.status = 'Published' AND NEW.status = 'Archived' THEN
    PERFORM pg_sleep(2);
  END IF;
  RETURN NEW;
END;
\$function\$;

CREATE TRIGGER mb_test_pause_topic_archive
BEFORE UPDATE OF status ON public.topics
FOR EACH ROW EXECUTE FUNCTION public.mb_test_pause_topic_archive();
SQL

PGAPPNAME=mb-topic-archive-race psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -q -c \
  "UPDATE public.topics SET status = 'Archived' WHERE id = '$topic';" &
archive_pid=$!

# Wait until the UPDATE is inside the trigger's deliberate sleep, guaranteeing
# that the learner read overlaps the still-uncommitted archive transaction.
archive_waiting=0
for _ in $(seq 1 50); do
  archive_waiting="$(psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c \
    "SELECT count(*) FROM pg_stat_activity WHERE application_name = 'mb-topic-archive-race' AND wait_event = 'PgSleep';")"
  if [[ "$archive_waiting" == "1" ]]; then break; fi
  sleep 0.1
done
if [[ "$archive_waiting" != "1" ]]; then
  echo "Archive transaction did not enter its synchronization sleep" >&2
  wait "$archive_pid"
  exit 1
fi
during="$(psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c \
  "SELECT (SELECT count(*) FROM public.mb_learner_lessons('$learner', '$topic')) || ':' || (SELECT count(*) FROM public.mb_learner_questions('$learner', '$lesson'));")"

if [[ "$during" != "1:1" ]]; then
  echo "Expected the overlapping read to see the still-committed Published version; got '$during'" >&2
  wait "$archive_pid"
  exit 1
fi

wait "$archive_pid"

after="$(psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -Atq -c \
  "SELECT (SELECT count(*) FROM public.mb_learner_lessons('$learner', '$topic')) || ':' || (SELECT count(*) FROM public.mb_learner_questions('$learner', '$lesson'));")"

if [[ "$after" != "0:0" ]]; then
  echo "Archived topic remained visible to a new learner read after commit: '$after'" >&2
  exit 1
fi

echo "PASS: overlapping MVCC read saw the pre-commit Published state; reads after archive commit returned no lesson or questions."

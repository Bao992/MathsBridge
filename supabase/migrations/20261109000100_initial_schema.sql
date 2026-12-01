-- MathsBridge Phase 2: initial schema and row-level security.
-- Apply only to the dedicated MathsBridge-Dev project after reviewing this migration.
-- Never run against the production-reserved project.

create extension if not exists pgcrypto with schema extensions;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated;

-- Nine PRD entities are retained. Authentication remains delegated to Supabase Auth.
create table if not exists public.caregivers (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null check (char_length(btrim(full_name)) between 1 and 80),
  email text not null unique,
  privacy_notice_accepted_at timestamptz,
  privacy_notice_version text,
  created_at timestamptz not null default now(),
  constraint caregiver_consent_pair check (
    (privacy_notice_accepted_at is null and privacy_notice_version is null)
    or (privacy_notice_accepted_at is not null and privacy_notice_version is not null)
  )
);

create table if not exists public.learners (
  id uuid primary key default gen_random_uuid(),
  display_name text not null check (char_length(btrim(display_name)) between 1 and 60),
  grade smallint not null check (grade between 4 and 7),
  status text not null default 'Active' check (status in ('Active', 'Archived')),
  -- Argon2id encoded hash is written/verified only by trusted server code.
  pin_hash text,
  pin_changed_at timestamptz,
  pin_failed_attempts smallint not null default 0 check (pin_failed_attempts between 0 and 5),
  pin_locked_until timestamptz,
  -- Only a SHA-256 digest of a high-entropy opaque session token is stored.
  learner_session_token_hash text,
  learner_session_expires_at timestamptz,
  learner_session_last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  constraint learner_pin_hash_format check (pin_hash is null or pin_hash like '$argon2id$%'),
  constraint learner_session_pair check (
    (learner_session_token_hash is null and learner_session_expires_at is null and learner_session_last_seen_at is null)
    or (learner_session_token_hash is not null and learner_session_expires_at is not null and learner_session_last_seen_at is not null)
  )
);

create table if not exists public.caregiver_learners (
  id uuid primary key default gen_random_uuid(),
  caregiver_id uuid not null references public.caregivers(id) on delete cascade,
  learner_id uuid not null references public.learners(id) on delete restrict,
  pairing_code_hash text,
  code_expires_at timestamptz,
  pairing_failed_attempts smallint not null default 0 check (pairing_failed_attempts between 0 and 5),
  pairing_locked_until timestamptz,
  status text not null default 'Active' check (status in ('Active', 'Unlinked', 'Expired')),
  created_at timestamptz not null default now(),
  constraint pairing_hash_expiry_pair check (
    (pairing_code_hash is null and code_expires_at is null)
    or (pairing_code_hash is not null and code_expires_at is not null)
  ),
  constraint pairing_hash_length check (pairing_code_hash is null or char_length(pairing_code_hash) <= 128),
  constraint caregiver_learner_unique unique (caregiver_id, learner_id)
);

create table if not exists public.topics (
  id uuid primary key default gen_random_uuid(),
  grade smallint not null check (grade between 4 and 7),
  title text not null check (char_length(btrim(title)) between 1 and 100),
  description text not null check (char_length(description) between 1 and 240),
  topic_order integer not null default 1 check (topic_order > 0),
  status text not null default 'Draft' check (status in ('Draft', 'Published', 'Archived')),
  constraint topics_grade_order_unique unique (grade, topic_order)
);

create table if not exists public.lessons (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null references public.topics(id) on delete restrict,
  sepedi_explanation text not null check (char_length(sepedi_explanation) between 1 and 5000),
  english_terms text not null check (char_length(english_terms) between 1 and 2000),
  worked_example text not null check (char_length(worked_example) between 1 and 3000),
  reviewer_note text not null check (char_length(btrim(reviewer_note)) between 1 and 500),
  status text not null default 'Draft' check (status in ('Draft', 'Published', 'Archived')),
  created_at timestamptz not null default now()
);

create table if not exists public.practice_questions (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete restrict,
  question_text text not null check (char_length(question_text) between 1 and 1000),
  options jsonb not null,
  correct_option text not null check (char_length(correct_option) between 1 and 100),
  explanation text not null check (char_length(explanation) between 1 and 1500),
  status text not null default 'Draft' check (status in ('Draft', 'Published', 'Archived')),
  constraint question_options_array check (
    case when jsonb_typeof(options) = 'array' then jsonb_array_length(options) between 2 and 4 else false end
  ),
  constraint question_correct_option_present check (options @> jsonb_build_array(correct_option))
);

create table if not exists public.attempts (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.learners(id) on delete cascade,
  question_id uuid not null references public.practice_questions(id) on delete restrict,
  selected_option text not null check (char_length(selected_option) between 1 and 100),
  is_correct boolean not null,
  submitted_at timestamptz not null default now()
);

create table if not exists public.home_activities (
  id uuid primary key default gen_random_uuid(),
  topic_id uuid not null unique references public.topics(id) on delete restrict,
  title text not null check (char_length(btrim(title)) between 1 and 100),
  materials text not null check (char_length(materials) between 1 and 250),
  steps text not null check (char_length(steps) between 1 and 1000),
  status text not null default 'Draft' check (status in ('Draft', 'Published', 'Archived'))
);

create table if not exists public.lesson_feedback (
  id uuid primary key default gen_random_uuid(),
  learner_id uuid not null references public.learners(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete restrict,
  category text not null check (category in ('Sepedi wording', 'Mathematics explanation', 'Other issue')),
  note text check (note is null or char_length(note) <= 300),
  created_at timestamptz not null default now()
);

-- Access helpers run with a fixed search_path and cannot be called by anonymous users.
create or replace function private.is_linked_caregiver(target_learner uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.caregiver_learners cl
    where cl.learner_id = target_learner
      and cl.caregiver_id = (select auth.uid())
      and cl.status = 'Active'
      and cl.pairing_code_hash is null
  );
$$;

create or replace function private.current_learner_id()
returns uuid language sql stable as $$
  select nullif((select auth.jwt() ->> 'learner_id'), '')::uuid;
$$;

create or replace function private.has_learner_context(target_learner uuid)
returns boolean language sql stable security definer set search_path = '' as $$
  select private.is_linked_caregiver(target_learner)
    or private.current_learner_id() = target_learner;
$$;

revoke all on function private.is_linked_caregiver(uuid) from public, anon;
revoke all on function private.current_learner_id() from public, anon;
revoke all on function private.has_learner_context(uuid) from public, anon;
grant execute on function private.is_linked_caregiver(uuid) to authenticated;
grant execute on function private.current_learner_id() to authenticated;
grant execute on function private.has_learner_context(uuid) to authenticated;

-- Create/update caregiver profile after Auth signup. Consent is captured at signup UI/API.
create or replace function public.handle_new_caregiver()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.caregivers (id, full_name, email, privacy_notice_accepted_at, privacy_notice_version)
  values (
    new.id,
    coalesce(nullif(btrim(new.raw_user_meta_data ->> 'full_name'), ''), 'Caregiver'),
    lower(new.email),
    case when new.raw_user_meta_data ->> 'privacy_notice_accepted' = 'true' then now() else null end,
    case when new.raw_user_meta_data ->> 'privacy_notice_accepted' = 'true' then nullif(new.raw_user_meta_data ->> 'privacy_notice_version', '') else null end
  )
  on conflict (id) do update set email = excluded.email;
  return new;
end;
$$;

 drop trigger if exists on_auth_user_created_mathbridge on auth.users;
create trigger on_auth_user_created_mathbridge
  after insert on auth.users
  for each row execute function public.handle_new_caregiver();

-- RLS is enabled for all nine application entities.
alter table public.caregivers enable row level security;
alter table public.learners enable row level security;
alter table public.caregiver_learners enable row level security;
alter table public.topics enable row level security;
alter table public.lessons enable row level security;
alter table public.practice_questions enable row level security;
alter table public.attempts enable row level security;
alter table public.home_activities enable row level security;
alter table public.lesson_feedback enable row level security;

-- Caregivers can only read/update their own safe profile fields.
create policy caregivers_select_own on public.caregivers for select to authenticated using (id = (select auth.uid()));
create policy caregivers_update_own on public.caregivers for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
revoke insert, delete on public.caregivers from anon, authenticated;
grant select, update (full_name) on public.caregivers to authenticated;

-- Learner rows are visible only through an active redeemed caregiver link or a signed learner claim.
create policy learners_select_scoped on public.learners for select to authenticated using (private.has_learner_context(id));
create policy learners_update_linked on public.learners for update to authenticated using (private.is_linked_caregiver(id)) with check (private.is_linked_caregiver(id));
revoke insert, delete on public.learners from anon, authenticated;
revoke select on public.learners from anon, authenticated;
grant select (id, display_name, grade, status, created_at) on public.learners to authenticated;
grant update (display_name, grade, status) on public.learners to authenticated;

create policy caregiver_learners_select_own on public.caregiver_learners for select to authenticated using (caregiver_id = (select auth.uid()));
create policy caregiver_learners_unlink_own on public.caregiver_learners for update to authenticated using (caregiver_id = (select auth.uid()) and status = 'Active') with check (caregiver_id = (select auth.uid()) and status = 'Unlinked');
revoke insert, delete on public.caregiver_learners from anon, authenticated;
revoke select on public.caregiver_learners from anon, authenticated;
grant select (id, caregiver_id, learner_id, code_expires_at, status, created_at) on public.caregiver_learners to authenticated;
grant update (status) on public.caregiver_learners to authenticated;

create policy topics_read_published on public.topics for select to authenticated using (status = 'Published');
create policy lessons_read_published on public.lessons for select to authenticated using (status = 'Published' and exists (select 1 from public.topics t where t.id = topic_id and t.status = 'Published'));
create policy questions_read_published on public.practice_questions for select to authenticated using (status = 'Published' and exists (select 1 from public.lessons l join public.topics t on t.id = l.topic_id where l.id = lesson_id and l.status = 'Published' and t.status = 'Published'));
create policy home_activities_read_published on public.home_activities for select to authenticated using (status = 'Published' and exists (select 1 from public.topics t where t.id = topic_id and t.status = 'Published'));

revoke insert, update, delete on public.topics, public.lessons, public.practice_questions, public.home_activities from anon, authenticated;
grant select on public.topics, public.lessons, public.home_activities to authenticated;
-- Correct answers are deliberately excluded from browser-readable columns.
grant select (id, lesson_id, question_text, options, explanation, status) on public.practice_questions to authenticated;

create policy attempts_select_scoped on public.attempts for select to authenticated using (private.has_learner_context(learner_id));
create policy attempts_insert_denied on public.attempts for insert to authenticated with check (false);
create policy attempts_update_denied on public.attempts for update to authenticated using (false) with check (false);
create policy attempts_delete_denied on public.attempts for delete to authenticated using (false);
revoke insert, update, delete on public.attempts from anon, authenticated;
grant select on public.attempts to authenticated;

-- Feedback creation is available only through submit_lesson_feedback(), which enforces rate limits.
create policy feedback_select_denied on public.lesson_feedback for select to authenticated using (false);
create policy feedback_update_denied on public.lesson_feedback for update to authenticated using (false) with check (false);
create policy feedback_delete_denied on public.lesson_feedback for delete to authenticated using (false);
revoke select, insert, update, delete on public.lesson_feedback from anon, authenticated;

-- Create a learner and one-time pairing code in one transaction. The raw code is returned once.
create or replace function public.create_learner_pairing(p_display_name text, p_grade smallint)
returns table (learner_id uuid, pairing_code text, expires_at timestamptz)
language plpgsql security definer set search_path = '' as $$
declare
  v_caregiver_id uuid := auth.uid();
  v_learner_id uuid;
  v_code text;
  v_alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_i integer;
begin
  if v_caregiver_id is null then raise exception 'Authentication required'; end if;
  if not exists (select 1 from public.caregivers c where c.id = v_caregiver_id and c.privacy_notice_accepted_at is not null and c.privacy_notice_version is not null) then
    raise exception 'Privacy Notice consent is required before creating a learner';
  end if;
  if p_display_name is null or char_length(btrim(p_display_name)) not between 1 and 60 or p_grade not between 4 and 7 then
    raise exception 'Invalid learner details';
  end if;
  for v_i in 1..8 loop
    v_code := coalesce(v_code, '') || substr(v_alphabet, 1 + (get_byte(extensions.gen_random_bytes(1), 0) % length(v_alphabet)), 1);
  end loop;
  insert into public.learners (display_name, grade) values (btrim(p_display_name), p_grade) returning id into v_learner_id;
  insert into public.caregiver_learners (caregiver_id, learner_id, pairing_code_hash, code_expires_at, status)
  values (v_caregiver_id, v_learner_id, extensions.crypt(v_code, extensions.gen_salt('bf', 12)), now() + interval '24 hours', 'Active');
  return query select v_learner_id, v_code, now() + interval '24 hours';
end;
$$;

-- Answer correctness is calculated here; browser clients cannot insert or mutate attempts.
create or replace function public.submit_answer(p_question_id uuid, p_selected_option text)
returns table (attempt_id uuid, is_correct boolean, explanation text)
language plpgsql security definer set search_path = '' as $$
declare
  v_learner_id uuid := private.current_learner_id();
  v_question public.practice_questions%rowtype;
  v_count integer;
  v_correct boolean;
  v_attempt_id uuid;
begin
  if v_learner_id is null then raise exception 'Active learner session required'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_learner_id::text, 0));
  if not exists (select 1 from public.learners l where l.id = v_learner_id and l.status = 'Active' and l.learner_session_expires_at > now() and l.learner_session_last_seen_at > now() - interval '30 minutes') then
    raise exception 'Learner session expired';
  end if;
  select q.* into v_question from public.practice_questions q join public.lessons l on l.id = q.lesson_id join public.topics t on t.id = l.topic_id
  where q.id = p_question_id and q.status = 'Published' and l.status = 'Published' and t.status = 'Published';
  if not found then raise exception 'This question is no longer available'; end if;
  if p_selected_option is null or not (v_question.options @> jsonb_build_array(p_selected_option)) then raise exception 'Selected option is invalid'; end if;
  select count(*) into v_count from public.attempts a where a.learner_id = v_learner_id and a.submitted_at > now() - interval '10 minutes';
  if v_count >= 20 then raise exception 'Answer submission limit reached. Try again shortly.'; end if;
  v_correct := p_selected_option = v_question.correct_option;
  insert into public.attempts (learner_id, question_id, selected_option, is_correct) values (v_learner_id, p_question_id, p_selected_option, v_correct) returning id into v_attempt_id;
  update public.learners set learner_session_last_seen_at = now() where id = v_learner_id;
  return query select v_attempt_id, v_correct, v_question.explanation;
end;
$$;

create or replace function public.submit_lesson_feedback(p_lesson_id uuid, p_category text, p_note text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_learner_id uuid := private.current_learner_id();
  v_feedback_id uuid;
  v_count integer;
begin
  if v_learner_id is null then raise exception 'Active learner session required'; end if;
  perform pg_advisory_xact_lock(hashtextextended(v_learner_id::text || ':feedback', 0));
  if p_category not in ('Sepedi wording', 'Mathematics explanation', 'Other issue') or (p_note is not null and char_length(p_note) > 300) then
    raise exception 'Invalid feedback details';
  end if;
  if not exists (select 1 from public.learners l where l.id = v_learner_id and l.status = 'Active' and l.learner_session_expires_at > now() and l.learner_session_last_seen_at > now() - interval '30 minutes') then
    raise exception 'Learner session expired';
  end if;
  if not exists (select 1 from public.lessons l where l.id = p_lesson_id and l.status = 'Published') then raise exception 'Lesson is unavailable'; end if;
  select count(*) into v_count from public.lesson_feedback f where f.learner_id = v_learner_id and f.created_at >= date_trunc('day', now() at time zone 'UTC') at time zone 'UTC';
  if v_count >= 5 then raise exception 'Daily feedback limit reached'; end if;
  insert into public.lesson_feedback (learner_id, lesson_id, category, note) values (v_learner_id, p_lesson_id, p_category, p_note) returning id into v_feedback_id;
  update public.learners set learner_session_last_seen_at = now() where id = v_learner_id;
  return v_feedback_id;
end;
$$;

revoke all on function public.create_learner_pairing(text, smallint) from public, anon;
revoke all on function public.submit_answer(uuid, text) from public, anon;
revoke all on function public.submit_lesson_feedback(uuid, text, text) from public, anon;
grant execute on function public.create_learner_pairing(text, smallint) to authenticated;
grant execute on function public.submit_answer(uuid, text) to authenticated;
grant execute on function public.submit_lesson_feedback(uuid, text, text) to authenticated;

-- Baseline indexes for joins, RLS predicates and progress queries.
create index if not exists caregiver_learners_caregiver_status_idx on public.caregiver_learners (caregiver_id, status);
create index if not exists caregiver_learners_learner_status_idx on public.caregiver_learners (learner_id, status);
create index if not exists lessons_topic_status_idx on public.lessons (topic_id, status);
create index if not exists questions_lesson_status_idx on public.practice_questions (lesson_id, status);
create index if not exists attempts_learner_submitted_idx on public.attempts (learner_id, submitted_at desc);
create index if not exists attempts_question_idx on public.attempts (question_id);
create index if not exists feedback_learner_created_idx on public.lesson_feedback (learner_id, created_at desc);
create index if not exists feedback_lesson_idx on public.lesson_feedback (lesson_id);

-- Prevent direct writes to privileged columns, including correctness and PIN/session hashes.
revoke update on public.learners from authenticated;
grant update (display_name, grade, status) on public.learners to authenticated;
revoke update on public.caregivers from authenticated;
grant update (full_name) on public.caregivers to authenticated;

comment on table public.caregivers is 'PRD entity: Caregiver. Consent receipt is attached to the caregiver account to retain the nine-entity model.';
comment on column public.learners.pin_hash is 'Argon2id encoded hash; set and verified only by trusted server code. Never expose to app clients.';
comment on column public.learners.learner_session_token_hash is 'SHA-256 digest of opaque learner session token; never store or expose raw token.';
comment on column public.caregiver_learners.pairing_code_hash is 'SHA-256 digest of one-time pairing code; raw code is shown once and never persisted.';

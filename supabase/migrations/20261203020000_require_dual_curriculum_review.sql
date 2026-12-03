-- Require independent Mathematics/CAPS and Sepedi approval for every lesson.
-- Reviewer evidence remains in the private schema and is written only by trusted code.
begin;
create table if not exists private.lesson_review_approvals (
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  review_type text not null check (review_type in ('mathematics_caps','sepedi')),
  reviewer_name text not null check (char_length(btrim(reviewer_name)) between 2 and 120),
  reviewer_role text not null check (char_length(btrim(reviewer_role)) between 2 and 160),
  reviewed_at timestamptz not null,
  source_reference text not null check (char_length(btrim(source_reference)) between 8 and 1000),
  content_sha256 text not null check (content_sha256 ~ '^[0-9a-f]{64}
  primary key (lesson_id, review_type)
);
alter table private.lesson_review_approvals enable row level security;
revoke all on table private.lesson_review_approvals from public, anon, authenticated;
grant usage on schema private to service_role;
grant select, insert, update, delete on table private.lesson_review_approvals to service_role;


-- Bind each approval to the exact reviewed topic, lesson, question and home
-- activity content. Any later edit invalidates both approvals automatically.
create or replace function private.mb_lesson_content_sha256(p_lesson_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $
  select encode(
    extensions.digest(
      convert_to(
        jsonb_build_object(
          'topic', jsonb_build_object(
            'grade', t.grade,
            'title', t.title,
            'description', t.description
          ),
          'lesson', jsonb_build_object(
            'sepedi_explanation', l.sepedi_explanation,
            'english_terms', l.english_terms,
            'worked_example', l.worked_example,
            'reviewer_note', l.reviewer_note
          ),
          'questions', coalesce((
            select jsonb_agg(jsonb_build_object(
              'question_text', q.question_text,
              'options', q.options,
              'correct_option', q.correct_option,
              'explanation', q.explanation
            ) order by q.id)
            from public.practice_questions q where q.lesson_id = l.id
          ), '[]'::jsonb),
          'home_activities', coalesce((
            select jsonb_agg(jsonb_build_object(
              'title', h.title, 'materials', h.materials, 'steps', h.steps
            ) order by h.id)
            from public.home_activities h where h.topic_id = t.id
          ), '[]'::jsonb)
        )::text,
        'UTF8'
      ),
      'sha256'
    ),
    'hex'
  )
  from public.lessons l
  join public.topics t on t.id = l.topic_id
  where l.id = p_lesson_id;
$;
revoke all on function private.mb_lesson_content_sha256(uuid) from public, anon, authenticated;
grant execute on function private.mb_lesson_content_sha256(uuid) to service_role;

create or replace function private.mb_is_translation_placeholder(p_text text)
returns boolean language sql immutable set search_path = ''
as $$
  select coalesce(lower(btrim(p_text)), '') ~
    '(translation[[:space:]-]+pending|pending[[:space:]-]+translation|sepedi[[:space:]-]+translation|to[[:space:]]+be[[:space:]]+translated|not[[:space:]]+yet[[:space:]]+translated|translation[[:space:]]+required|placeholder|lorem[[:space:]]+ipsum|todo([[:space:]]*:)?|phetolelo[[:space:]]+pending|phetolelo[[:space:]]+ya[[:space:]]+mathomo|nyaka[[:space:]]+tekolo[[:space:]]+ya[[:space:]]+setsebi)';
$$;
revoke all on function private.mb_is_translation_placeholder(text) from public, anon, authenticated;
grant execute on function private.mb_is_translation_placeholder(text) to service_role;

create or replace function public.mb_publish_topic(p_topic_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare v_lesson_count integer; v_question_count integer; v_unapproved integer; v_placeholder_count integer;
begin
  perform 1 from public.topics where id=p_topic_id and status='Draft' for update;
  if not found then raise exception 'Draft topic unavailable'; end if;

  select count(*) into v_lesson_count from public.lessons
  where topic_id=p_topic_id and status='Draft';
  if v_lesson_count=0 then raise exception 'A topic requires at least one draft lesson'; end if;

  select count(*) into v_unapproved
  from public.lessons le
  where le.topic_id=p_topic_id and le.status='Draft'
    and (
      not exists (select 1 from private.lesson_review_approvals ma
        where ma.lesson_id=le.id and ma.review_type='mathematics_caps' and ma.approved is true
          and char_length(btrim(ma.reviewer_name))>=2 and char_length(btrim(ma.reviewer_role))>=2
          and char_length(btrim(ma.source_reference))>=8
          and ma.content_sha256=private.mb_lesson_content_sha256(le.id))
      or not exists (select 1 from private.lesson_review_approvals se
        where se.lesson_id=le.id and se.review_type='sepedi' and se.approved is true
          and char_length(btrim(se.reviewer_name))>=2 and char_length(btrim(se.reviewer_role))>=2
          and char_length(btrim(se.source_reference))>=8
          and se.content_sha256=private.mb_lesson_content_sha256(le.id))
      or exists (select 1 from private.lesson_review_approvals ma
        join private.lesson_review_approvals se on se.lesson_id=ma.lesson_id and se.review_type='sepedi'
        where ma.lesson_id=le.id and ma.review_type='mathematics_caps'
          and ma.approved is true and se.approved is true
          and lower(btrim(ma.reviewer_name))=lower(btrim(se.reviewer_name)))
    );
  if v_unapproved>0 then
    raise exception 'Every draft lesson requires separate approved Mathematics/CAPS and Sepedi reviewers';
  end if;

  select count(*) into v_placeholder_count from public.lessons le
  where le.topic_id=p_topic_id and le.status='Draft'
    and (private.mb_is_translation_placeholder(le.sepedi_explanation)
      or private.mb_is_translation_placeholder(le.english_terms)
      or private.mb_is_translation_placeholder(le.worked_example));
  if v_placeholder_count>0 then raise exception 'Sepedi lesson contains translation placeholder text'; end if;

  if exists (select 1 from public.lessons le where le.topic_id=p_topic_id and le.status='Draft'
    and (char_length(btrim(le.sepedi_explanation))=0 or char_length(btrim(le.english_terms))=0
      or char_length(btrim(le.worked_example))=0 or char_length(btrim(le.reviewer_note))=0))
  then raise exception 'Lesson content is incomplete'; end if;

  select count(*) into v_question_count from public.practice_questions q
  join public.lessons le on le.id=q.lesson_id
  where le.topic_id=p_topic_id and le.status='Draft' and q.status='Draft';
  if v_question_count<3 then raise exception 'A topic requires at least three draft practice questions'; end if;

  update public.lessons set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.practice_questions q set status='Published' from public.lessons le
    where le.id=q.lesson_id and le.topic_id=p_topic_id and le.status='Published' and q.status='Draft';
  update public.home_activities set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.topics set status='Published' where id=p_topic_id;
  return true;
end;
$$;
revoke all on function public.mb_publish_topic(uuid) from public, anon, authenticated;
grant execute on function public.mb_publish_topic(uuid) to service_role;
commit;
),
  approved boolean not null default false,
  primary key (lesson_id, review_type)
);
alter table private.lesson_review_approvals enable row level security;
revoke all on table private.lesson_review_approvals from public, anon, authenticated;
grant usage on schema private to service_role;
grant select, insert, update, delete on table private.lesson_review_approvals to service_role;

create or replace function private.mb_is_translation_placeholder(p_text text)
returns boolean language sql immutable set search_path = ''
as $$
  select coalesce(lower(btrim(p_text)), '') ~
    '(translation[[:space:]-]+pending|pending[[:space:]-]+translation|sepedi[[:space:]-]+translation|to[[:space:]]+be[[:space:]]+translated|not[[:space:]]+yet[[:space:]]+translated|translation[[:space:]]+required|placeholder|lorem[[:space:]]+ipsum|todo([[:space:]]*:)?|phetolelo[[:space:]]+pending|phetolelo[[:space:]]+ya[[:space:]]+mathomo|nyaka[[:space:]]+tekolo[[:space:]]+ya[[:space:]]+setsebi)';
$$;
revoke all on function private.mb_is_translation_placeholder(text) from public, anon, authenticated;
grant execute on function private.mb_is_translation_placeholder(text) to service_role;

create or replace function public.mb_publish_topic(p_topic_id uuid)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare v_lesson_count integer; v_question_count integer; v_unapproved integer; v_placeholder_count integer;
begin
  perform 1 from public.topics where id=p_topic_id and status='Draft' for update;
  if not found then raise exception 'Draft topic unavailable'; end if;

  select count(*) into v_lesson_count from public.lessons
  where topic_id=p_topic_id and status='Draft';
  if v_lesson_count=0 then raise exception 'A topic requires at least one draft lesson'; end if;

  select count(*) into v_unapproved
  from public.lessons le
  where le.topic_id=p_topic_id and le.status='Draft'
    and (
      not exists (select 1 from private.lesson_review_approvals ma
        where ma.lesson_id=le.id and ma.review_type='mathematics_caps' and ma.approved is true
          and char_length(btrim(ma.reviewer_name))>=2 and char_length(btrim(ma.reviewer_role))>=2
          and char_length(btrim(ma.source_reference))>=8)
      or not exists (select 1 from private.lesson_review_approvals se
        where se.lesson_id=le.id and se.review_type='sepedi' and se.approved is true
          and char_length(btrim(se.reviewer_name))>=2 and char_length(btrim(se.reviewer_role))>=2
          and char_length(btrim(se.source_reference))>=8)
      or exists (select 1 from private.lesson_review_approvals ma
        join private.lesson_review_approvals se on se.lesson_id=ma.lesson_id and se.review_type='sepedi'
        where ma.lesson_id=le.id and ma.review_type='mathematics_caps'
          and ma.approved is true and se.approved is true
          and lower(btrim(ma.reviewer_name))=lower(btrim(se.reviewer_name)))
    );
  if v_unapproved>0 then
    raise exception 'Every draft lesson requires separate approved Mathematics/CAPS and Sepedi reviewers';
  end if;

  select count(*) into v_placeholder_count from public.lessons le
  where le.topic_id=p_topic_id and le.status='Draft'
    and private.mb_is_translation_placeholder(le.sepedi_explanation);
  if v_placeholder_count>0 then raise exception 'Sepedi lesson contains translation placeholder text'; end if;

  if exists (select 1 from public.lessons le where le.topic_id=p_topic_id and le.status='Draft'
    and (char_length(btrim(le.sepedi_explanation))=0 or char_length(btrim(le.english_terms))=0
      or char_length(btrim(le.worked_example))=0 or char_length(btrim(le.reviewer_note))=0))
  then raise exception 'Lesson content is incomplete'; end if;

  select count(*) into v_question_count from public.practice_questions q
  join public.lessons le on le.id=q.lesson_id
  where le.topic_id=p_topic_id and le.status='Draft' and q.status='Draft';
  if v_question_count<3 then raise exception 'A topic requires at least three draft practice questions'; end if;

  update public.lessons set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.practice_questions q set status='Published' from public.lessons le
    where le.id=q.lesson_id and le.topic_id=p_topic_id and le.status='Published' and q.status='Draft';
  update public.home_activities set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.topics set status='Published' where id=p_topic_id;
  return true;
end;
$$;
revoke all on function public.mb_publish_topic(uuid) from public, anon, authenticated;
grant execute on function public.mb_publish_topic(uuid) to service_role;
commit;

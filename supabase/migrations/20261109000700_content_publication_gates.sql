-- Content review metadata and a trusted publication gate.
alter table public.lessons
  add column if not exists reviewed_by text,
  add column if not exists reviewed_at timestamptz,
  add column if not exists review_source text;

alter table public.lessons
  add constraint lesson_review_metadata_pair check (
    (reviewed_by is null and reviewed_at is null and review_source is null)
    or (reviewed_by is not null and reviewed_at is not null and review_source is not null)
  );

create or replace function public.mb_publish_topic(p_topic_id uuid)
returns boolean
language plpgsql security definer set search_path = ''
as $$
declare v_grade smallint; v_lesson_count integer; v_question_count integer; v_unreviewed integer;
begin
  select grade into v_grade from public.topics where id=p_topic_id and status='Draft' for update;
  if not found then raise exception 'Draft topic unavailable'; end if;
  select count(*),count(*) filter(where reviewed_by is null or btrim(reviewed_by)='' or reviewed_at is null or review_source is null or btrim(review_source)='')
    into v_lesson_count,v_unreviewed
  from public.lessons where topic_id=p_topic_id and status='Draft';
  if v_lesson_count=0 or v_unreviewed>0 then
    raise exception 'Every draft lesson must have documented review before publication';
  end if;
  select count(*) into v_question_count
  from public.practice_questions q join public.lessons le on le.id=q.lesson_id
  where le.topic_id=p_topic_id and q.status='Draft';
  if v_question_count<3 then raise exception 'A topic requires at least three draft practice questions'; end if;
  if exists(
    select 1 from public.lessons le
    where le.topic_id=p_topic_id and (
      char_length(btrim(le.sepedi_explanation))=0
      or char_length(btrim(le.english_terms))=0
      or char_length(btrim(le.worked_example))=0
      or char_length(btrim(le.reviewer_note))=0
    )
  ) then raise exception 'Lesson content is incomplete'; end if;

  update public.lessons set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.practice_questions q set status='Published'
  from public.lessons le where le.id=q.lesson_id and le.topic_id=p_topic_id and q.status='Draft';
  update public.home_activities set status='Published' where topic_id=p_topic_id and status='Draft';
  update public.topics set status='Published' where id=p_topic_id;
  return true;
end;
$$;

revoke all on function public.mb_publish_topic(uuid) from public,anon,authenticated;
grant execute on function public.mb_publish_topic(uuid) to service_role;

create or replace function public.mb_content_release_readiness()
returns table(grade smallint,published_topics bigint,topics_with_three_questions bigint,ready_for_minimum_content boolean)
language sql stable security definer set search_path = ''
as $$
  with grades as (select generate_series(4,7)::smallint as grade),
  counts as (
    select t.grade,count(*) filter(where t.status='Published')::bigint as published_topics,
      count(*) filter(where t.status='Published' and (
        select count(*) from public.lessons le join public.practice_questions q on q.lesson_id=le.id
        where le.topic_id=t.id and le.status='Published' and q.status='Published'
      )>=3)::bigint as topics_with_three_questions
    from public.topics t group by t.grade
  )
  select g.grade,coalesce(c.published_topics,0),coalesce(c.topics_with_three_questions,0),
    coalesce(c.published_topics,0)>=2 and coalesce(c.topics_with_three_questions,0)>=2
  from grades g left join counts c on c.grade=g.grade order by g.grade;
$$;
revoke all on function public.mb_content_release_readiness() from public,anon,authenticated;
grant execute on function public.mb_content_release_readiness() to service_role;

-- The learner browser must not read explanations before answer submission.
revoke select (explanation) on public.practice_questions from anon, authenticated;

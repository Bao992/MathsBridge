-- Grade-scoped learner catalogue and caregiver unlink correction.
-- Apply only after 001, 003 and 004 have been reviewed and tested on an isolated DB.

create or replace function public.mb_learner_lessons(p_learner_id uuid, p_topic_id uuid)
returns table(id uuid, topic_id uuid, sepedi_explanation text, english_terms text, worked_example text)
language sql stable security definer set search_path = ''
as $$
  select le.id, le.topic_id, le.sepedi_explanation, le.english_terms, le.worked_example
  from public.learners l
  join public.topics t on t.grade=l.grade
  join public.lessons le on le.topic_id=t.id
  where l.id=p_learner_id and l.status='Active'
    and l.learner_session_expires_at>now()
    and l.learner_session_last_seen_at>now()-interval '30 minutes'
    and t.id=p_topic_id and t.status='Published' and le.status='Published';
$$;

create or replace function public.mb_learner_questions(p_learner_id uuid, p_lesson_id uuid)
returns table(id uuid, lesson_id uuid, question_text text, options jsonb)
language sql stable security definer set search_path = ''
as $$
  select q.id,q.lesson_id,q.question_text,q.options
  from public.learners l
  join public.topics t on t.grade=l.grade
  join public.lessons le on le.topic_id=t.id
  join public.practice_questions q on q.lesson_id=le.id
  where l.id=p_learner_id and l.status='Active'
    and l.learner_session_expires_at>now()
    and l.learner_session_last_seen_at>now()-interval '30 minutes'
    and le.id=p_lesson_id and t.status='Published'
    and le.status='Published' and q.status='Published';
$$;

revoke all on function public.mb_learner_lessons(uuid,uuid) from public,anon,authenticated;
revoke all on function public.mb_learner_questions(uuid,uuid) from public,anon,authenticated;
grant execute on function public.mb_learner_lessons(uuid,uuid) to service_role;
grant execute on function public.mb_learner_questions(uuid,uuid) to service_role;

-- A caregiver unlink invalidates the active pairing digest as well as the legacy hash.
create or replace function public.mb_caregiver_unlink_learner(
  p_caregiver_id uuid, p_learner_id uuid
) returns boolean
language plpgsql security definer set search_path = ''
as $$
declare v_updated integer;
begin
  update public.caregiver_learners
  set status='Unlinked', pairing_code_hash=null, pairing_code_digest=null,
      code_expires_at=null, pairing_failed_attempts=0, pairing_locked_until=null
  where caregiver_id=p_caregiver_id and learner_id=p_learner_id and status='Active';
  get diagnostics v_updated=row_count;
  if v_updated=0 then return false; end if;
  update public.learners set learner_session_token_hash=null,
      learner_session_expires_at=null, learner_session_last_seen_at=null
  where id=p_learner_id;
  return true;
end;
$$;
revoke all on function public.mb_caregiver_unlink_learner(uuid,uuid) from public,anon,authenticated;
grant execute on function public.mb_caregiver_unlink_learner(uuid,uuid) to service_role;


-- Enforce grade membership at the point of answer submission and feedback too.
create or replace function public.mb_submit_answer(p_learner_id uuid,p_question_id uuid,p_selected_option text)
returns table(attempt_id uuid,is_correct boolean,explanation text)
language plpgsql security definer set search_path = ''
as $$
declare v_question public.practice_questions%rowtype; v_count integer; v_correct boolean; v_attempt uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_learner_id::text,0));
  if not exists(
    select 1 from public.learners l
    where l.id=p_learner_id and l.status='Active'
      and l.learner_session_expires_at>now()
      and l.learner_session_last_seen_at>now()-interval '30 minutes'
  ) then raise exception 'Learner session expired'; end if;
  select q.* into v_question
  from public.practice_questions q
  join public.lessons le on le.id=q.lesson_id
  join public.topics t on t.id=le.topic_id
  join public.learners l on l.id=p_learner_id and l.grade=t.grade
  where q.id=p_question_id and q.status='Published'
    and le.status='Published' and t.status='Published';
  if not found then raise exception 'Question unavailable'; end if;
  if p_selected_option is null or not(v_question.options @> jsonb_build_array(p_selected_option)) then
    raise exception 'Invalid answer';
  end if;
  select count(*) into v_count from public.attempts a
  where a.learner_id=p_learner_id and a.submitted_at>now()-interval '10 minutes';
  if v_count>=20 then raise exception 'Answer submission limit reached'; end if;
  v_correct := p_selected_option=v_question.correct_option;
  insert into public.attempts(learner_id,question_id,selected_option,is_correct)
  values(p_learner_id,p_question_id,p_selected_option,v_correct) returning id into v_attempt;
  update public.learners set learner_session_last_seen_at=now() where id=p_learner_id;
  return query select v_attempt,v_correct,v_question.explanation;
end;
$$;

create or replace function public.mb_submit_lesson_feedback(p_learner_id uuid,p_lesson_id uuid,p_category text,p_note text default null)
returns uuid language plpgsql security definer set search_path = ''
as $$
declare v_id uuid; v_count integer;
begin
  perform pg_advisory_xact_lock(hashtextextended(p_learner_id::text||':feedback',0));
  if not exists(
    select 1 from public.learners l
    where l.id=p_learner_id and l.status='Active'
      and l.learner_session_expires_at>now()
      and l.learner_session_last_seen_at>now()-interval '30 minutes'
  ) then raise exception 'Learner session expired'; end if;
  if p_category not in ('Sepedi wording','Mathematics explanation','Other issue')
    or (p_note is not null and char_length(p_note)>300) then raise exception 'Invalid feedback'; end if;
  if not exists(
    select 1 from public.lessons le
    join public.topics t on t.id=le.topic_id
    join public.learners l on l.id=p_learner_id and l.grade=t.grade
    where le.id=p_lesson_id and le.status='Published' and t.status='Published'
  ) then raise exception 'Lesson unavailable'; end if;
  select count(*) into v_count from public.lesson_feedback f
  where f.learner_id=p_learner_id
    and f.created_at>=date_trunc('day',now() at time zone 'UTC') at time zone 'UTC';
  if v_count>=5 then raise exception 'Daily feedback limit reached'; end if;
  insert into public.lesson_feedback(learner_id,lesson_id,category,note)
  values(p_learner_id,p_lesson_id,p_category,p_note) returning id into v_id;
  update public.learners set learner_session_last_seen_at=now() where id=p_learner_id;
  return v_id;
end;
$$;
revoke all on function public.mb_submit_answer(uuid,uuid,text) from public,anon,authenticated;
revoke all on function public.mb_submit_lesson_feedback(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.mb_submit_answer(uuid,uuid,text) to service_role;
grant execute on function public.mb_submit_lesson_feedback(uuid,uuid,text,text) to service_role;


-- Rule-based learner progress summary (PRD BR6 and BR7).
create or replace function public.mb_learner_progress(p_learner_id uuid)
returns table(
  topic_id uuid, topic_title text, topic_order integer,
  total_attempts bigint, correct_attempts bigint,
  accuracy_percent integer, topic_status text, last_attempt_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  with topic_attempts as (
    select t.id as topic_id, t.title, t.topic_order,
      count(a.id)::bigint as total_attempts,
      count(a.id) filter(where a.is_correct)::bigint as correct_attempts,
      max(a.submitted_at) as last_attempt_at
    from public.learners l
    join public.topics t on t.grade=l.grade and t.status='Published'
    left join public.lessons le on le.topic_id=t.id and le.status='Published'
    left join public.practice_questions q on q.lesson_id=le.id and q.status='Published'
    left join public.attempts a on a.question_id=q.id and a.learner_id=l.id
    where l.id=p_learner_id and l.status='Active'
      and l.learner_session_expires_at>now()
      and l.learner_session_last_seen_at>now()-interval '30 minutes'
    group by t.id,t.title,t.topic_order
  )
  select topic_id,title,topic_order,total_attempts,correct_attempts,
    case when total_attempts=0 then 0 else round(100.0*correct_attempts/total_attempts)::integer end,
    case when total_attempts=0 then 'Not started'
      when total_attempts<5 then 'Practising'
      when 100.0*correct_attempts/total_attempts>=80 then 'Doing well'
      else 'Practise again' end,
    last_attempt_at
  from topic_attempts
  order by last_attempt_at desc nulls last,topic_order
  limit 100;
$$;

create or replace function public.mb_learner_home_activities(p_learner_id uuid)
returns table(topic_id uuid, topic_title text, title text, materials text, steps text)
language sql stable security definer set search_path = ''
as $$
  select t.id,t.title,h.title,h.materials,h.steps
  from public.learners l
  join public.topics t on t.grade=l.grade and t.status='Published'
  join public.home_activities h on h.topic_id=t.id and h.status='Published'
  where l.id=p_learner_id and l.status='Active'
    and l.learner_session_expires_at>now()
    and l.learner_session_last_seen_at>now()-interval '30 minutes'
  order by t.topic_order;
$$;

revoke all on function public.mb_learner_progress(uuid) from public,anon,authenticated;
revoke all on function public.mb_learner_home_activities(uuid) from public,anon,authenticated;
grant execute on function public.mb_learner_progress(uuid) to service_role;
grant execute on function public.mb_learner_home_activities(uuid) to service_role;

-- Caregiver topic-level view is scoped to an active caregiver-learner link.
create or replace function public.mb_caregiver_topic_progress(p_caregiver_id uuid)
returns table(
  learner_id uuid, topic_id uuid, topic_title text,
  total_attempts bigint, correct_attempts bigint,
  accuracy_percent integer, topic_status text, last_attempt_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  with stats as (
    select l.id as learner_id,t.id as topic_id,t.title,
      count(a.id)::bigint as total_attempts,
      count(a.id) filter(where a.is_correct)::bigint as correct_attempts,
      max(a.submitted_at) as last_attempt_at
    from public.caregiver_learners cl
    join public.learners l on l.id=cl.learner_id and l.status='Active'
    join public.topics t on t.grade=l.grade and t.status='Published'
    left join public.lessons le on le.topic_id=t.id and le.status='Published'
    left join public.practice_questions q on q.lesson_id=le.id and q.status='Published'
    left join public.attempts a on a.question_id=q.id and a.learner_id=l.id
    where cl.caregiver_id=p_caregiver_id and cl.status='Active'
    group by l.id,t.id,t.title
  )
  select learner_id,topic_id,title,total_attempts,correct_attempts,
    case when total_attempts=0 then 0 else round(100.0*correct_attempts/total_attempts)::integer end,
    case when total_attempts=0 then 'Not started'
      when total_attempts<5 then 'Practising'
      when 100.0*correct_attempts/total_attempts>=80 then 'Doing well'
      else 'Practise again' end,
    last_attempt_at
  from stats
  order by learner_id,last_attempt_at desc nulls last;
$$;
revoke all on function public.mb_caregiver_topic_progress(uuid) from public,anon,authenticated;
grant execute on function public.mb_caregiver_topic_progress(uuid) to service_role;


create or replace function public.mb_caregiver_home_activities(p_caregiver_id uuid)
returns table(learner_id uuid,learner_name text,topic_title text,activity_title text,materials text,steps text)
language sql stable security definer set search_path = ''
as $$
  select l.id,l.display_name,t.title,h.title,h.materials,h.steps
  from public.caregiver_learners cl
  join public.learners l on l.id=cl.learner_id and l.status='Active'
  join public.topics t on t.grade=l.grade and t.status='Published'
  join public.home_activities h on h.topic_id=t.id and h.status='Published'
  where cl.caregiver_id=p_caregiver_id and cl.status='Active'
  order by l.display_name,t.topic_order;
$$;
revoke all on function public.mb_caregiver_home_activities(uuid) from public,anon,authenticated;
grant execute on function public.mb_caregiver_home_activities(uuid) to service_role;

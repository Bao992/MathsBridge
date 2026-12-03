-- Return bilingual feedback and home activity fields to authenticated learner sessions.
-- The selected option remains the canonical English option value; Sepedi is display-only.
begin;
drop function public.mb_submit_answer(uuid,uuid,text,uuid);
create function public.mb_submit_answer(p_learner_id uuid,p_question_id uuid,p_selected_option text,p_submission_key uuid)
returns table(attempt_id uuid,is_correct boolean,explanation text,explanation_sepedi text)
language plpgsql security definer set search_path=''
as $function$
declare v_question public.practice_questions%rowtype; v_count integer; v_correct boolean; v_attempt uuid; v_existing public.attempts%rowtype;
begin
 if p_submission_key is null then raise exception 'Submission key is required'; end if;
 perform pg_advisory_xact_lock(hashtextextended(p_learner_id::text,0));
 if not exists(select 1 from public.learners l where l.id=p_learner_id and l.status='Active'
  and l.learner_session_expires_at>now() and l.learner_session_last_seen_at>now()-interval '30 minutes'
  and exists(select 1 from public.caregiver_learners cl where cl.learner_id=l.id and cl.status='Active')) then
  raise exception 'Learner session expired';
 end if;
 select q.* into v_question from public.practice_questions q join public.lessons le on le.id=q.lesson_id
 join public.topics t on t.id=le.topic_id join public.learners l on l.id=p_learner_id and l.grade=t.grade
 where q.id=p_question_id and q.status='Published' and le.status='Published' and t.status='Published';
 if not found then raise exception 'Question unavailable'; end if;
 if p_selected_option is null or not(v_question.options @> jsonb_build_array(p_selected_option)) then raise exception 'Invalid answer'; end if;
 select a.* into v_existing from public.attempts a where a.learner_id=p_learner_id and a.submission_key=p_submission_key;
 if found then
  if v_existing.question_id<>p_question_id or v_existing.selected_option<>p_selected_option then
   raise exception 'Submission key was already used for a different answer';
  end if;
  return query select v_existing.id,v_existing.is_correct,v_question.explanation,v_question.explanation_sepedi; return;
 end if;
 select count(*) into v_count from public.attempts a where a.learner_id=p_learner_id and a.submitted_at>now()-interval '10 minutes';
 if v_count>=20 then raise exception 'Answer submission limit reached'; end if;
 v_correct:=p_selected_option=v_question.correct_option;
 insert into public.attempts(learner_id,question_id,selected_option,is_correct,submission_key)
 values(p_learner_id,p_question_id,p_selected_option,v_correct,p_submission_key) returning id into v_attempt;
 update public.learners set learner_session_last_seen_at=now() where id=p_learner_id;
 return query select v_attempt,v_correct,v_question.explanation,v_question.explanation_sepedi;
end;
$function$;
revoke all on function public.mb_submit_answer(uuid,uuid,text,uuid) from public,anon,authenticated;
grant execute on function public.mb_submit_answer(uuid,uuid,text,uuid) to service_role;

drop function public.mb_learner_home_activities(uuid);
create function public.mb_learner_home_activities(p_learner_id uuid)
returns table(topic_id uuid,topic_title text,title text,materials text,steps text,topic_title_sepedi text,title_sepedi text,materials_sepedi text,steps_sepedi text)
language sql stable security definer set search_path=''
as $function$
 select t.id,t.title,h.title,h.materials,h.steps,t.title_sepedi,h.title_sepedi,h.materials_sepedi,h.steps_sepedi
 from public.learners l join public.topics t on t.grade=l.grade and t.status='Published'
 join public.home_activities h on h.topic_id=t.id and h.status='Published'
 where l.id=p_learner_id and l.status='Active' and l.learner_session_expires_at>now()
 and l.learner_session_last_seen_at>now()-interval '30 minutes'
 and exists(select 1 from public.caregiver_learners cl where cl.learner_id=l.id and cl.status='Active')
 order by t.topic_order;
$function$;
revoke all on function public.mb_learner_home_activities(uuid) from public,anon,authenticated;
grant execute on function public.mb_learner_home_activities(uuid) to service_role;
commit;

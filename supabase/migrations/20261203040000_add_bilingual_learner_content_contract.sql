-- Bilingual learner content contract.
-- Sepedi values are draft content and remain unpublished until independent
-- Mathematics/CAPS and Sepedi approvals are recorded against this fingerprint.
begin;
alter table public.topics add column if not exists title_sepedi text, add column if not exists description_sepedi text;
alter table public.lessons add column if not exists worked_example_sepedi text;
alter table public.practice_questions add column if not exists question_text_sepedi text, add column if not exists options_sepedi jsonb, add column if not exists explanation_sepedi text;
alter table public.home_activities add column if not exists title_sepedi text, add column if not exists materials_sepedi text, add column if not exists steps_sepedi text;
comment on column public.lessons.worked_example_sepedi is 'AI-assisted Sepedi draft; requires independent Sepedi review before publication.';
comment on column public.practice_questions.question_text_sepedi is 'AI-assisted Sepedi draft; requires independent Sepedi review before publication.';
comment on column public.practice_questions.options_sepedi is 'Sepedi labels aligned by array position with canonical English options; never used for scoring.';
comment on column public.practice_questions.explanation_sepedi is 'AI-assisted Sepedi draft; requires independent Sepedi review before publication.';
comment on column public.home_activities.steps_sepedi is 'AI-assisted Sepedi draft; requires independent Sepedi review before publication.';

create or replace function private.mb_lesson_content_sha256(p_lesson_id uuid)
returns text language sql stable security definer set search_path=''
as $function$
 select encode(extensions.digest(convert_to(jsonb_build_object(
  'topic',jsonb_build_object('grade',t.grade,'title',t.title,'description',t.description,'title_sepedi',t.title_sepedi,'description_sepedi',t.description_sepedi),
  'lesson',jsonb_build_object('sepedi_explanation',l.sepedi_explanation,'english_terms',l.english_terms,'worked_example',l.worked_example,'worked_example_sepedi',l.worked_example_sepedi,'reviewer_note',l.reviewer_note),
  'questions',coalesce((select jsonb_agg(jsonb_build_object('question_text',q.question_text,'question_text_sepedi',q.question_text_sepedi,'options',q.options,'options_sepedi',q.options_sepedi,'correct_option',q.correct_option,'explanation',q.explanation,'explanation_sepedi',q.explanation_sepedi) order by q.id) from public.practice_questions q where q.lesson_id=l.id),'[]'::jsonb),
  'home_activities',coalesce((select jsonb_agg(jsonb_build_object('title',h.title,'title_sepedi',h.title_sepedi,'materials',h.materials,'materials_sepedi',h.materials_sepedi,'steps',h.steps,'steps_sepedi',h.steps_sepedi) order by h.id) from public.home_activities h where h.topic_id=t.id),'[]'::jsonb)
 )::text,'UTF8'),'sha256'),'hex')
 from public.lessons l join public.topics t on t.id=l.topic_id where l.id=p_lesson_id;
$function$;
revoke all on function private.mb_lesson_content_sha256(uuid) from public,anon,authenticated;
grant execute on function private.mb_lesson_content_sha256(uuid) to service_role;

drop function public.mb_learner_lessons(uuid,uuid);
create function public.mb_learner_lessons(p_learner_id uuid,p_topic_id uuid)
returns table(id uuid,topic_id uuid,sepedi_explanation text,english_terms text,worked_example text,worked_example_sepedi text,title_sepedi text,description_sepedi text)
language sql stable security definer set search_path=''
as $function$
 select le.id,le.topic_id,le.sepedi_explanation,le.english_terms,le.worked_example,le.worked_example_sepedi,t.title_sepedi,t.description_sepedi
 from public.learners l join public.topics t on t.grade=l.grade join public.lessons le on le.topic_id=t.id
 where l.id=p_learner_id and l.status='Active' and l.learner_session_expires_at>now()
 and l.learner_session_last_seen_at>now()-interval '30 minutes'
 and exists(select 1 from public.caregiver_learners cl where cl.learner_id=l.id and cl.status='Active')
 and t.id=p_topic_id and t.status='Published' and le.status='Published';
$function$;
revoke all on function public.mb_learner_lessons(uuid,uuid) from public,anon,authenticated;
grant execute on function public.mb_learner_lessons(uuid,uuid) to service_role;

drop function public.mb_learner_questions(uuid,uuid);
create function public.mb_learner_questions(p_learner_id uuid,p_lesson_id uuid)
returns table(id uuid,lesson_id uuid,question_text text,options jsonb,question_text_sepedi text,options_sepedi jsonb,explanation text,explanation_sepedi text)
language sql stable security definer set search_path=''
as $function$
 select q.id,q.lesson_id,q.question_text,q.options,q.question_text_sepedi,q.options_sepedi,q.explanation,q.explanation_sepedi
 from public.learners l join public.topics t on t.grade=l.grade join public.lessons le on le.topic_id=t.id join public.practice_questions q on q.lesson_id=le.id
 where l.id=p_learner_id and l.status='Active' and l.learner_session_expires_at>now()
 and l.learner_session_last_seen_at>now()-interval '30 minutes'
 and exists(select 1 from public.caregiver_learners cl where cl.learner_id=l.id and cl.status='Active')
 and le.id=p_lesson_id and t.status='Published' and le.status='Published' and q.status='Published';
$function$;
revoke all on function public.mb_learner_questions(uuid,uuid) from public,anon,authenticated;
grant execute on function public.mb_learner_questions(uuid,uuid) to service_role;

create or replace function private.mb_require_bilingual_content_before_publish()
returns trigger language plpgsql security definer set search_path=''
as $function$
declare v_missing integer;
begin
 if old.status is distinct from new.status and new.status='Published' then
  select count(*) into v_missing from public.lessons le join public.topics t on t.id=le.topic_id
  where t.id=new.id and (
   nullif(btrim(t.title_sepedi),'') is null or nullif(btrim(t.description_sepedi),'') is null
   or nullif(btrim(le.worked_example_sepedi),'') is null
   or exists(select 1 from public.practice_questions q where q.lesson_id=le.id and (
    nullif(btrim(q.question_text_sepedi),'') is null or q.options_sepedi is null
    or jsonb_typeof(q.options_sepedi)<>'array' or jsonb_array_length(q.options_sepedi)<>jsonb_array_length(q.options)
    or nullif(btrim(q.explanation_sepedi),'') is null))
   or exists(select 1 from public.home_activities h where h.topic_id=t.id and (
    nullif(btrim(h.title_sepedi),'') is null or nullif(btrim(h.materials_sepedi),'') is null or nullif(btrim(h.steps_sepedi),'') is null))
  );
  if v_missing>0 then raise exception 'Bilingual Sepedi content is incomplete; topic cannot be published'; end if;
 end if;
 return new;
end;
$function$;
drop trigger if exists trg_require_bilingual_content_before_publish on public.topics;
create trigger trg_require_bilingual_content_before_publish before update of status on public.topics for each row execute function private.mb_require_bilingual_content_before_publish();
revoke all on function private.mb_require_bilingual_content_before_publish() from public,anon,authenticated;
grant execute on function private.mb_require_bilingual_content_before_publish() to service_role;
commit;

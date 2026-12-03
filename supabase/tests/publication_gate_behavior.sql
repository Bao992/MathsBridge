-- Disposable behavioural proof for the two-reviewer publication gate.
-- Run only after all migrations on the isolated CI database. Everything rolls back.
begin;
do $$
declare
  v_topic uuid := gen_random_uuid();
  v_lesson uuid := gen_random_uuid();
  v_same_reviewer_rejected boolean := false;
  v_unapproved_rejected boolean := false;
  v_single_review_rejected boolean := false;
  v_placeholder_rejected boolean := false;
  v_published boolean := false;
begin
  insert into public.topics(id,grade,title,description,title_sepedi,description_sepedi,topic_order,status)
  values (v_topic,4,'Publication gate disposable fixture','CI-only synthetic fixture; never learner curriculum.',
    'Teko ya kgatišo','Teko ya CI fela; ga se kharikhulamo ya barutwana.',900001,'Draft');

  insert into public.lessons(id,topic_id,sepedi_explanation,english_terms,worked_example,worked_example_sepedi,reviewer_note,
    status,reviewed_by,reviewed_at,review_source)
  values (v_lesson,v_topic,'Sepedi translation pending qualified mathematics-language review.',
    'fraction; numerator; denominator','One half is 1/2.','Seripa-gare ke 1/2.','Disposable CI fixture only.',
    'Draft','Legacy generic reviewer',now(),'CI fixture');

  insert into public.practice_questions(lesson_id,question_text,options,correct_option,explanation,
    question_text_sepedi,options_sepedi,explanation_sepedi,status)
  values
    (v_lesson,'Fixture question 1','["A","B"]'::jsonb,'A','Fixture explanation.',
      'Potšišo ya teko 1','["A","B"]'::jsonb,'Tlhaloso ya teko 1.','Draft'),
    (v_lesson,'Fixture question 2','["A","B"]'::jsonb,'A','Fixture explanation.',
      'Potšišo ya teko 2','["A","B"]'::jsonb,'Tlhaloso ya teko 2.','Draft'),
    (v_lesson,'Fixture question 3','["A","B"]'::jsonb,'A','Fixture explanation.',
      'Potšišo ya teko 3','["A","B"]'::jsonb,'Tlhaloso ya teko 3.','Draft');

  execute 'set local role service_role';
  begin
    perform public.mb_publish_topic(v_topic);
    raise exception 'TEST_SENTINEL: unapproved lesson published';
  exception when raise_exception then
    if sqlerrm = 'TEST_SENTINEL: unapproved lesson published' then raise; end if;
    if position('separate approved Mathematics/CAPS and Sepedi reviewers' in sqlerrm)=0 then raise; end if;
    v_unapproved_rejected := true;
  end;
  execute 'reset role';
  if not v_unapproved_rejected then raise exception 'Unapproved lesson was not rejected'; end if;

  insert into private.lesson_review_approvals(lesson_id,review_type,reviewer_name,reviewer_role,reviewed_at,source_reference,content_sha256,approved)
  values (v_lesson,'mathematics_caps','Maths Reviewer','Qualified Mathematics/CAPS teacher',now(),'CAPS + ATP reference; CI fixture',private.mb_lesson_content_sha256(v_lesson),true);

  execute 'set local role service_role';
  begin
    perform public.mb_publish_topic(v_topic);
    raise exception 'TEST_SENTINEL: single approval published';
  exception when raise_exception then
    if sqlerrm = 'TEST_SENTINEL: single approval published' then raise; end if;
    if position('separate approved Mathematics/CAPS and Sepedi reviewers' in sqlerrm)=0 then raise; end if;
    v_single_review_rejected := true;
  end;
  execute 'reset role';
  if not v_single_review_rejected then raise exception 'Single-review approval was not rejected'; end if;

  insert into private.lesson_review_approvals(lesson_id,review_type,reviewer_name,reviewer_role,reviewed_at,source_reference,content_sha256,approved)
  values (v_lesson,'sepedi','Maths Reviewer','Qualified Sepedi mathematics-language reviewer',now(),'Sepedi terminology reference; CI fixture',private.mb_lesson_content_sha256(v_lesson),true);

  execute 'set local role service_role';
  begin
    perform public.mb_publish_topic(v_topic);
    raise exception 'TEST_SENTINEL: same reviewer approved both disciplines';
  exception when raise_exception then
    if sqlerrm = 'TEST_SENTINEL: same reviewer approved both disciplines' then raise; end if;
    if position('separate approved Mathematics/CAPS and Sepedi reviewers' in sqlerrm)=0 then raise; end if;
    v_same_reviewer_rejected := true;
  end;
  execute 'reset role';
  if not v_same_reviewer_rejected then raise exception 'Same reviewer was allowed to approve both disciplines'; end if;

  update private.lesson_review_approvals
  set reviewer_name='Sepedi Reviewer', reviewer_role='Qualified Sepedi mathematics-language reviewer'
  where lesson_id=v_lesson and review_type='sepedi';


  -- Any edit after approval must invalidate the review snapshot.
  update public.lessons set reviewer_note=reviewer_note || ' revised' where id=v_lesson;
  execute 'set local role service_role';
  begin
    perform public.mb_publish_topic(v_topic);
    raise exception 'TEST_SENTINEL: edited content retained stale approval';
  exception when raise_exception then
    if sqlerrm = 'TEST_SENTINEL: edited content retained stale approval' then raise; end if;
    if position('separate approved Mathematics/CAPS and Sepedi reviewers' in sqlerrm)=0 then raise; end if;
  end;
  execute 'reset role';
  update private.lesson_review_approvals
  set content_sha256=private.mb_lesson_content_sha256(v_lesson)
  where lesson_id=v_lesson;

  execute 'set local role service_role';
  begin
    perform public.mb_publish_topic(v_topic);
    raise exception 'TEST_SENTINEL: translation placeholder published';
  exception when raise_exception then
    if sqlerrm = 'TEST_SENTINEL: translation placeholder published' then raise; end if;
    if position('translation placeholder' in sqlerrm)=0 then raise; end if;
    v_placeholder_rejected := true;
  end;
  execute 'reset role';
  if not v_placeholder_rejected then raise exception 'Translation placeholder was not rejected'; end if;

  update public.lessons
  set sepedi_explanation='Dikarolwana di bontšha dikarolo tše di lekanago tša selo ka moka.'
  where id=v_lesson;
  update private.lesson_review_approvals
  set content_sha256=private.mb_lesson_content_sha256(v_lesson)
  where lesson_id=v_lesson;

  execute 'set local role service_role';
  v_published := public.mb_publish_topic(v_topic);
  execute 'reset role';

  if v_published is not true
    or (select status from public.topics where id=v_topic) <> 'Published'
    or (select status from public.lessons where id=v_lesson) <> 'Published'
    or (select count(*) from public.practice_questions where lesson_id=v_lesson and status='Published') <> 3 then
    raise exception 'Valid independent approvals did not publish the disposable fixture consistently';
  end if;
end;
$$;
rollback;

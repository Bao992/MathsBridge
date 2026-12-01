-- Fictional, non-published starter catalogue for local/development testing.
-- All Sepedi text is deliberately marked Draft and must be reviewed by a fluent
-- Sepedi educator and a Mathematics/CAPS reviewer before any publication.
do $$
declare
  v_topic uuid;
  v_lesson uuid;
begin
  insert into public.topics(grade,title,description,topic_order,status)
  values
    (4,'Fractions','Understand fractions as equal parts of a whole.',1,'Draft'),
    (4,'2D shapes','Identify and describe two-dimensional shapes.',2,'Draft'),
    (5,'Fractions and equivalent fractions','Compare and recognise equivalent fractions.',1,'Draft'),
    (5,'Measurement','Explore measurement concepts and units.',2,'Draft'),
    (6,'Decimals','Understand place value and decimal notation.',1,'Draft'),
    (6,'Geometry','Explore angles and properties of shapes.',2,'Draft'),
    (7,'Integers','Explore positive and negative integers.',1,'Draft'),
    (7,'Ratio and proportion','Explore multiplicative relationships.',2,'Draft')
  on conflict (grade,topic_order) do nothing;

  select id into v_topic from public.topics where grade=4 and topic_order=1;
  select id into v_lesson from public.lessons where topic_id=v_topic order by created_at limit 1;

  if v_lesson is null then
    insert into public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
    values (
      v_topic,
      'Karolwana e bontšha karolo ya selo ka moka. Selo se swanetše go arolwa ka dikarolo tše di lekanago. Mohlala, ge re arola apola ka dikarolo tše pedi tše di lekanago gomme ra tšea karolo e tee, re tšere seripa-gare. [Phetolelo ya mathomo — e nyaka tekolo ya setsebi sa Sepedi.]',
      'Fraction; numerator; denominator; equal parts; half.',
      'A whole is divided into 2 equal parts. One part is 1/2. The bottom number (denominator) tells us the number of equal parts. The top number (numerator) tells us how many parts are selected.',
      'Draft content for interface testing only. Verify Sepedi terminology, spelling, age suitability, mathematical accuracy and CAPS alignment with qualified reviewers before publishing.',
      'Draft'
    ) returning id into v_lesson;
  end if;

  insert into public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
  select v_lesson,'Which fraction represents one out of two equal parts?','["1/2","1/3","2/3","2/2"]'::jsonb,'1/2','One of two equal parts is written as 1/2. The denominator is 2 and the numerator is 1.','Draft'
  where not exists(select 1 from public.practice_questions where lesson_id=v_lesson and question_text='Which fraction represents one out of two equal parts?');

  insert into public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
  select v_lesson,'A shape is divided into 4 equal parts. Three parts are shaded. Which fraction is shaded?','["1/4","2/4","3/4","4/3"]'::jsonb,'3/4','Three of the four equal parts are shaded, so the fraction is 3/4.','Draft'
  where not exists(select 1 from public.practice_questions where lesson_id=v_lesson and question_text='A shape is divided into 4 equal parts. Three parts are shaded. Which fraction is shaded?');

  insert into public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
  select v_lesson,'Which fraction is greater: 1/2 or 1/4?','["1/2","1/4","They are equal","Cannot tell"]'::jsonb,'1/2','One half is greater than one quarter because the same whole is divided into fewer equal parts.','Draft'
  where not exists(select 1 from public.practice_questions where lesson_id=v_lesson and question_text='Which fraction is greater: 1/2 or 1/4?');

  insert into public.home_activities(topic_id,title,materials,steps,status)
  values(v_topic,'Fractions with paper','Paper, pencil and child-safe scissors','Fold a sheet of paper into two equal parts. Open it and describe one part as one half. Fold again to explore four equal parts. Adult supervision is recommended when using scissors.','Draft')
  on conflict(topic_id) do nothing;
end $$;

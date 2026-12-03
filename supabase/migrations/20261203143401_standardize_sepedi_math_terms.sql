-- Standardize selected Grade 4/7 Sepedi technical terms against the DBE
-- Sepedi Mathematics terminology reference. All fields remain AI-assisted Drafts.
UPDATE public.lessons l
SET
  sepedi_explanation=replace(replace(replace(sepedi_explanation,
    'Flow diagram e bontšha kamoo input e fetogago output ka morago ga go diriša molao.',
    'Folootšekeramo (flow diagram) e bontšha kamoo tsenyo e fetogago setšweletšwa ka morago ga go diriša molao.'),
    'input','tsenyo'),'output','setšweletšwa'),
  worked_example_sepedi=replace(replace(replace(worked_example_sepedi,
    'Flow diagram e bontšha phetogo ya input go output.',
    'Folootšekeramo e bontšha phetogo ya tsenyo go setšweletšwa.'),
    'input','tsenyo'),'output','setšweletšwa')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='Geometric Patterns';

UPDATE public.lessons l
SET
  sepedi_explanation=replace(replace(sepedi_explanation,'input','tsenyo'),'output','setšweletšwa'),
  worked_example_sepedi=replace(replace(worked_example_sepedi,'input','tsenyo'),'output','setšweletšwa')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='Numeric Patterns';

UPDATE public.practice_questions q
SET
  question_text_sepedi=replace(replace(replace(question_text_sepedi,'nomoro ya mathomo','tsenyo'),'poelo','setšweletšwa'),'Molao wa go elela','Molao wa folootšekeramo'),
  explanation_sepedi=replace(replace(replace(explanation_sepedi,'nomoro ya mathomo','tsenyo'),'poelo','setšweletšwa'),'Tšhate ya go elela','Folootšekeramo')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=4 AND t.title IN ('Geometric Patterns','Numeric Patterns');

UPDATE public.lessons l
SET
  sepedi_explanation=replace(replace(replace(replace(replace(sepedi_explanation,'Flow diagram','Folootšekeramo (flow diagram)'),'input','tsenyo'),'output','setšweletšwa'),'inputs','ditsenyo'),'outputs','ditšweletšwa'),
  worked_example_sepedi=replace(replace(replace(replace(replace(replace(worked_example_sepedi,'Flow diagram','Folootšekeramo (flow diagram)'),'flow diagram','folootšekeramo'),'input','tsenyo'),'output','setšweletšwa'),'inputs','ditsenyo'),'outputs','ditšweletšwa')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Functions and Relationships';

UPDATE public.practice_questions q
SET
  question_text_sepedi=replace(replace(replace(replace(replace(question_text_sepedi,'Tšhate ya go elela','Folootšekeramo'),'nomoro ya mathomo','tsenyo'),'poelo','setšweletšwa'),'output','setšweletšwa'),'input','tsenyo'),
  explanation_sepedi=replace(replace(replace(replace(replace(explanation_sepedi,'Tšhate ya go elela','Folootšekeramo'),'nomoro ya mathomo','tsenyo'),'poelo','setšweletšwa'),'output','setšweletšwa'),'input','tsenyo')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Functions and Relationships';

UPDATE public.home_activities h
SET steps_sepedi=replace(replace(replace(replace(replace(steps_sepedi,'flow diagram','folootšekeramo'),'di-input','ditsenyo'),'di-output','ditšweletšwa'),'input','tsenyo'),'output','setšweletšwa')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade IN (4,7)
  AND t.title IN ('Geometric Patterns','Numeric Patterns','Functions and Relationships');

UPDATE public.lessons l
SET
  sepedi_explanation=replace(sepedi_explanation,'mothaladi wa dinomoro','mothalopalo'),
  worked_example_sepedi=replace(worked_example_sepedi,'mothaladi wa dinomoro','mothalopalo')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.practice_questions q
SET
  question_text_sepedi=replace(question_text_sepedi,'mothaladi wa dinomoro','mothalopalo'),
  explanation_sepedi=replace(explanation_sepedi,'mothaladi wa dinomoro','mothalopalo')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.home_activities h
SET steps_sepedi=replace(steps_sepedi,'mothaladi wa dinomoro','mothalopalo')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Integers';

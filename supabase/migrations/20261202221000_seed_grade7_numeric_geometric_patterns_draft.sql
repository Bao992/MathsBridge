-- Grade 7 numeric and geometric patterns: English draft lesson aligned to 2026 ATP Term 2.
-- Also correct the Grade 7 Integers ATP allocation in its reviewer note.
BEGIN;

UPDATE public.lessons l
SET reviewer_note = '2026 Grade 7 ATP Term 2, 12.5 hours: count forwards/backwards in integers for any interval; recognise, order and compare integers; add and subtract integers; recognise/use commutative and associative properties of integer addition. Avoid multiplication/division of integers in this draft. Sepedi translation and Mathematics teacher review required.'
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers'
  AND l.reviewer_note LIKE '2026 Grade 7 ATP Term 2, 7 hours:%';

WITH target AS (
  SELECT id FROM public.topics
  WHERE grade=7 AND title='Numeric and Geometric Patterns'
  ORDER BY topic_order LIMIT 1
), inserted_topic AS (
  INSERT INTO public.topics(grade,title,description,topic_order,status)
  SELECT 7,'Numeric and Geometric Patterns',
    'Investigate, extend, represent and explain numeric and geometric patterns.',
    3,'Draft'
  WHERE NOT EXISTS (SELECT 1 FROM target)
  RETURNING id
), chosen_topic AS (
  SELECT id FROM target UNION ALL SELECT id FROM inserted_topic
), lesson AS (
  INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
  SELECT t.id,
    'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
    'numeric pattern; geometric pattern; term; sequence; difference; ratio; diagram; table; rule; general rule; justify',
    $lesson$
A pattern is an arrangement of numbers, shapes or objects that follows a rule. A numeric pattern uses numbers. A geometric pattern uses shapes or objects arranged in a way that can be extended.

Look for what changes and what stays the same. Some number patterns increase by the same amount each time. For example, 4, 7, 10, 13 increases by 3 each time. The rule is “start at 4 and add 3”. Other patterns do not have a constant difference. For example, 2, 4, 8, 16 doubles each time. Its rule is “multiply the previous term by 2”. Do not assume every pattern has a constant difference or ratio.

A geometric pattern can be represented with pictures or objects. Imagine a row of connected squares made from matchsticks. One square uses 4 matchsticks. Each new square shares one side with the previous square, so each extra square adds 3 matchsticks. The totals are 4, 7, 10, 13. A drawing can help you see and explain the number pattern.

Tables help organise patterns. Write the term number in one column and the pattern value in another. For the matchstick pattern, term numbers 1, 2, 3, 4 match values 4, 7, 10, 13. Use the table to describe how the value changes and to predict a later term.

You can create your own numeric or geometric pattern. Show it with numbers, a drawing or objects, and a table where useful. Describe the rule in your own words. Explain why the rule works for the terms shown, and check that it also works for a later term.
$lesson$,
    '2026 Grade 7 Mathematics ATP Term 2: 9 hours. Investigate and extend numeric and geometric patterns; look for relationships in patterns represented physically, diagrammatically and in tables; include patterns not limited to constant difference or ratio and patterns of learners’ own creation; describe and justify general rules in own words. Sepedi translation and Mathematics teacher review required.',
    'Draft'
  FROM chosen_topic t
  WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
  RETURNING id,topic_id
), selected AS (
  SELECT id,topic_id FROM lesson
  UNION ALL
  SELECT l.id,l.topic_id FROM public.lessons l
  JOIN chosen_topic t ON t.id=l.topic_id
  WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s
CROSS JOIN (VALUES
('What is the next number in the pattern 5, 8, 11, 14, ...?','["15","16","17","18"]','17','The pattern adds 3 each time, so 14 + 3 = 17.'),
('Which rule describes 3, 6, 12, 24, ...?','["Add 3 each time","Add 6 each time","Multiply by 2 each time","Subtract 2 each time"]','Multiply by 2 each time','Each term is twice the term before it.'),
('A geometric pattern has 1 square in Stage 1, 2 joined squares in Stage 2 and 3 joined squares in Stage 3. If each new square shares one side, how many matchsticks are needed for Stage 2?','["5","6","7","8"]','7','The first square uses 4 matchsticks and the second adds 3, giving 7.'),
('The table shows term numbers 1, 2, 3 and values 4, 7, 10. What is the value at term 4 if the same rule continues?','["11","12","13","14"]','13','The value increases by 3 each term: 10 + 3 = 13.'),
('Which sequence does NOT have a constant difference?','["2, 5, 8, 11","10, 8, 6, 4","1, 4, 9, 16","7, 12, 17, 22"]','1, 4, 9, 16','The differences are 3, 5 and 7, so they are not constant.'),
('What should you do when explaining a general rule for a pattern?','["State a rule and show how it fits the observed terms","Only give the next number","Copy the pattern without explaining it","Change the rule for each term"]','State a rule and show how it fits the observed terms','A general rule describes the relationship and should be justified using the pattern.'),
('A learner creates a pattern and records it in a table. Which information is most useful for checking the rule?','["Only the colours used","Term numbers and their matching values","The learner’s name","The page number"]','Term numbers and their matching values','A table pairs each term number with its value so the relationship can be checked.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (
  SELECT 1 FROM public.practice_questions p
  WHERE p.lesson_id=s.id AND p.question_text=q.question_text
);

INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Create a pattern and explain its rule','Paper, pencil, ruler, and small objects such as buttons or bottle tops',
'Make a growing pattern using small objects or draw a pattern using squares or triangles. Show at least four stages. Record the stage number and the number of objects or shapes in a table. Write the rule in your own words and use it to predict Stage 5. Check your prediction by building or drawing the next stage. Then create a number pattern that does not increase by the same amount each time and explain its rule.',
'Draft'
FROM public.topics t
WHERE t.grade=7 AND t.title='Numeric and Geometric Patterns'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);

COMMIT;
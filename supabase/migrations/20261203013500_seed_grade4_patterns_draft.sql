-- Seed Grade 4 Geometric and Numeric Patterns as reviewed-pending draft content.
-- Aligned to DBE 2026 Grade 4 Mathematics ATP Term 2.
-- Sepedi translation and teacher review are required before publication.
BEGIN;
INSERT INTO public.topics(grade,title,description,topic_order,status)
VALUES
 (4,'Geometric Patterns','Investigate and extend geometric patterns, describe rules and determine input and output values.',4,'Draft'),
 (4,'Numeric Patterns','Investigate and extend numeric patterns involving constant differences or ratios.',5,'Draft')
ON CONFLICT DO NOTHING;

WITH topic AS (
 SELECT id FROM public.topics WHERE grade=4 AND title='Geometric Patterns' AND status='Draft' LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'geometric pattern; repeat; grow; shrink; rule; input; output; flow diagram',
 $lesson$
A geometric pattern is made by arranging shapes or objects in a sequence. Each new step follows a rule.

Example: Build a row of joined squares using matchsticks. One square needs 4 matchsticks. When another square is joined along one side, it shares that side, so 3 more matchsticks are needed.
Step 1: 4 matchsticks
Step 2: 7 matchsticks
Step 3: 10 matchsticks
The number of matchsticks increases by 3 each time. The rule is: start at 4 and add 3 for each new step.

A flow diagram shows how an input changes into an output. If the rule is “multiply by 2, then add 1”, input 3 gives output 7 because 3 × 2 + 1 = 7.

Describe what changes and what stays the same. A pattern does not have to grow by the same number each time; look carefully at the shapes and the rule.
$lesson$,
 'English draft aligned to DBE 2026 Grade 4 Mathematics ATP Term 2, Geometric Patterns (6 hours): investigate and extend geometric patterns, including sequences not limited to constant difference or ratio and learner-created patterns; describe rules in learners’ own words; determine input/output values and rules using flow diagrams. Sepedi translation and Mathematics teacher review required before publication.',
 'Draft'
 FROM topic t WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
 RETURNING id,topic_id
), selected AS (
 SELECT id,topic_id FROM lesson
 UNION ALL
 SELECT l.id,l.topic_id FROM public.lessons l JOIN topic t ON t.id=l.topic_id
 WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s CROSS JOIN (VALUES
 ('A row of joined squares uses 4 matchsticks for the first square and 3 more for each new square. How many are used for 3 squares?','["7","9","10","12"]','10','4 + 3 + 3 = 10 matchsticks.'),
 ('In the sequence 4, 7, 10, 13, what is the next number?','["14","15","16","17"]','16','The sequence increases by 3 each time.'),
 ('A flow rule is “multiply the input by 2, then add 1”. What output comes from input 4?','["7","8","9","10"]','9','4 × 2 + 1 = 9.'),
 ('Which description best explains a geometric pattern?','["A list of unrelated numbers","A sequence made by arranging shapes or objects using a rule","A single drawing","A measurement unit"]','A sequence made by arranging shapes or objects using a rule','Geometric patterns use shapes or objects arranged according to a rule.'),
 ('A pattern has 2, 5, 8, 11 objects in its steps. What changes each time?','["Subtract 2","Add 2","Add 3","Multiply by 3"]','Add 3','The number of objects increases by 3 each step.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);

WITH topic AS (
 SELECT id FROM public.topics WHERE grade=4 AND title='Numeric Patterns' AND status='Draft' LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'numeric pattern; sequence; term; constant difference; constant ratio; rule; input; output',
 $lesson$
A numeric pattern is a sequence of numbers that follows a rule. Look at how one term changes to the next.

Constant difference: 5, 8, 11, 14, ... Add 3 each time. The next term is 17.

Constant ratio: 2, 4, 8, 16, ... Multiply by 2 each time. The next term is 32.

A rule can also describe a relationship between an input and an output. If the rule is “add 6”, input 4 gives output 10. If the rule is “multiply by 3”, input 4 gives output 12.

To find a rule:
1. Compare neighbouring terms.
2. Check whether the same amount is added or subtracted, or whether the same number is multiplied or divided.
3. Test your rule on more than one pair of terms.
4. Explain the rule in your own words.
$lesson$,
 'English draft aligned to DBE 2026 Grade 4 Mathematics ATP Term 2, Numeric Patterns (9 hours): investigate and extend numeric patterns involving a constant difference or ratio, including learner-created sequences; describe observed relationships and rules in learners’ own words. Sepedi translation and Mathematics teacher review required before publication.',
 'Draft'
 FROM topic t WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
 RETURNING id,topic_id
), selected AS (
 SELECT id,topic_id FROM lesson
 UNION ALL
 SELECT l.id,l.topic_id FROM public.lessons l JOIN topic t ON t.id=l.topic_id
 WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s CROSS JOIN (VALUES
 ('What is the next number in 6, 10, 14, 18, ...?','["20","21","22","24"]','22','Add 4 each time.'),
 ('What is the next number in 3, 6, 12, 24, ...?','["30","36","42","48"]','48','Multiply by 2 each time.'),
 ('What is the constant difference in 15, 12, 9, 6, ...?','["−2","−3","3","6"]','−3','Subtract 3 each time.'),
 ('A rule says “add 7”. What is the output for input 8?','["14","15","16","17"]','15','8 + 7 = 15.'),
 ('Which sequence has a constant ratio of 3?','["2, 5, 8, 11","3, 6, 9, 12","2, 6, 18, 54","10, 8, 6, 4"]','2, 6, 18, 54','Each term is multiplied by 3.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);

INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Make a shape pattern','Paper, pencil and safe small objects such as bottle tops',
'Create a pattern using shapes or safe objects. Draw the first four steps. Write what changes from one step to the next and describe the rule in your own words. Ask an adult to check whether your rule matches every step.','Draft'
FROM public.topics t WHERE t.grade=4 AND t.title='Geometric Patterns' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);

INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Number pattern hunt','Paper and pencil',
'Create one number sequence that adds the same number each time and another that multiplies by the same number each time. Write the first five terms of each sequence. Circle the rule and explain how you checked it.','Draft'
FROM public.topics t WHERE t.grade=4 AND t.title='Numeric Patterns' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
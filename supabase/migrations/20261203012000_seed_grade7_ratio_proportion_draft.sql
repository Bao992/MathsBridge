-- Seed Grade 7 Ratio and Proportion draft content.
-- DBE 2026 Grade 7 Mathematics ATP Term 1: ratio, rate and sharing in a given ratio.
-- English draft only; qualified Sepedi translation and teacher review required before publication.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics
 WHERE grade=7 AND lower(title)='ratio and proportion' AND status='Draft'
 ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'ratio; rate; equivalent ratios; simplify; compare quantities; share in a ratio; unit rate',
 $lesson$
A ratio compares two or more quantities. A ratio compares quantities of the same kind, such as 2 red counters to 3 blue counters. Write this as 2:3 and say “2 to 3”. Keep the order clear: red to blue is not the same as blue to red.

Ratios can be simplified in the same way as fractions. Divide every part by the same common factor. For example, 6:9 simplifies to 2:3 because both numbers can be divided by 3. Equivalent ratios describe the same comparison: 2:3, 4:6 and 6:9 are equivalent.

To check whether two ratios are equivalent, simplify both or multiply/divide every part by the same number. If 3:5 is multiplied by 2, it becomes 6:10.

A rate compares quantities of different kinds, for example kilometres travelled in hours or the price of apples per kilogram. A car travels 120 km in 2 hours. Its average rate is 120 ÷ 2 = 60 km per hour. Always include the units when writing a rate.

Sharing in a given ratio means dividing a total into parts that follow the ratio. To share 30 sweets in the ratio 2:3, first add the ratio parts: 2 + 3 = 5. One part is 30 ÷ 5 = 6 sweets. The first share is 2 × 6 = 12 sweets and the second share is 3 × 6 = 18 sweets. Check: 12 + 18 = 30.

When solving a ratio problem:
1. Identify what is being compared and keep the order.
2. Simplify or find equivalent ratios if needed.
3. For sharing, add the ratio parts and divide the total by that sum.
4. For rates, divide the first quantity by the second and keep the units.
5. Check that the answer makes sense in the context.
$lesson$,
 'DBE 2026 Grade 7 Mathematics ATP Term 1 includes comparing quantities of the same kind (ratio), comparing quantities of different kinds (rate), and sharing in a given ratio where the whole is given. This draft also teaches equivalent ratios and simplification as supporting concepts. Sepedi translation and Mathematics teacher review required before publication.',
 'Draft'
 FROM target t
 WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
 RETURNING id,topic_id
), selected AS (
 SELECT id,topic_id FROM lesson
 UNION ALL
 SELECT l.id,l.topic_id FROM public.lessons l JOIN target t ON t.id=l.topic_id
 WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s CROSS JOIN (VALUES
('Simplify the ratio 6:9.','["1:3","2:3","3:2","6:3"]','2:3','Divide both parts by their greatest common factor, 3.'),
('Which ratio is equivalent to 3:5?','["3:10","5:3","6:10","9:10"]','6:10','Multiply both parts by 2: 3 × 2 : 5 × 2 = 6:10.'),
('A basket has 2 red apples and 3 green apples. What is the ratio of red apples to green apples?','["3:2","2:3","2:5","3:5"]','2:3','The order is red first, green second, so the ratio is 2:3.'),
('A cyclist travels 45 km in 3 hours. What is the average rate?','["15 km/h","42 km/h","48 km/h","135 km/h"]','15 km/h','Divide distance by time: 45 ÷ 3 = 15 km per hour.'),
('Share 40 counters in the ratio 3:5. How many counters does the first person receive?','["8","15","24","25"]','15','There are 3 + 5 = 8 parts. Each part is 40 ÷ 8 = 5, so the first share is 3 × 5 = 15.'),
('Which statement about a rate is correct?','["It compares quantities of the same kind only","It compares quantities of different kinds","It never uses units","It must always be written as a fraction"]','It compares quantities of different kinds','A rate compares different kinds of quantities, such as kilometres and hours.'),
('A total of 36 stickers is shared in the ratio 1:2. How many stickers does the second person receive?','["12","18","24","30"]','24','There are 1 + 2 = 3 parts. Each part is 36 ÷ 3 = 12, so the second share is 2 × 12 = 24.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Ratios and rates around you','Paper, pencil and safe household objects such as counters, beans or bottle tops',
'Make two groups of objects using different colours or types. Record the ratio of the first group to the second group, then simplify it. Double both groups and explain why the ratio stays equivalent. Next, choose a safe everyday rate to investigate, such as pages read in minutes or the number of steps taken in a minute. Record both quantities, calculate the rate and include its units. Finally, use 24 objects to demonstrate sharing in the ratio 1:3 and check that all objects have been shared.',
'Draft'
FROM public.topics t
WHERE t.grade=7 AND lower(t.title)='ratio and proportion' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
-- Seed Grade 5 common fractions as English draft content.
-- Aligned to DBE 2026 Grade 5 Mathematics ATP Term 2.
-- Sepedi translation and teacher review are required before publication.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics
 WHERE grade=5 AND title='Fractions and equivalent fractions' AND status='Draft'
 ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'common fraction; numerator; denominator; equivalent fractions; mixed number; whole; equal parts; sharing; division',
 $lesson$
A fraction describes equal parts of a whole or a group. In the fraction 3/4, the denominator 4 tells us that the whole is divided into four equal parts. The numerator 3 tells us that three of those parts are being counted.

Equivalent fractions name the same amount. For example, 1/2 = 2/4 = 3/6. The pieces are a different size, but the amount shaded is the same. Use a drawing or fraction strip to check equivalence.

To compare fractions with the same denominator, compare the numerators. For example, 5/8 is greater than 3/8 because five eighths is more than three eighths. Grade 5 learners should compare and order common fractions to at least twelfths.

When adding or subtracting fractions with the same denominator, keep the denominator and add or subtract the numerators:
2/7 + 3/7 = 5/7
6/9 - 2/9 = 4/9
The parts must be the same size before combining them.

A mixed number has a whole-number part and a fraction part. For example, 1 2/5 means one whole and two fifths. When adding or subtracting mixed numbers, work with the whole parts and fractional parts, regrouping where necessary.

A fraction can also describe equal sharing. If 3 pizzas are shared equally among 4 learners, each learner receives 3/4 of a pizza. This shows the connection between division and fractions: 3 ÷ 4 = 3/4.

A fraction of a whole number can be found by dividing the whole number by the denominator and then multiplying by the numerator. For example, 3/4 of 20 = (20 ÷ 4) × 3 = 5 × 3 = 15.

Always use equal-sized parts when drawing or explaining fractions.
$lesson$,
 'English draft aligned to DBE 2026 Grade 5 Mathematics ATP Term 2 Common Fractions (9 hours): compare/order fractions to at least twelfths; add/subtract same-denominator fractions and mixed numbers; find fractions of whole numbers resulting in whole numbers; connect division and fractions; recognise equivalent fractions using diagrams. Sepedi translation and Mathematics teacher review required before publication.',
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
FROM selected s
CROSS JOIN (VALUES
('Which fraction is equivalent to 1/2?','["1/3","2/4","2/3","3/4"]','2/4','Two quarters cover the same amount as one half.'),
('Which fraction is greater: 5/8 or 3/8?','["3/8","5/8","They are equal","Cannot be compared"]','5/8','When denominators are equal, compare the numerators.'),
('What is 2/7 + 3/7?','["5/14","5/7","6/7","1/7"]','5/7','Add the numerators and keep the same denominator.'),
('What is 6/9 - 2/9?','["4/18","8/9","4/9","3/9"]','4/9','Subtract the numerators and keep the same denominator.'),
('Three pizzas are shared equally among four learners. What fraction of a pizza does each learner get?','["4/3","3/4","1/4","3/8"]','3/4','Three divided by four is three quarters.'),
('What is 3/4 of 20?','["5","10","15","16"]','15','Divide 20 by 4 to get 5, then multiply by 3 to get 15.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Make fraction strips','Paper, ruler, pencil and colouring pencils',
'Fold or draw paper strips into equal parts. Make strips showing halves, thirds, quarters, sixths and eighths. Shade different fractions and compare the shaded amounts. Find two strips that show equivalent fractions, such as one half and two quarters. Explain how you know the amounts are equal.',
'Draft'
FROM public.topics t WHERE t.grade=5 AND t.title='Fractions and equivalent fractions' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
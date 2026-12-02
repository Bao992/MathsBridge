-- Expand Grade 4 common-fractions lesson and assessment draft.
-- Content remains Draft pending qualified Sepedi and teacher review.
BEGIN;
UPDATE public.lessons
SET
 english_terms='fraction; numerator; denominator; equal parts; unit fraction; equivalent fractions; common denominator; equal sharing',
 worked_example=$lesson$
A fraction describes equal parts of one whole or equal groups from a collection.
1. If a rectangle is divided into 4 equal parts and 1 is shaded, the shaded part is 1/4.
2. In 3/4, 4 is the denominator (equal parts in the whole); 3 is the numerator (parts selected).
3. With equal denominators, compare numerators: 3/4 > 2/4.
4. Add same-denominator fractions by adding numerators: 2/8 + 3/8 = 5/8.
5. Share 12 oranges equally among 3 learners: 12 ÷ 3 = 4 each. Each group is 1/3 of the oranges.
6. Two of four equal parts cover the same amount as one of two equal parts: 1/2 = 2/4. Use a drawing or fraction strips to check.
$lesson$,
 reviewer_note='English draft expanded against Grade 4 CAPS common fractions. Sepedi wording is unverified. Requires qualified Sepedi mathematics-language review and teacher review of ATP sequencing, examples and assessment before publication.',
 status='Draft'
WHERE topic_id=(SELECT id FROM public.topics WHERE grade=4 AND topic_order=1)
  AND status='Draft';
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT l.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM public.lessons l
JOIN public.topics t ON t.id=l.topic_id AND t.grade=4 AND t.topic_order=1
CROSS JOIN (VALUES
('Which is greater: 2/4 or 3/4?','["2/4","3/4","They are equal","Cannot tell"]','3/4','The denominators are equal, so compare the numerators.'),
('What is 2/8 + 3/8?','["5/16","5/8","6/8","1/8"]','5/8','Keep the denominator and add the numerators: 2 + 3 = 5.'),
('Twelve oranges are shared equally among 3 learners. How many does each receive?','["3","4","9","12"]','4','12 divided equally among 3 learners gives 4 each.'),
('A rectangle has 4 equal parts. Two are shaded. Which fraction is shaded?','["1/4","2/4","3/4","4/2"]','2/4','Two of the four equal parts are shaded.'),
('Which fraction is equivalent to 1/2 when the whole is divided into 4 equal parts?','["1/4","2/4","3/4","4/4"]','2/4','Two quarters cover the same amount as one half.')
) AS q(question_text,options,correct_option,explanation)
WHERE l.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=l.id AND p.question_text=q.question_text);
UPDATE public.home_activities
SET title='Make and compare fraction strips',
 materials='Paper, ruler, pencil and colouring pencils',
 steps='Draw three equal-length strips. Leave one whole. Fold the second into 2 equal parts and the third into 4 equal parts. Label the parts 1/2 and 1/4. Place the strips together to compare lengths. Show that two quarters cover the same length as one half. Draw and label your findings. Ask an adult to help with cutting.',
 status='Draft'
WHERE topic_id=(SELECT id FROM public.topics WHERE grade=4 AND topic_order=1)
AND status='Draft';
COMMIT;

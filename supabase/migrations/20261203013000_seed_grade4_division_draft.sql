-- Seed Grade 4 Whole Numbers: Division as reviewed-pending draft content.
-- Aligned to DBE 2026 Grade 4 Mathematics ATP Term 2.
-- Sepedi translation and teacher review are required before publication.
BEGIN;
WITH target AS (
  INSERT INTO public.topics(grade,title,description,topic_order,status)
  VALUES (4,'Whole Numbers: Division','Divide whole numbers using place-value strategies and the inverse relationship between multiplication and division.',3,'Draft')
  ON CONFLICT DO NOTHING
  RETURNING id
), topic AS (
  SELECT id FROM target
  UNION ALL
  SELECT id FROM public.topics WHERE grade=4 AND title='Whole Numbers: Division' AND status='Draft'
  LIMIT 1
), lesson AS (
  INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
  SELECT t.id,
    'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
    'division; dividend; divisor; quotient; equal groups; sharing; place value; estimate; inverse operation; remainder',
    $lesson$
Division means sharing a quantity into equal groups or finding how many equal groups can be made.

The number being divided is the dividend. The number we divide by is the divisor. The answer is the quotient.

Example 1: 84 ÷ 4
Break 84 into 80 + 4.
80 ÷ 4 = 20 and 4 ÷ 4 = 1.
So 84 ÷ 4 = 20 + 1 = 21.
Check: 21 × 4 = 84.

Example 2: 156 ÷ 3
Break 156 into 150 + 6.
150 ÷ 3 = 50 and 6 ÷ 3 = 2.
So 156 ÷ 3 = 52.
Check: 52 × 3 = 156.

Example 3: 95 ÷ 4
4 × 23 = 92, with 3 left over.
So 95 ÷ 4 = 23 remainder 3. A remainder must be smaller than the divisor.

Estimate before calculating: 156 is close to 150, and 150 ÷ 3 = 50, so an answer near 50 is reasonable.

Use multiplication to check division. If the division is exact, quotient × divisor = dividend. If there is a remainder, quotient × divisor + remainder = dividend.
$lesson$,
    'English draft aligned to DBE 2026 Grade 4 Mathematics ATP Term 2, Whole Numbers: Division (15 hours): divide at least a two-digit number by a one-digit number and at least a three-digit number by one-digit numbers; use estimation, place-value partitioning and multiplication/division as inverse operations. Remainder examples are introductory and require teacher confirmation against the school pacing plan. Sepedi translation and Mathematics teacher review required before publication.',
    'Draft'
  FROM topic t
  WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
  RETURNING id,topic_id
), selected AS (
  SELECT id,topic_id FROM lesson
  UNION ALL
  SELECT l.id,l.topic_id FROM public.lessons l JOIN topic t ON t.id=l.topic_id
  WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s
CROSS JOIN (VALUES
 ('What is 84 ÷ 4?','["19","20","21","24"]','21','80 ÷ 4 = 20 and 4 ÷ 4 = 1, so the answer is 21.'),
 ('What is 156 ÷ 3?','["42","50","52","56"]','52','150 ÷ 3 = 50 and 6 ÷ 3 = 2, so 156 ÷ 3 = 52.'),
 ('Which multiplication checks 72 ÷ 8 = 9?','["9 × 8 = 72","72 × 8 = 9","9 + 8 = 72","72 − 8 = 9"]','9 × 8 = 72','Multiplication is the inverse operation of division.'),
 ('Estimate 198 ÷ 2 by using 200 ÷ 2.','["About 50","About 90","About 100","About 200"]','About 100','198 is close to 200, and 200 ÷ 2 = 100.'),
 ('A teacher shares 96 pencils equally among 4 classes. How many pencils does each class receive?','["20","22","24","26"]','24','96 ÷ 4 = 24 pencils per class.'),
 ('What is 95 ÷ 4?','["23 remainder 3","22 remainder 7","24 remainder 1","20 remainder 5"]','23 remainder 3','4 × 23 = 92 and 95 − 92 = 3. The remainder is smaller than 4.'),
 ('Which is a useful way to calculate 126 ÷ 3?','["(120 ÷ 3) + (6 ÷ 3)","(120 ÷ 3) + 6","126 × 3","126 + 3"]','(120 ÷ 3) + (6 ÷ 3)','Partition 126 into 120 + 6, then divide each part by 3.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Share and check','Counters such as beans or buttons, paper and pencil',
'With an adult, use 24 counters. Share them equally into 2, 3, 4 and 6 groups. Record how many are in each group. Choose one sharing example and check it using multiplication. Then try 36 counters shared equally into 4 groups.','Draft'
FROM public.topics t WHERE t.grade=4 AND t.title='Whole Numbers: Division' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
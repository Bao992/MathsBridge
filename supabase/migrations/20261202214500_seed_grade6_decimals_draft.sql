-- Grade 6 decimal fractions draft lesson.
-- CAPS Grade 6 scope; teacher must confirm current ATP sequencing before publication.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics
 WHERE grade=6 AND title='Decimals' AND status='Draft'
 ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'decimal fraction; decimal point/comma; tenths; hundredths; place value; compare; order; equivalent fraction; estimate',
 $lesson$
A decimal fraction is another way to write a number that is less than one whole or that includes a part of a whole. In South African mathematics notation, a comma is used as the decimal separator. For example, 0,4 means four tenths.

The first digit after the comma shows tenths. The second digit shows hundredths. In 0,37, the 3 means three tenths and the 7 means seven hundredths. We can write this as 3/10 + 7/100.

To compare decimals, compare place values from left to right. For example, 0,6 is greater than 0,45. Write 0,6 as 0,60 to compare hundredths: 60 hundredths is greater than 45 hundredths. Zeros at the end of a decimal do not change its value, so 0,6 = 0,60.

To order decimals, line up the decimal commas and compare the digits in each place-value column. For example, from smallest to largest: 0,08; 0,3; 0,35; 0,8.

When adding or subtracting decimals, line up the decimal commas so tenths are added to tenths and hundredths to hundredths:
  2,35 + 1,20 = 3,55
  4,80 - 1,25 = 3,55
Estimate first to decide whether the answer is reasonable.

Multiplying a decimal by 10 makes each digit's place value ten times greater. For example, 0,4 × 10 = 4 and 0,37 × 10 = 3,7. Multiplying by 100 makes each digit's place value one hundred times greater: 0,37 × 100 = 37.

Tenths and hundredths can be written as common fractions:
  0,3 = 3/10
  0,25 = 25/100 = 1/4
Use place-value grids, decimal number lines and hundred-square diagrams to explain these relationships. Do not assume that every common fraction has a terminating decimal form.
$lesson$,
 'CAPS Grade 6 decimal fractions: count forwards/backwards and compare/order to at least two decimal places; place value to two decimal places; add/subtract decimals to at least two decimal places; multiply decimals by 10 and 100; solve contextual problems; recognise common-fraction/decimal equivalence. CAPS allocates 10 hours. Confirm the current applicable ATP sequence and exclusions before publication. Sepedi translation and Mathematics teacher review required.',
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
('What is the value of the digit 7 in 0,37?','["7 tenths","7 hundredths","7 ones","7 thousands"]','7 hundredths','The second digit after the comma represents hundredths.'),
('Which number is greater?','["0,45","0,6","They are equal","Cannot be compared"]','0,6','Write 0,6 as 0,60. Sixty hundredths is greater than forty-five hundredths.'),
('Which list is ordered from smallest to largest?','["0,8; 0,35; 0,3; 0,08","0,08; 0,3; 0,35; 0,8","0,3; 0,08; 0,8; 0,35","0,35; 0,3; 0,08; 0,8"]','0,08; 0,3; 0,35; 0,8','Compare tenths and hundredths after lining up decimal commas.'),
('What is 2,35 + 1,20?','["3,45","3,55","3,65","4,55"]','3,55','Line up the decimal commas and add hundredths to hundredths and tenths to tenths.'),
('What is 0,37 × 100?','["0,037","0,37","3,7","37"]','37','Multiplying by 100 moves each digit two place-value positions to the left.'),
('Which common fraction is equal to 0,25?','["1/2","1/4","3/4","1/5"]','1/4','0,25 is 25 hundredths, which is equivalent to one quarter.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Decimal price detective','A supermarket flyer or price list, paper and pencil',
'Choose five prices that use decimal commas. Write each price in words and identify the tenths and hundredths digits. Put the prices in order from least to greatest. Choose two prices and add them, lining up the commas. Estimate the total first and check whether your answer is reasonable.',
'Draft'
FROM public.topics t WHERE t.grade=6 AND t.title='Decimals' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
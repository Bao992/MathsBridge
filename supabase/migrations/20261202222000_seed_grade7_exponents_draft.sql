-- Grade 7 exponents: English draft lesson aligned to 2026 ATP Term 2.
BEGIN;
WITH target AS (SELECT id FROM public.topics WHERE grade=7 AND title='Exponents' ORDER BY topic_order LIMIT 1),
inserted_topic AS (INSERT INTO public.topics(grade,title,description,topic_order,status)
SELECT 7,'Exponents','Work with squares, cubes, roots and whole numbers written in exponential form.',5,'Draft'
WHERE NOT EXISTS(SELECT 1 FROM target) RETURNING id),
chosen_topic AS (SELECT id FROM target UNION ALL SELECT id FROM inserted_topic),
lesson AS (
INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
SELECT t.id,'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
'exponent; base; power; square; square root; cube; cube root; exponential form; factor; product; quotient',
$lesson$
An exponent tells you how many times a number is used as a factor. In 3², the base is 3 and the exponent is 2. This means 3 × 3 = 9. In 2³, the base is 2 and the exponent is 3. This means 2 × 2 × 2 = 8.

A square number is the result of multiplying a whole number by itself. For example, 7² = 7 × 7 = 49. The square root of 49 is 7 because 7 × 7 = 49. Recognise squares at least up to 12² and their square roots.

A cube number is the result of multiplying a whole number by itself three times. For example, 4³ = 4 × 4 × 4 = 64. The cube root of 64 is 4 because 4 × 4 × 4 = 64. Recognise cubes at least up to 6³ and their cube roots.

Whole numbers can be written in exponential form. For example, 16 = 2 × 2 × 2 × 2 = 2⁴. The exponent 4 tells us that there are four factors of 2. Compare exponential forms by working out their values: 2⁴ = 16 and 3² = 9, so 2⁴ is greater.

Some exponent laws help us calculate efficiently when the bases are the same. When multiplying powers with the same base, add the exponents: 2² × 2³ = 2⁵. When dividing powers with the same non-zero base, subtract the exponents: 3⁴ ÷ 3² = 3². A power raised to another power multiplies the exponents: (2²)³ = 2⁶. Check that the bases and brackets are correct before using a law.

Use the order of operations and the four operations when working with exponential forms, within the Grade 7 scope. For example, 2³ + 3² = 8 + 9 = 17. The square root of 81 plus the cube root of 27 is 9 + 3 = 12. Work out powers and roots carefully before adding, subtracting, multiplying or dividing.
$lesson$,
'2026 Grade 7 Mathematics ATP Term 2: Exponents (6 hours). Determine squares to at least 12² and square roots; cubes to at least 6³ and cube roots. Compare and represent whole numbers in exponential form, interpreting a^b as a multiplied by itself b factors. Recognise and use appropriate operation laws with exponents, square roots and cube roots. Calculate using all four operations with exponents limited up to 5 and square/cube roots. Sepedi translation and Mathematics teacher review required.',
'Draft' FROM chosen_topic t WHERE NOT EXISTS(SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id) RETURNING id,topic_id),
selected AS (SELECT id,topic_id FROM lesson UNION ALL SELECT l.id,l.topic_id FROM public.lessons l JOIN chosen_topic t ON t.id=l.topic_id WHERE NOT EXISTS(SELECT 1 FROM lesson))
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft' FROM selected s CROSS JOIN (VALUES
('What is the value of 8²?','["32","48","64","72"]','64','8² means 8 × 8 = 64.'),
('What is the square root of 121?','["10","11","12","13"]','11','11 × 11 = 121, so the square root is 11.'),
('What is the value of 5³?','["15","25","75","125"]','125','5³ means 5 × 5 × 5 = 125.'),
('Which exponential form represents 32 as repeated factors of 2?','["2³","2⁴","2⁵","2⁶"]','2⁵','32 = 2 × 2 × 2 × 2 × 2, which is 2⁵.'),
('Calculate 2² × 2³.','["2⁵ = 32","2⁶ = 64","2¹ = 2","4⁵ = 1024"]','2⁵ = 32','When multiplying powers with the same base, add exponents: 2 + 3 = 5.'),
('What is the cube root of 216?','["4","5","6","8"]','6','6 × 6 × 6 = 216, so the cube root is 6.'),
('Calculate 3² + √64.','["11","13","15","17"]','17','3² = 9 and √64 = 8; 9 + 8 = 17.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS(SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Square, cube and root number hunt','Paper, pencil and number cards from 1 to 12',
'Make a table of whole numbers from 1 to 12 and their squares. Circle the square numbers and write the matching square roots. Then make a second table for whole numbers from 1 to 6 and their cubes, and write the matching cube roots. Choose three values and show each as repeated multiplication and exponential notation. Finally, create two short calculations using a square or cube and a different operation, and show each step.','Draft'
FROM public.topics t WHERE t.grade=7 AND t.title='Exponents'
AND NOT EXISTS(SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
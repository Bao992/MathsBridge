-- Grade 7 integers: English draft lesson aligned to 2026 ATP Term 2.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics WHERE grade=7 AND title='Integers' AND status='Draft' ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'integer; positive integer; negative integer; zero; number line; opposite; compare; order; commutative property; associative property',
 $lesson$
Integers include positive whole numbers, negative whole numbers and zero. Positive integers are greater than zero. Negative integers are less than zero. Zero is neither positive nor negative.

A number line helps us compare integers. Numbers increase as we move to the right and decrease as we move to the left. Therefore, -2 is greater than -5 because -2 is farther to the right. The negative number with the greater distance from zero is the smaller number.

To order integers, place them from left to right on a number line. For example, -4, -1, 0, 2, 5 is in ascending order. The opposite of a number is the same distance from zero on the other side: the opposite of 4 is -4, and the opposite of -3 is 3.

When adding integers, think about movement on the number line. Adding a positive integer moves right. Adding a negative integer moves left. For example, -2 + 5 = 3. Subtracting an integer can be understood as adding its opposite: 4 - 6 = 4 + (-6) = -2.

Addition is commutative: changing the order of the addends does not change the sum. For example, -3 + 7 = 7 + (-3). Addition is also associative: changing the grouping of three or more addends does not change the sum. For example, (-2 + 5) + 4 = -2 + (5 + 4).

Use a number line or counters to explain your thinking, then check that your answer is reasonable.
$lesson$,
 '2026 Grade 7 ATP Term 2, 7 hours: count forwards/backwards in integers for any interval; recognise, order and compare integers; add and subtract integers; recognise/use commutative and associative properties of integer addition. Avoid multiplication/division of integers in this draft. Sepedi translation and Mathematics teacher review required.',
 'Draft'
 FROM target t WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
 RETURNING id,topic_id
), selected AS (
 SELECT id,topic_id FROM lesson
 UNION ALL
 SELECT l.id,l.topic_id FROM public.lessons l JOIN target t ON t.id=l.topic_id WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s
CROSS JOIN (VALUES
('Which integer is greater than -4?','["-7","-5","-3","-8"]','-3','On a number line, -3 is to the right of -4.'),
('Which list is in ascending order?','["2, 0, -1, -3","-3, -1, 0, 2","-1, -3, 2, 0","0, -1, -3, 2"]','-3, -1, 0, 2','Ascending order moves from the smallest to the greatest integer.'),
('What is the opposite of -6?','["-6","0","6","1"]','6','The opposite is the same distance from zero on the other side.'),
('Calculate: -3 + 8','["-11","-5","5","11"]','5','Starting at -3 and moving 8 places right gives 5.'),
('Calculate: 4 - 7','["11","3","-3","-11"]','-3','Subtracting 7 is adding -7: 4 + (-7) = -3.'),
('Which property is shown by -2 + 9 = 9 + (-2)?','["Associative","Commutative","Distributive","Identity of multiplication"]','Commutative','The commutative property changes the order of addends without changing the sum.'),
('Which expression has the same value as (-4 + 3) + 6?','["-4 + (3 + 6)","(-4 + 3) - 6","-4 - (3 + 6)","4 + (3 + 6)"]','-4 + (3 + 6)','The associative property changes grouping but keeps the order of addends.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Integer temperature and number-line challenge','Paper, pencil and a thermometer reading from a weather report (optional)',
'Draw a number line from -10 to 10. Mark zero, five positive integers and five negative integers. Choose three pairs and explain which integer is greater. Imagine the temperature is -2 °C in the morning and rises by 7 °C: show the change on your number line and calculate the new temperature. Then write two addition sentences that show the commutative property and one that shows the associative property.',
'Draft'
FROM public.topics t WHERE t.grade=7 AND t.title='Integers' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
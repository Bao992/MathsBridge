-- Seed Grade 5 Measurement draft content.
-- Aligned to DBE 2026 Grade 5 Mathematics ATP Term 3 (Length; Perimeter, Area and Volume).
-- Sepedi translation and teacher review are required before publication.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics WHERE grade=5 AND title='Measurement' AND status='Draft' ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'length; millimetre; centimetre; metre; kilometre; perimeter; area; square unit; volume; cubic unit',
 $lesson$
Measurement describes and compares the size of objects and spaces. Choose a suitable tool: a ruler for a book, a metre stick for a desk, a tape measure for a room, and a trundle wheel for a longer distance.

Estimate before measuring. Record the result with its unit. Length is measured in millimetres (mm), centimetres (cm), metres (m) or kilometres (km). Remember: 10 mm = 1 cm, 100 cm = 1 m and 1 000 m = 1 km.

To compare lengths, convert them to the same unit. For example, 2 m = 200 cm, so 200 cm is longer than 175 cm.

Perimeter is the distance around a 2-D shape. Measure each side and add the lengths. A rectangle with sides 6 cm and 3 cm has perimeter 6 + 3 + 6 + 3 = 18 cm.

Area describes the surface covered by a shape. Use a square grid and count the unit squares inside it. A rectangle covering 4 rows of 3 squares has an area of 12 square units. Count partial squares carefully when working with irregular shapes.

Volume describes the space occupied by a 3-D object. Explore volume by packing a box with equal-sized cubes without gaps or overlaps. If a box holds 2 layers of 3 rows of 4 cubes, it holds 24 cubic units.

Keep the units distinct: perimeter uses length units (cm), area uses square units (cm²), and volume uses cubic units (cm³). Build understanding through measuring, grid squares and packing cubes rather than relying only on formulas.
$lesson$,
 'DBE 2026 Grade 5 Mathematics ATP Term 3: Length (Week 6, 6 hours) and Perimeter, Area and Volume (Weeks 7–8, 9 hours). English draft only; Sepedi translation and Mathematics teacher review required before publication.',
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
FROM selected s CROSS JOIN (VALUES
('Which tool is most suitable for measuring the length of a classroom?','["A small ruler","A tape measure","A teaspoon","A thermometer"]','A tape measure','A tape measure can measure a longer distance such as a classroom.'),
('How many centimetres are equal to 2 metres?','["20 cm","200 cm","2 000 cm","12 cm"]','200 cm','One metre is 100 centimetres, so 2 metres is 200 centimetres.'),
('Which is the longest length?','["150 cm","1 m","1 200 mm","90 cm"]','150 cm','150 cm is 1.5 m; the other lengths are 1 m, 1.2 m and 0.9 m.'),
('A rectangle has sides of 6 cm and 3 cm. What is its perimeter?','["9 cm","12 cm","18 cm","20 cm"]','18 cm','Add all four sides: 6 + 3 + 6 + 3 = 18 cm.'),
('A shape covers 4 rows of 3 equal grid squares. What is its area?','["7 square units","12 square units","14 square units","24 square units"]','12 square units','Four rows of three squares make 12 square units.'),
('A box has 2 layers of cubes. Each layer has 3 rows of 4 cubes. How many cubes fit in the box?','["9 cubes","12 cubes","18 cubes","24 cubes"]','24 cubes','Each layer has 3 × 4 = 12 cubes. Two layers contain 24 cubes.'),
('Which unit is most suitable for recording the area of a small rectangle on grid paper?','["cm","cm²","cm³","km"]','cm²','Area is measured in square units, such as square centimetres (cm²).')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Measure and map your space','Ruler or tape measure, paper, pencil and equal-sized cubes',
'Choose three safe objects or spaces at home. Estimate each length, then measure and record it with the correct unit. Draw one rectangular surface on squared paper and count its square units. If you have equal-sized blocks, pack a small open box in layers and count the cubes to explore volume. Explain the difference between length, perimeter, area and volume.',
'Draft'
FROM public.topics t WHERE t.grade=5 AND t.title='Measurement' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
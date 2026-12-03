-- Seed Grade 4 Properties of 2-D Shapes as reviewed-pending draft content.
-- Aligned to DBE 2026 Grade 4 Mathematics ATP and CAPS scope.
-- Sepedi translation and teacher review are required before publication.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics WHERE grade=4 AND title ILIKE '2D shapes' AND status='Draft' ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 'two-dimensional shape; 2-D shape; polygon; side; straight side; curved side; triangle; quadrilateral; pentagon; hexagon; heptagon; circle; regular; irregular',
 $lesson$
A 2-D shape is flat. We can draw it on paper. We describe and sort Grade 4 shapes by checking whether their boundaries have straight or curved sides and by counting the straight sides.

1. A triangle is a polygon with 3 straight sides.
2. A quadrilateral is a polygon with 4 straight sides. A square, rectangle and other four-sided shapes are quadrilaterals.
3. A pentagon has 5 straight sides.
4. A hexagon has 6 straight sides.
5. A heptagon has 7 straight sides.
6. A circle is round and has one curved boundary; it has no straight sides.
7. A regular polygon has equal sides and equal angles. An irregular polygon does not have all sides and angles equal. At this grade, focus on recognising and naming shapes and counting sides; do not introduce angle measurement or side-length classification as required Grade 4 outcomes.

Try this: look at a book cover, a triangular road sign, a floor tile and a coin. Name any shapes you recognise. Check the number and type of sides.
$lesson$,
 'English draft aligned to DBE 2026 Grade 4 ATP (2-D Shapes, 12 hours) and CAPS. Sepedi translation is pending qualified review. Teacher review required before publication. Grade 4 focus: name triangles, squares, rectangles, other quadrilaterals, pentagons, hexagons, heptagons and circles; compare by straight/curved sides and number of sides. Do not assess angle measurement or side-length comparisons.',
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
('How many straight sides does a triangle have?','["2","3","4","5"]','3','A triangle has three straight sides.'),
('Which shape has 5 straight sides?','["Triangle","Quadrilateral","Pentagon","Hexagon"]','Pentagon','A pentagon has five straight sides.'),
('Which of these has a curved boundary and no straight sides?','["Circle","Rectangle","Triangle","Pentagon"]','Circle','A circle is round and has no straight sides.'),
('A shape has 4 straight sides. What is its general name?','["Triangle","Quadrilateral","Pentagon","Heptagon"]','Quadrilateral','A quadrilateral is a polygon with four straight sides.'),
('Which statement about a hexagon is correct?','["It has 5 straight sides","It has 6 straight sides","It has 7 straight sides","It has no sides"]','It has 6 straight sides','A hexagon has six straight sides.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Shape detective at home','Paper, pencil and safe household objects',
'Find five flat shapes around your home, such as a book cover, window, tile, plate or sign. Draw each shape. Write its name if you know it and count its straight sides. Mark whether its boundary is straight or curved. Ask an adult to help you check your answers. Do not handle sharp or breakable objects.','Draft'
FROM public.topics t WHERE t.grade=4 AND t.title ILIKE '2D shapes' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
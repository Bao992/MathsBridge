-- Grade 6 properties of 2-D shapes: English draft lesson.
-- Based on DBE CAPS Intermediate Phase Mathematics; retain informal angle comparison only.
BEGIN;
WITH target AS (
 SELECT id FROM public.topics WHERE grade=6 AND title='Geometry' AND status='Draft' ORDER BY topic_order LIMIT 1
), lesson AS (
 INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
 SELECT t.id,
 'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
 '2-D shape; polygon; quadrilateral; parallelogram; rectangle; square; side; angle; acute; right; obtuse; straight; reflex; revolution; regular; irregular',
 $lesson$
A 2-D shape is flat. We describe and compare shapes by looking at their sides, side lengths and angles. A closed shape made only of straight sides is a polygon.

A triangle has three sides. A quadrilateral has four straight sides. Examples include squares, rectangles and parallelograms. A pentagon has five sides, a hexagon six, a heptagon seven and an octagon eight.

A square has four equal sides and four right angles. A rectangle also has four right angles, and its opposite sides are equal. A parallelogram has two pairs of opposite sides that are parallel; it does not have to have four right angles. Check the corners when deciding whether a shape is a rectangle or a parallelogram.

Angles can be compared with a right angle and a straight angle. An acute angle is smaller than a right angle. A right angle is a square corner. An obtuse angle is bigger than a right angle but smaller than a straight angle. A straight angle makes a straight line. A reflex angle is bigger than a straight angle but smaller than a full turn. A revolution is one full turn.

In the Intermediate Phase, identify and name these angles by comparing them with right and straight angles. Do not use a protractor or measure angles in degrees for this activity.

You can draw and investigate 2-D shapes on grid paper. A pair of compasses can be used to draw circles and patterns with circles. Notice which features stay the same and which change when a shape is drawn in a different position.
$lesson$,
 'CAPS Grade 6 2-D shapes: classify polygons; compare sides and angles; distinguish rectangles/parallelograms; name six angle types; draw on grids and use compasses for circles. Compare angles informally; no protractors/degrees. Verify 2027 ATP pacing. Sepedi and teacher review required.',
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
('How many straight sides does a hexagon have?','["5","6","7","8"]','6','A hexagon has six straight sides.'),
('Which statement describes a quadrilateral?','["A closed shape with three sides","A closed shape with four straight sides","A shape with six sides","A shape with one curved side"]','A closed shape with four straight sides','A quadrilateral is a closed shape with four straight sides.'),
('Which feature must a rectangle have?','["Four right angles","Four sides of different lengths","No parallel sides","One curved side"]','Four right angles','A rectangle has four right angles; opposite sides are equal.'),
('What is a key difference between a square and a general rectangle?','["A square has four equal sides","A rectangle has no right angles","A square has three sides","A rectangle has curved sides"]','A square has four equal sides','Both have four right angles, but a square has four equal sides.'),
('An angle smaller than a right angle is called what?','["Obtuse","Straight","Acute","Reflex"]','Acute','An acute angle is smaller than a right angle.'),
('Which angle is bigger than a straight angle but smaller than a full turn?','["Right","Acute","Obtuse","Reflex"]','Reflex','A reflex angle is greater than a straight angle and less than one revolution.'),
('How should Grade 6 learners compare and name angles in this CAPS activity?','["Use a protractor and degrees","Compare them with right and straight angles","Measure them with a ruler","Estimate using side lengths only"]','Compare them with right and straight angles','CAPS guidance uses informal comparison, not protractors or degrees.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Shape detective at home','Paper, pencil, ruler, grid paper if available, and a safe circular object',
'Find examples of a square, rectangle, triangle and other quadrilaterals around your home. Sketch each and record its number of sides. Compare a rectangle and a parallelogram: look at opposite sides and right-angle corners. Draw acute, right and obtuse angles by comparing them with the corner of a sheet of paper. Do not measure in degrees. If you have grid paper, draw a polygon and a circle.',
'Draft'
FROM public.topics t WHERE t.grade=6 AND t.title='Geometry' AND t.status='Draft'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
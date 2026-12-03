-- Grade 7 functions and relationships: English draft lesson aligned to 2026 ATP Term 2.
BEGIN;
WITH target AS (
  SELECT id FROM public.topics WHERE grade=7 AND title='Functions and Relationships' ORDER BY topic_order LIMIT 1
), inserted_topic AS (
  INSERT INTO public.topics(grade,title,description,topic_order,status)
  SELECT 7,'Functions and Relationships','Explore input-output relationships and represent equivalent rules in different forms.',4,'Draft'
  WHERE NOT EXISTS (SELECT 1 FROM target) RETURNING id
), chosen_topic AS (
  SELECT id FROM target UNION ALL SELECT id FROM inserted_topic
), lesson AS (
  INSERT INTO public.lessons(topic_id,sepedi_explanation,english_terms,worked_example,reviewer_note,status)
  SELECT t.id,
    'Sepedi translation pending qualified mathematics-language review. Do not present this notice as a Sepedi lesson.',
    'function; relationship; input; output; rule; flow diagram; table; formula; number sentence; equivalent representation',
    $lesson$
A relationship connects an input value to an output value using a rule. The input is the value you start with. The output is the value you get after applying the rule.

For example, the rule “multiply by 3, then add 2” changes an input of 4 into an output of 14: 4 × 3 + 2 = 14. The same rule can be shown in different ways.

A flow diagram shows the steps. Write the input, then an arrow to “× 3”, then an arrow to “+ 2”, and finally the output. Follow the arrows in order. For an input of 4, multiply first to get 12, then add 2 to get 14.

A table lists matching input and output values. For the rule “multiply by 3, then add 2”, inputs 1, 2, 3 and 4 give outputs 5, 8, 11 and 14. Each row shows one input and its output. Use the table to find missing values and check whether a rule works.

A formula is a short way to write a rule. If the input is represented by n and the output by y, the rule can be written y = 3n + 2. When n = 4, y = 3(4) + 2 = 14.

The same relationship can also be described in words: “Take a number, multiply it by 3 and add 2.” It can be shown as a flow diagram, a table, a formula or a number sentence. These are equivalent forms when they describe the same rule and give the same outputs for matching inputs.

To investigate a relationship, identify the input and output, work out the rule, and test it with more than one value. Explain why the different representations agree.
$lesson$,
    '2026 Grade 7 Mathematics ATP Term 2: Functions and Relationships, 9 hours shared across input/output values and equivalent forms. Determine input values, output values or rules using flow diagrams, tables and formulae. Interpret and justify equivalent verbal, diagram, table, formula and number-sentence descriptions. Sepedi translation and Mathematics teacher review required.',
    'Draft'
  FROM chosen_topic t
  WHERE NOT EXISTS (SELECT 1 FROM public.lessons l WHERE l.topic_id=t.id)
  RETURNING id,topic_id
), selected AS (
  SELECT id,topic_id FROM lesson
  UNION ALL SELECT l.id,l.topic_id FROM public.lessons l JOIN chosen_topic t ON t.id=l.topic_id WHERE NOT EXISTS (SELECT 1 FROM lesson)
)
INSERT INTO public.practice_questions(lesson_id,question_text,options,correct_option,explanation,status)
SELECT s.id,q.question_text,q.options::jsonb,q.correct_option,q.explanation,'Draft'
FROM selected s
CROSS JOIN (VALUES
('A rule says “add 5”. What is the output when the input is 7?','["2","12","35","75"]','12','Add 5 to the input: 7 + 5 = 12.'),
('A flow diagram says “multiply by 2, then add 3”. What output comes from input 4?','["11","14","8","5"]','11','First 4 × 2 = 8, then 8 + 3 = 11.'),
('For the rule “multiply by 3, then add 2”, what is the output when the input is 5?','["15","17","21","10"]','17','Calculate 5 × 3 + 2 = 17.'),
('Which formula represents “multiply the input n by 4, then subtract 1”?','["4 + n - 1","4n - 1","n - 4 + 1","4(n - 1)"]','4n - 1','Multiplying n by 4 gives 4n; subtracting 1 gives 4n - 1.'),
('A table has inputs 1, 2, 3 and outputs 4, 7, 10. Which rule fits the table?','["Add 3 to the input","Multiply the input by 3, then add 1","Multiply the input by 4","Add 4 each time"]','Multiply the input by 3, then add 1','For each row, output = 3 × input + 1.'),
('Which representations can describe the same relationship?','["Only a formula","Only a flow diagram","Words, flow diagrams, tables, formulae and number sentences","Only a table"]','Words, flow diagrams, tables, formulae and number sentences','Equivalent forms describe the same rule in different ways.'),
('If y = 2n + 4, what is n when y = 10?','["2","3","4","7"]','3','Solve 10 = 2n + 4; subtract 4 to get 6 = 2n, so n = 3.')
) q(question_text,options,correct_option,explanation)
WHERE NOT EXISTS (SELECT 1 FROM public.practice_questions p WHERE p.lesson_id=s.id AND p.question_text=q.question_text);
INSERT INTO public.home_activities(topic_id,title,materials,steps,status)
SELECT t.id,'Input-output rule investigator','Paper, pencil and a calculator if available',
'Choose a rule such as “multiply by 2 and add 5”. Make a table with at least five input values and their outputs. Draw a flow diagram showing the steps. Write a formula using a letter for the input and another for the output. Describe the rule in words. Ask someone at home to choose an input and predict the output, then check it using your table and formula. Explain why all your representations give the same answer.',
'Draft'
FROM public.topics t
WHERE t.grade=7 AND t.title='Functions and Relationships'
AND NOT EXISTS (SELECT 1 FROM public.home_activities h WHERE h.topic_id=t.id);
COMMIT;
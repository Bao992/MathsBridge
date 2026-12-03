-- Final Grade 7 CAPS scope alignment; all records remain Draft.

UPDATE public.topics
SET
  description='Compare quantities using ratios and rates, simplify equivalent ratios, and share a total in a given ratio.',
  description_sepedi='Go bapetša dipalo ka rešio le kelopapišo, go nolofatša di-rešio le go aba palomoka ka rešio. [Sengwalwa sa AI; ga sešo sa lekwa]'
WHERE grade=7 AND title='Ratio and rate';

UPDATE public.lessons l
SET
  worked_example=replace(worked_example,
    'A ratio can also guide an increase or decrease while keeping the relationship the same. If 25 learners are in a boys:girls ratio of 2:3, there are 5 parts and each part is 25 ÷ 5 = 5 learners: 10 boys and 15 girls. If the group grows to 40 learners with the same ratio, each part is 40 ÷ 5 = 8: 16 boys and 24 girls. If the group decreases to 15 learners, each part is 15 ÷ 5 = 3: 6 boys and 9 girls.',
    ''),
  sepedi_explanation=replace(sepedi_explanation,
    'Rešio gape e thuša ge palomoka e oketšega goba e fokotšega mola kamano ya dikarolo e sa fetoge.',''),
  worked_example_sepedi=replace(worked_example_sepedi,
    'Ge palomoka e oketšega goba e fokotšega mola rešio e sa fetoge, palo ya karolo e nngwe le e nngwe e a fetoga. Mohlala, barutwana ba 25 ka rešio ya bašemane go basetsana ya 2:3 ba na le dikarolo tše 5; karolo e tee ke 25 ÷ 5 = 5, ka fao go na le bašemane ba 10 le basetsana ba 15. Ge palomoka e gola go ba 40, karolo e tee ke 8; go na le bašemane ba 16 le basetsana ba 24. Ge palomoka e fokotšega go ba 15, karolo e tee ke 3; go na le bašemane ba 6 le basetsana ba 9. ','')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Ratio and rate';

UPDATE public.home_activities h
SET steps=replace(steps,
  'Finally, use 24 objects to demonstrate sharing in the ratio 1:3. Then increase the total while keeping the same ratio, and explain how each share changes.',
  'Finally, use 24 objects to demonstrate sharing in the ratio 1:3 and check that all objects have been shared.')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Ratio and rate';

DELETE FROM public.practice_questions
WHERE question_text LIKE 'A class has 25 learners in the ratio boys:girls = 2:3%';

UPDATE public.lessons l
SET
  worked_example=replace(worked_example,
    'Addition is also associative: changing the grouping of three or more addends does not change the sum. For example, (-2 + 5) + 4 = -2 + (5 + 4).',
    'Addition is also associative: changing the grouping of three or more addends does not change the sum. For example, (-2 + 5) + 4 = -2 + (5 + 4). Multiplication is commutative for integers too: (-2) × 3 = 3 × (-2) = -6. Multiplication is associative: [(-2) × 3] × 4 = (-2) × (3 × 4) = -24. Changing the order or grouping does not change the product.'),
  worked_example_sepedi=replace(worked_example_sepedi,
    'Associative property e bolela gore go fetoša dihlopha ga go fetole palomoka: (-2 + 5) + 4 = -2 + (5 + 4).',
    'Associative property e bolela gore go fetoša dihlopha ga go fetole palomoka: (-2 + 5) + 4 = -2 + (5 + 4). Go atiša le gona go na le commutative property: (-2) × 3 = 3 × (-2) = -6. Go atiša go na le associative property: [(-2) × 3] × 4 = (-2) × (3 × 4) = -24. Go fetoša tatelano goba dihlopha ga go fetole karabo ya go atiša.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.lessons l
SET
  worked_example=replace(worked_example,
    'When n = 4, y = 3(4) + 2 = 14.',
    'When n = 4, y = 3(4) + 2 = 14. The same rule can use integer inputs. For y = 3n + 2, n = -2 gives y = -4; n = -1 gives y = -1; n = 0 gives y = 2; and n = 1 gives y = 5. The inputs and outputs include negative numbers, zero and positive numbers.'),
  worked_example_sepedi=replace(worked_example_sepedi,
    'Ge n = 4, y = 3(4) + 2 = 14.',
    'Ge n = 4, y = 3(4) + 2 = 14. Molao wo o ka šoma le di-input tša dinomoro tše di lego ka tlase ga lefela. Ge n = -2, y = -4; ge n = -1, y = -1; ge n = 0, y = 2; ge n = 1, y = 5. Ka fao input le output di ka ba tšeo di lego ka tlase ga lefela, lefela goba tšeo di fetago lefela.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Functions and Relationships';

INSERT INTO public.practice_questions (
  id, lesson_id, question_text, options, correct_option, explanation, status,
  question_text_sepedi, options_sepedi, explanation_sepedi
)
SELECT gen_random_uuid(),l.id,
  'For the rule y = 3n + 2, what is the output when n = -2?',
  '["-4","-2","4","8"]'::jsonb,'-4',
  'Substitute n = -2: y = 3(-2) + 2 = -6 + 2 = -4.',
  'Draft',
  'Ge molao e le y = 3n + 2, boleng bja output ke bofe ge n = -2? [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]',
  '["-4","-2","4","8"]'::jsonb,
  'Tsenya n = -2: y = 3(-2) + 2 = -6 + 2 = -4; ka fao output ke -4. [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.lessons l JOIN public.topics t ON t.id=l.topic_id
WHERE t.grade=7 AND t.title='Functions and Relationships'
AND NOT EXISTS (SELECT 1 FROM public.practice_questions q WHERE q.lesson_id=l.id AND q.question_text='For the rule y = 3n + 2, what is the output when n = -2?');

UPDATE public.lessons
SET
  worked_example=replace(worked_example,chr(92)||'n',chr(10)),
  worked_example_sepedi=replace(worked_example_sepedi,chr(92)||'n',chr(10))
WHERE position(chr(92)||'n' in worked_example)>0
   OR position(chr(92)||'n' in worked_example_sepedi)>0;

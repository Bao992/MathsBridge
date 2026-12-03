-- CAPS scope corrections and Grade 7 coverage completion.
-- All changes are limited to MathsBridge-Dev draft content; no publication or approvals.

UPDATE public.lessons l
SET
  english_terms=replace(replace(english_terms,'polygon; ',''),'; heptagon',''),
  worked_example=replace(replace(worked_example,'A triangle is a polygon with 3 straight sides.','A triangle has 3 straight sides.'),'A quadrilateral is a polygon with 4 straight sides.','A quadrilateral has 4 straight sides.'),
  sepedi_explanation=replace(sepedi_explanation,'Sebopego sa pholikone se tswaletšwe gomme se bopilwe ka mahlakore a otlologilego.','Sebopego se se tswaletšwego seo se nago le mahlakore a otlologilego se ka hlalošwa ka go bala mahlakore a sona.'),
  worked_example_sepedi=replace(worked_example_sepedi,'Pholikone ke sebopego se se tswaletšwego seo se nago le mahlakore a otlologilego.','Sebopego se se tswaletšwego seo se nago le mahlakore a otlologilego se hlalošwa ka go bala mahlakore a sona.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='2D shapes';

UPDATE public.topics t
SET description='Work with squares, cubes, roots and whole numbers written in exponential form.'
WHERE t.grade=7 AND t.title='Exponents';

UPDATE public.lessons l
SET
  english_terms='exponent; base; power; square; square root; cube; cube root; exponential form; factor; compare; repeated multiplication',
  worked_example=replace(worked_example,
    'Some exponent laws help us calculate efficiently when the bases are the same. When multiplying powers with the same base, add the exponents: 2² × 2³ = 2⁵. When dividing powers with the same non-zero base, subtract the exponents: 3⁴ ÷ 3² = 3². A power raised to another power multiplies the exponents: (2²)³ = 2⁶. Check that the bases and brackets are correct before using a law.',
    'For Grade 7, focus on writing repeated multiplication in exponential form, evaluating powers and roots, and comparing their values. Same-base exponent laws are extension material for a later grade and are not assessed in this Grade 7 core lesson.'),
  sepedi_explanation=replace(sepedi_explanation,
    'Ge o šomiša melao ya exponents, hlokomela gore base e swane le gore o šomiša molao wa go swanela.',
    'Mo Mphatong wa 7, šoma ka go ngwala go atiša palo ka boyona ka sebopego sa exponent, gomme o hwetše boleng bja powers le roots.'),
  worked_example_sepedi=replace(worked_example_sepedi,
    'Ge o atiša powers tša base ye e swanago, kopanya di-exponent: 2² × 2³ = 2⁵. Ge o arola powers tša base ye e swanago yeo e sego lefela, ntšha di-exponent: 3⁴ ÷ 3² = 3². Power ya power: (2²)³ = 2⁶.',
    'Mo Mphatong wa 7, šoma ka go ngwala go atiša palo ka boyona ka sebopego sa exponent le go hwetša boleng bja powers le roots. Melao ya go atiša le go arola powers tša base e tee ke ya dithuto tša ka morago.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Exponents';

UPDATE public.practice_questions q
SET
  question_text='Which has the greater value: 3² or 2³?',
  options='["3² = 9","2³ = 8","They are equal","Both are zero"]'::jsonb,
  correct_option='3² = 9',
  explanation='3² = 9 and 2³ = 8, so 3² has the greater value.',
  question_text_sepedi='Ke efe ye e nago le boleng bjo bogolo: 3² goba 2³? [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]',
  options_sepedi='["3² = 9","2³ = 8","Di a lekana","Bobedi ke lefela"]'::jsonb,
  explanation_sepedi='3² = 9 gomme 2³ = 8; ka fao 3² e na le boleng bjo bogolo. [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Exponents'
  AND q.question_text='Calculate 2² × 2³.';

UPDATE public.lessons l
SET
  worked_example=replace(worked_example,'Tables help organise patterns.','Grade 7 patterns can also include integers. For example, 5, 2, -1, -4, -7 decreases by 3 each time, so the next term is -10.\n\nTables help organise patterns.'),
  worked_example_sepedi=replace(worked_example_sepedi,'Tafola e ka ba le nomoro ya kgato','Dipaterone tša Mphato wa 7 di ka akaretša le dinomoro tšeo di lego ka tlase ga lefela. Mohlala, 5, 2, -1, -4, -7 e fokotšega ka 3 nako ye nngwe le ye nngwe; nomoro ye e latelago ke -10. Tafola e ka ba le nomoro ya kgato')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Numeric and Geometric Patterns';

UPDATE public.lessons l
SET worked_example_sepedi=replace(worked_example_sepedi,'Lekola molao go mareo a mangwe.','Lekola molao ka dikgato tše dingwe.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Numeric and Geometric Patterns';

UPDATE public.topics
SET title='Ratio and rate',
    title_sepedi='Rešio le kelopapišo [Sengwalwa sa AI; ga sešo sa lekwa]',
    description='Compare quantities using ratios and rates, simplify equivalent ratios, share in a given ratio, and scale quantities while keeping the ratio constant.',
    description_sepedi='Go bapetša dipalo ka rešio le kelopapišo, go nolofatša di-rešio, go aba ka rešio le go oketša goba go fokotša palomoka mola rešio e sa fetoge. [Sengwalwa sa AI; ga sešo sa lekwa]'
WHERE grade=7 AND title='Ratio and proportion';

UPDATE public.lessons l
SET
  worked_example=replace(worked_example,'When solving a ratio problem:',
    'A ratio can also guide an increase or decrease while keeping the relationship the same. If 25 learners are in a boys:girls ratio of 2:3, there are 5 parts and each part is 25 ÷ 5 = 5 learners: 10 boys and 15 girls. If the group grows to 40 learners with the same ratio, each part is 40 ÷ 5 = 8: 16 boys and 24 girls. If the group decreases to 15 learners, each part is 15 ÷ 5 = 3: 6 boys and 9 girls.\n\nWhen solving a ratio problem:'),
  worked_example_sepedi=replace(worked_example_sepedi,
    'Ge o rarolla, boloka tatelano, nolofatša rešio ge go nyakega, šomiša palo ya dikarolo go aba, gomme o ngwale diyuniti tša kelopapišo.',
    'Ge palomoka e oketšega goba e fokotšega mola rešio e sa fetoge, palo ya karolo e nngwe le e nngwe e a fetoga. Mohlala, barutwana ba 25 ka rešio ya bašemane go basetsana ya 2:3 ba na le dikarolo tše 5; karolo e tee ke 25 ÷ 5 = 5, ka fao go na le bašemane ba 10 le basetsana ba 15. Ge palomoka e gola go ba 40, karolo e tee ke 8; go na le bašemane ba 16 le basetsana ba 24. Ge palomoka e fokotšega go ba 15, karolo e tee ke 3; go na le bašemane ba 6 le basetsana ba 9. Ge o rarolla, boloka tatelano, nolofatša rešio ge go nyakega, šomiša palo ya dikarolo go aba, gomme o ngwale diyuniti tša kelopapišo.'),
  sepedi_explanation=replace(sepedi_explanation,
    'Go aba palo ka rešio, kopanya dikarolo tša rešio pele, arola palomoka ka palo yeo, gomme o atiše karabo ka karolo ye nngwe le ye nngwe ya rešio.',
    'Go aba palo ka rešio, kopanya dikarolo tša rešio pele, arola palomoka ka palo ya dikarolo, gomme o atiše karabo ka karolo ye nngwe le ye nngwe ya rešio. Rešio gape e thuša ge palomoka e oketšega goba e fokotšega mola kamano ya dikarolo e sa fetoge.')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Ratio and rate';

UPDATE public.home_activities h
SET steps=replace(steps,
  'Finally, use 24 objects to demonstrate sharing in the ratio 1:3 and check that all objects have been shared.',
  'Finally, use 24 objects to demonstrate sharing in the ratio 1:3. Then increase the total while keeping the same ratio, and explain how each share changes.')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Ratio and rate';

INSERT INTO public.practice_questions (
  id, lesson_id, question_text, options, correct_option, explanation, status,
  question_text_sepedi, options_sepedi, explanation_sepedi
)
SELECT gen_random_uuid(),l.id,
  'A class has 25 learners in the ratio boys:girls = 2:3. If the class increases to 40 learners and the ratio stays the same, how many girls are there?',
  '["16","20","24","25"]'::jsonb,'24',
  'There are 2 + 3 = 5 parts. 40 ÷ 5 = 8 learners per part. Girls are 3 parts, so 3 × 8 = 24.',
  'Draft',
  'Phapoši e na le barutwana ba 25 ka rešio ya bašemane go basetsana ya 2:3. Ge palo ya barutwana e oketšega go 40 gomme rešio e sa fetoge, go na le basetsana ba bakae? [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]',
  '["16","20","24","25"]'::jsonb,
  'Dikarolo ke 2 + 3 = 5. 40 ÷ 5 = 8 barutwana karolong e tee. Basetsana ba hwetša dikarolo tše 3, ka fao 3 × 8 = 24. [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.lessons l JOIN public.topics t ON t.id=l.topic_id
WHERE t.grade=7 AND t.title='Ratio and rate'
AND NOT EXISTS (SELECT 1 FROM public.practice_questions q WHERE q.lesson_id=l.id AND q.question_text LIKE 'A class has 25 learners in the ratio boys:girls = 2:3%');

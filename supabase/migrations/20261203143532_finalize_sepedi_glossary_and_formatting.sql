-- Final Sepedi terminology and formatting cleanup based on the DBE Grade 4/5 glossary.
-- This remains AI-assisted Draft content; no approvals or publication are created.
UPDATE public.lessons l
SET
  sepedi_explanation='Kamano e kopanya boleng bja tsenyo le boleng bja setšweletšwa ka go šomiša molao. Tsenyo ke palo yeo re thomago ka yona; setšweletšwa ke palo yeo re e hwetšago ka morago ga go diriša molao. Mohlala, molao wa “atiša ka 3 gomme o oketše ka 2” o fetoša tsenyo ya 4 go ba setšweletšwa sa 14: 4 × 3 + 2 = 14. Folootšekeramo e bontšha dikgato tša molao ka tatelano. Tafola e bontšha ditsenyo le ditšweletšwa tše di sepelelanago. Fomula ke tsela ye kopana ya go ngwala molao; mohlala y = 3n + 2. Lekola molao ka ditsenyo tše mmalwa gomme o netefatše gore folootšekeramo, tafola, fomula le mantšu di hlaloša kamano e tee. Phetolelo ye ke sengwalwa sa mathomo seo se thušitšwego ke AI; ga sešo sa lekwa ke setsebi sa Sepedi.',
  worked_example_sepedi='Kamano e kopanya tsenyo (input) le setšweletšwa (output) ka molao. Tsenyo ke boleng bjo o thomago ka bjona; setšweletšwa ke boleng bjo o bo hwetšago ka morago ga molao. Molao wa “atiša ka 3, gomme o oketše ka 2” o fetoša tsenyo 4 go ba setšweletšwa 14: 4 × 3 + 2 = 14. Folootšekeramo e bontšha dikgato ka tatelano: ×3 gomme +2. Tafola e bontšha ditsenyo 1, 2, 3, 4 le ditšweletšwa 5, 8, 11, 14. Fomula e ka ngwalwa y = 3n + 2. Ge n = 4, y = 3(4) + 2 = 14. Molao wo o šoma le ditsenyo tšeo di lego ka tlase ga lefela: ge tsenyo e le -2, setšweletšwa ke -4; ge tsenyo e le -1, setšweletšwa ke -1; ge tsenyo e le 0, setšweletšwa ke 2; ge tsenyo e le 1, setšweletšwa ke 5. Ka fao ditsenyo le ditšweletšwa di ka ba tšeo di lego ka tlase ga lefela, lefela goba tšeo di fetago lefela. Ka mantšu, tšea palo, e atiše ka 3 gomme o oketše ka 2. Mantšu, folootšekeramo, tafola, fomula le polelo ya dipalo di a lekana ge di hlaloša molao o tee gomme di fa setšweletšwa se tee go tsenyo e tee. Hlaola tsenyo le setšweletšwa, hwetša molao gomme o o leke ka dipalo tše mmalwa.' || chr(10) || chr(10) || '[SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Functions and Relationships';

UPDATE public.home_activities h
SET steps_sepedi='Kgetha molao wa go swana le “atiša ka 2 gomme o oketše ka 5”. Dira tafola ya bonnyane bja ditsenyo tše hlano le ditšweletšwa tša tšona. Thala folootšekeramo yeo e bontšhago dikgato. Ngwala fomula o šomiša tlhaka go emela tsenyo le ye nngwe go emela setšweletšwa. Hlaloša molao ka mantšu. Kgopela motho wa ka gae gore a kgethe tsenyo gomme a akanye setšweletšwa; ke moka lekola ka tafola le fomula ya gago. Hlaloša gore ke ka lebaka la eng ditsela tše ka moka di fa karabo e tee.' || chr(10) || chr(10) || '[SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Functions and Relationships';

UPDATE public.lessons l
SET
  sepedi_explanation=replace(sepedi_explanation,'Mothaladi wa dinomoro','Mothalopalo'),
  worked_example_sepedi=replace(worked_example_sepedi,'Mothaladi wa dinomoro','Mothalopalo')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.practice_questions q
SET
  question_text_sepedi=replace(question_text_sepedi,'Mothaladi wa dinomoro','Mothalopalo'),
  explanation_sepedi=replace(explanation_sepedi,'Mothaladi wa dinomoro','Mothalopalo')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.home_activities h
SET steps_sepedi=replace(steps_sepedi,'Mothaladi wa dinomoro','Mothalopalo')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.lessons
SET
  worked_example=replace(worked_example,chr(92)||'n',chr(10)),
  worked_example_sepedi=replace(worked_example_sepedi,chr(92)||'n',chr(10))
WHERE position(chr(92)||'n' in worked_example)>0
   OR position(chr(92)||'n' in worked_example_sepedi)>0;

UPDATE public.home_activities
SET
  steps=replace(steps,chr(92)||'n',chr(10)),
  steps_sepedi=replace(steps_sepedi,chr(92)||'n',chr(10))
WHERE position(chr(92)||'n' in steps)>0
   OR position(chr(92)||'n' in steps_sepedi)>0;

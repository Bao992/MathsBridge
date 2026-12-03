-- Follow-up correction after inspecting the persisted draft text.
-- Draft-only edits; no approval, publication, or release state is changed.

UPDATE public.lessons l
SET
  sepedi_explanation = 'Go arola (division) ke go aba palo ka dihlopha tše di lekanago goba go hwetša palo ya dihlopha tše di lekanago tšeo di ka bopšago. Palo yeo e arolwago e bitšwa searolwa (dividend); palo yeo re arolago ka yona ke searodi (divisor); gomme karabo e bitšwa khoušiente (quotient). Mohlala: 84 ÷ 4. Arola 84 go ba 80 + 4. 80 ÷ 4 = 20 gomme 4 ÷ 4 = 1. Ka fao 84 ÷ 4 = 21. Lekola ka go atiša: 21 × 4 = 84. Ge go šala palo, e bitšwa tšhaledi (remainder); tšhaledi e swanetše go ba ye nnyane go feta searodi (divisor). Akanya karabo pele o bala gomme o šomiše go atiša go lekola karabo ya gago. Phetolelo ye ke sengwalwa sa mathomo seo se thušitšwego ke AI; ga sešo sa lekwa ke setsebi sa Sepedi.',
  worked_example_sepedi = 'Go arola go aba palo ka dihlopha tše di lekanago goba go hwetša palo ya dihlopha. Searolwa (dividend) ke palo yeo e arolwago; searodi (divisor) ke palo yeo re arolago ka yona; khoušiente (quotient) ke karabo. Mohlala 1: 84 ÷ 4. Arola 84 go ba 80 + 4. 80 ÷ 4 = 20 gomme 4 ÷ 4 = 1; ka fao karabo ke 21. Lekola: 21 × 4 = 84. Mohlala 2: 156 ÷ 3. Arola 156 go ba 150 + 6. 150 ÷ 3 = 50 gomme 6 ÷ 3 = 2; ka fao karabo ke 52. Lekola: 52 × 3 = 156. Mohlala 3: 95 ÷ 4. 4 × 23 = 92 gomme go šala 3; ka fao 95 ÷ 4 = 23 ka tšhaledi ya 3. Tšhaledi e swanetše go ba ye nnyane go feta searodi. Akanya pele: 156 e kgauswi le 150 gomme 150 ÷ 3 = 50, ka fao karabo ya go batamela 50 e a kwagala. Go lekola, khoušiente × searodi = searolwa ge go se na tšhaledi; ge e le gona, khoušiente × searodi + tšhaledi = searolwa.\n\n[SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='Whole Numbers: Division';

UPDATE public.lessons l
SET sepedi_explanation=replace(sepedi_explanation,'Sebopego sa polygon se tswaletšwe','Sebopego sa pholikone se tswaletšwe')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='2D shapes';

UPDATE public.lessons l
SET sepedi_explanation=replace(sepedi_explanation,'Go oketša palo ye mpe','Go oketša palo yeo e lego ka tlase ga lefela')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.practice_questions q
SET explanation_sepedi=replace(explanation_sepedi,'Kelopapišo se bapetša','Kelopapišo e bapetša')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Ratio and proportion';

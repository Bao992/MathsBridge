-- Final copy clean-up after a read-back of the persisted AI draft corrections.
-- Draft-only; no reviewer approval or publication is created.

UPDATE public.lessons l
SET
  sepedi_explanation = replace(
    replace(
      l.sepedi_explanation,
      'Go oketša palo ye mpe',
      'Go oketša palo yeo e lego ka tlase ga lefela'
    ),
    'dinomoro tše mpe',
    'dinomoro tšeo di lego ka tlase ga lefela'
  )
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.lessons l
SET worked_example_sepedi = replace(
  worked_example_sepedi,
  E'\\n\\n[SEPEDI DRAFT',
  E'\n\n[SEPEDI DRAFT'
)
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='Whole Numbers: Division';

UPDATE public.practice_questions q
SET
  options_sepedi = jsonb_set(q.options_sepedi, '{2}', '"Sebopego sa mahlakore a mahlano"'::jsonb),
  explanation_sepedi = replace(q.explanation_sepedi, 'Mašaledi a 3', 'Tšhaledi ya 3')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id
  AND t.grade=4 AND t.title='2D shapes'
  AND q.question_text LIKE 'A closed shape has 4 straight sides%';

UPDATE public.practice_questions q
SET
  options_sepedi = (
    SELECT jsonb_agg(to_jsonb(replace(item.value, 'mašaledi', 'tšhaledi')) ORDER BY item.ordinality)
    FROM jsonb_array_elements_text(q.options_sepedi) WITH ORDINALITY AS item(value,ordinality)
  ),
  explanation_sepedi = replace(
    replace(q.explanation_sepedi, 'Mašaledi a 3', 'Tšhaledi ya 3'),
    'mašaledi',
    'tšhaledi'
  )
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id
  AND t.grade=4 AND t.title='Whole Numbers: Division';

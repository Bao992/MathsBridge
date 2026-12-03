-- Final formatting and terminology pass for AI-assisted Sepedi draft fields.
-- Converts literal escaped newline sequences to actual newlines and keeps all content Draft.

UPDATE public.lessons
SET worked_example_sepedi = replace(worked_example_sepedi, chr(92) || 'n', chr(10))
WHERE position(chr(92) || 'n' in worked_example_sepedi) > 0;

UPDATE public.lessons l
SET sepedi_explanation = replace(
  sepedi_explanation,
  'go oketša palo ye mpe',
  'go oketša palo yeo e lego ka tlase ga lefela'
)
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.practice_questions q
SET
  options_sepedi = (
    SELECT jsonb_agg(
      CASE item.value
        WHEN '23 tšhaledi 3' THEN '23 ka tšhaledi ya 3'
        WHEN '22 tšhaledi 7' THEN '22 ka tšhaledi ya 7'
        WHEN '24 tšhaledi 1' THEN '24 ka tšhaledi ya 1'
        WHEN '20 tšhaledi 5' THEN '20 ka tšhaledi ya 5'
        ELSE item.value
      END
      ORDER BY item.ordinality
    )
    FROM jsonb_array_elements_text(q.options_sepedi) WITH ORDINALITY AS item(value,ordinality)
  ),
  explanation_sepedi = replace(
    replace(explanation_sepedi, 'Tšhaledi ya 3 a ka tlase ga 4', 'Tšhaledi ya 3 e ka tlase ga 4'),
    'mašaledi',
    'tšhaledi'
  )
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id
  AND t.grade=4 AND t.title='Whole Numbers: Division';

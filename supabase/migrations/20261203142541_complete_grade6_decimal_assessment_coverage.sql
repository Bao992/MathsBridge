-- Add the missing Grade 6 decimal-subtraction assessment item.
-- The item remains Draft and includes an AI-assisted Sepedi translation.

INSERT INTO public.practice_questions (
  id, lesson_id, question_text, options, correct_option, explanation, status,
  question_text_sepedi, options_sepedi, explanation_sepedi
)
SELECT gen_random_uuid(),l.id,
  'A bottle contains 1,25 L of juice. You pour out 0,45 L. How much juice remains?',
  '["0,70 L","0,80 L","0,90 L","1,70 L"]'::jsonb,
  '0,80 L',
  'Subtract the amount poured out: 1,25 − 0,45 = 0,80 L.',
  'Draft',
  'Botšhelo bo na le 1,25 L ya jusi. Ge o tšhela 0,45 L ka ntle, go šala jusi ye kae? [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]',
  '["0,70 L","0,80 L","0,90 L","1,70 L"]'::jsonb,
  'Ntšha palo yeo e tšhetšwego ka ntle: 1,25 − 0,45 = 0,80 L. [SEPEDI DRAFT — AI-ASSISTED; NOT INDEPENDENTLY REVIEWED]'
FROM public.lessons l JOIN public.topics t ON t.id=l.topic_id
WHERE t.grade=6 AND t.title='Decimals'
AND NOT EXISTS (SELECT 1 FROM public.practice_questions q WHERE q.lesson_id=l.id AND q.question_text='A bottle contains 1,25 L of juice. You pour out 0,45 L. How much juice remains?');

UPDATE public.lessons
SET
  worked_example=regexp_replace(worked_example,E'\n{3,}',E'\n\n','g'),
  worked_example_sepedi=regexp_replace(worked_example_sepedi,E'\n{3,}',E'\n\n','g');

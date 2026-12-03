-- Close two first-pass content gaps identified during the full draft arithmetic review.
-- All records remain Draft; no content is approved or published.
begin;

update public.lessons l
set worked_example = l.worked_example || E'\n\nComparing fractions with different denominators: use equivalent fractions with a common denominator. For example, compare 2/3 and 3/4. Write 2/3 as 8/12 and 3/4 as 9/12. Since 9/12 is greater than 8/12, 3/4 is greater than 2/3. Use fraction strips or diagrams to check that the equivalent fractions represent the same amounts.\n\nAdding and subtracting mixed numbers with the same denominator: 1 2/5 + 2 1/5 = 3 3/5. For subtraction, 3 4/7 - 1 2/7 = 2 2/7. Add or subtract the whole-number parts and the fractional parts separately when no regrouping is needed; check that the fractional parts remain less than one whole.',
reviewer_note = l.reviewer_note || ' Additional draft examples now demonstrate comparing unlike denominators with equivalent fractions and adding/subtracting same-denominator mixed numbers. Recheck against the applicable 2027 Grade 5 ATP and have a qualified Mathematics/CAPS reviewer approve.',
status = 'Draft'
where l.topic_id = (
  select t.id from public.topics t
  where t.grade=5 and t.title='Fractions and equivalent fractions'
  order by t.topic_order limit 1
) and l.status='Draft';

update public.practice_questions
set question_text='A closed shape has 4 straight sides. What is its general name?'
where lesson_id in (
  select l.id from public.lessons l join public.topics t on t.id=l.topic_id
  where t.grade=4 and t.title='2D shapes' and l.status='Draft'
)
and question_text='A shape has 4 straight sides. What is its general name?';

commit;

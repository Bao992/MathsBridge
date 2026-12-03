-- Remove Grade 4 polygon classification detail that exceeds the stated lesson scope.
-- Keep the topic Draft and retain the dual-review publication gate.
UPDATE public.lessons l
SET worked_example = regexp_replace(
      l.worked_example,
      E'7\\. A regular polygon has equal sides and equal angles\\. An irregular polygon does not have all sides and angles equal\\. At this grade, focus on recognising and naming shapes and counting sides; do not introduce angle measurement or side-length classification as required Grade 4 outcomes\\.\\n?',
      '',
      'g'
    ),
    english_terms = replace(replace(l.english_terms, '; regular', ''), '; irregular', '')
FROM public.topics t
WHERE l.topic_id=t.id
  AND t.grade=4
  AND t.title='2D shapes'
  AND l.worked_example LIKE '%A regular polygon has equal sides%';
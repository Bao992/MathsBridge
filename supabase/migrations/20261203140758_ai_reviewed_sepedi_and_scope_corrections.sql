-- AI-assisted review corrections for clear translation errors and Grade 4 scope.
-- Draft-only changes in MathsBridge-Dev; no approval or publication.

UPDATE public.lessons l
SET
  sepedi_explanation = replace(
    replace(
      replace(l.sepedi_explanation,
        'Khutlotharo ya mahlakore a mane (quadrilateral)',
        'Khwatilitherale (quadrilateral)'),
      'Pentagon e na le mahlakore a mahlano, hexagon e na le a tshela, gomme heptagon e na le a šupago.',
      'Pentagon e na le mahlakore a mahlano gomme hexagon e na le mahlakore a tshela.'),
    'Sediko (circle)', 'Sekhele (circle)'),
  worked_example = replace(
    replace(l.worked_example, E'\n5. A heptagon has 7 straight sides.', ''),
    E'\n6. A circle is round', E'\n5. A circle is round'),
  worked_example_sepedi = replace(
    replace(
      replace(
        replace(l.worked_example_sepedi, 'Polygon', 'Pholikone'),
        'quadrilateral', 'khwatilitherale'),
      '; heptagon e na le a 7', ''),
    'Sediko', 'Sekhele')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='2D shapes';

UPDATE public.practice_questions q
SET
  options = (
    SELECT jsonb_agg(CASE WHEN item.value='"Heptagon"'::jsonb THEN '"Circle"'::jsonb ELSE item.value END ORDER BY item.ordinality)
    FROM jsonb_array_elements(q.options) WITH ORDINALITY AS item(value,ordinality)),
  options_sepedi = (
    SELECT jsonb_agg(CASE
      WHEN item.value='"Khutlonne"'::jsonb THEN '"Khwatilitherale"'::jsonb
      WHEN item.value='"Sediko"'::jsonb THEN '"Sekhele"'::jsonb
      WHEN item.value='"Khutlotharo-šupa"'::jsonb THEN '"Sekhele"'::jsonb
      ELSE item.value END ORDER BY item.ordinality)
    FROM jsonb_array_elements(q.options_sepedi) WITH ORDINALITY AS item(value,ordinality)),
  explanation_sepedi = replace(
    replace(q.explanation_sepedi,
      'Khutlonne ke khutlothalo yeo e nago le mahlakore a mane a thwii.',
      'Khwatilitherale ke sebopego se se tswaletšwego seo se nago le mahlakore a mane a thwii.'),
    'Sediko', 'Sekhele')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=4 AND t.title='2D shapes';

UPDATE public.lessons l
SET
  sepedi_explanation = replace(
    replace(
      replace(
        replace(
          replace(l.sepedi_explanation,
            'Palo yeo e arolwago e bitšwa dividend; palo yeo re arolago ka yona ke divisor; gomme karabo e bitšwa quotient.',
            'Palo yeo e arolwago e bitšwa searolwa (dividend); palo yeo re arolago ka yona ke searodi (divisor); gomme karabo e bitšwa khoušiente (quotient).'),
          'Arola 84 ka 80 le 4.', 'Arola 84 go ba 80 + 4.'),
        'Ge go šala palo, e bitšwa remainder; palo ye e šetšego e swanetše go ba nnyane go feta divisor.',
        'Ge go šala palo, e bitšwa tšhaledi (remainder); tšhaledi e swanetše go ba ye nnyane go feta searodi (divisor).'),
      'divisor', 'searodi (divisor)'),
    'quotient', 'khoušiente (quotient)'),
  worked_example_sepedi = replace(
    replace(
      replace(
        replace(l.worked_example_sepedi,
          'Dividend ke palo yeo e arolwago; divisor ke palo yeo re arolago ka yona; quotient ke karabo.',
          'Searolwa (dividend) ke palo yeo e arolwago; searodi (divisor) ke palo yeo re arolago ka yona; khoušiente (quotient) ke karabo.'),
        'Remainder e swanetše go ba nnyane go feta divisor.',
        'Tšhaledi (remainder) e swanetše go ba ye nnyane go feta searodi (divisor).'),
      'Remainder', 'Tšhaledi (remainder)'),
    'quotient', 'khoušiente (quotient)')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=4 AND t.title='Whole Numbers: Division';

UPDATE public.topics
SET description_sepedi=replace(description_sepedi,
  'Go nyakišiša dinomoro tše botse le tše mpe.',
  'Go nyakišiša dinomoro tšeo di fetago lefela le tšeo di lego ka tlase ga lefela.')
WHERE grade=7 AND title='Integers';

UPDATE public.lessons l
SET
  sepedi_explanation = replace(
    replace(
      replace(
        replace(l.sepedi_explanation,
          'Dinomoro tše di feletšego (integers) di akaretša dinomoro tše botse, dinomoro tše mpe le lefela.',
          'Dinomoro tše di feletšego (integers) di akaretša dinomoro tšeo di fetago lefela, tšeo di lego ka tlase ga lefela le lefela.'),
        'Dinomoro tše botse di feta lefela; dinomoro tše mpe di ka tlase ga lefela.',
        'Dinomoro tšeo di fetago lefela ke dinomoro tše di positifi; tšeo di lego ka tlase ga lefela ke dinomoro tše di negatifi.'),
      'Lefela ga se palo ye botse goba ye mpe.',
      'Lefela ga se palo yeo e fetago lefela goba yeo e lego ka tlase ga lefela.'),
    'Go oketša palo ye botse', 'Go oketša palo yeo e fetago lefela'),
  worked_example_sepedi = replace(
    replace(
      replace(
        replace(
          replace(l.worked_example_sepedi,
            'Integers di akaretša dinomoro tše botse, tše mpe le lefela.',
            'Dinomoro tše di feletšego (integers) di akaretša dinomoro tšeo di fetago lefela, tšeo di lego ka tlase ga lefela le lefela.'),
          'Dinomoro tše botse di feta lefela; tše mpe di ka tlase ga lefela; lefela ga se ye botse goba ye mpe.',
          'Dinomoro tšeo di fetago lefela ke tše di positifi; tšeo di lego ka tlase ga lefela ke tše di negatifi; lefela ga se ye e positifi goba ye e negatifi.'),
        'Go kopanya palo ye botse', 'Go kopanya palo yeo e fetago lefela'),
      'go kopanya ye mpe', 'go kopanya palo yeo e lego ka tlase ga lefela'),
    'dinomoro tše botse', 'dinomoro tšeo di fetago lefela')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.home_activities h
SET steps_sepedi=replace(steps_sepedi,
  'Swaya lefela, dinomoro tše hlano tše botse le tše hlano tše mpe.',
  'Swaya lefela, dinomoro tše hlano tšeo di fetago lefela le tše hlano tšeo di lego ka tlase ga lefela.')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Integers';

UPDATE public.topics
SET title_sepedi='Rešio le tekatekano [Sengwalwa sa AI; ga sešo sa lekwa]'
WHERE grade=7 AND title='Ratio and proportion';

UPDATE public.lessons l
SET
  sepedi_explanation = replace(
    replace(
      replace(
        replace(
          replace(
            replace(
              replace(l.sepedi_explanation, 'Karolelano (ratio)', 'Rešio (ratio)'),
              'karolelano', 'rešio'),
            'Dikaro tše di lekanago', 'Di-rešio tše di lekanago'),
          'ratio', 'rešio'),
        'Rešio (rešio)', 'Rešio (ratio)'),
      'Rate', 'Kelopapišo'),
    'rate', 'kelopapišo'),
  worked_example_sepedi = replace(
    replace(
      replace(
        replace(
          replace(
            replace(
              replace(l.worked_example_sepedi, 'Ratio', 'Rešio'),
              'ratio', 'rešio'),
            'di-rešio tše di lekanago', 'di-rešio tše di lekanago'),
          'Rate', 'Kelopapišo'),
        'rate', 'kelopapišo'),
      'Rešio e bapetša', 'Rešio e bapetša'),
    'kelopapišos', 'dikelopapišo')
FROM public.topics t
WHERE l.topic_id=t.id AND t.grade=7 AND t.title='Ratio and proportion';

UPDATE public.home_activities h
SET
  title_sepedi='Di-rešio le di-kelopapišo tše o di bonago tikologong [Sengwalwa sa AI; ga sešo sa lekwa]',
  steps_sepedi=replace(replace(replace(steps_sepedi,'ratio','rešio'),'Rate','Kelopapišo'),'rate','kelopapišo')
FROM public.topics t
WHERE h.topic_id=t.id AND t.grade=7 AND t.title='Ratio and proportion';

UPDATE public.practice_questions q
SET
  question_text_sepedi=replace(replace(replace(replace(question_text_sepedi,'karolelano','rešio'),'Karolelano','Rešio'),'seelo','kelopapišo'),'Seelo','Kelopapišo'),
  explanation_sepedi=replace(replace(replace(replace(explanation_sepedi,'karolelano','rešio'),'Karolelano','Rešio'),'seelo','kelopapišo'),'Seelo','Kelopapišo')
FROM public.lessons l, public.topics t
WHERE q.lesson_id=l.id AND l.topic_id=t.id AND t.grade=7 AND t.title='Ratio and proportion';

-- All records remain Draft; no reviewer approvals are created.

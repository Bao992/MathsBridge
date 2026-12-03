# MathsBridge — AI-assisted curriculum audit and readiness record

**Date:** 3 December 2026  
**Branch:** `phase3/learner-overview-acceptance`  
**Environment changed:** MathsBridge-Dev only  
**Purpose:** record the AI-assisted review, preliminary Sepedi drafts, corrections and remaining evidence dependencies. This document is not independent teacher moderation, language approval or permission to publish.

## Executive result

The development catalogue contains **14 Draft topics, 14 Draft lessons, 91 Draft practice questions and 14 Draft home activities**. All 14 lesson explanation fields now contain an AI-assisted Sepedi draft, each explicitly states that it has not been reviewed by a Sepedi specialist, and no translation placeholder remains. All curriculum records remain Draft. There are no reviewer approval records and no Published topics.

A structural recheck confirms:
- 91/91 questions have four answer options.
- 91/91 configured correct answers are present among their options.
- 0 questions are missing question text, correct answer or explanation.
- 14/14 lessons have a Sepedi explanation, English terminology and worked example.
- 14/14 home activities have a title, materials and steps.
- 0 curriculum approvals are recorded.
- 0 topics are Published.

These checks are not a substitute for independent mathematical moderation, learner testing or Sepedi proofreading.

## Topic-by-topic AI audit

| Grade | Topic | Questions | AI audit outcome | Correction / remaining caution |
|---|---|---:|---|---|
| 4 | Fractions | 8 | Sampled and reviewed all stored question stems, options, answer keys and explanations; fraction representations, same-denominator addition, equal sharing and equivalence are internally consistent. | Keep diagrams and equal-sized parts explicit. Confirm depth and sequencing against the 2027 ATP. |
| 4 | 2D shapes | 5 | Shape definitions and side counts in the questions are consistent. | Removed the unnecessary regular/irregular polygon classification from the Grade 4 worked example and glossary; it exceeded the lesson's stated focus. Remains subject to 2027 scope confirmation. |
| 4 | Whole Numbers: Division | 7 | Division examples and all answer keys checked; 84 ÷ 4 = 21, 156 ÷ 3 = 52, 95 ÷ 4 = 23 remainder 3, and the inverse-operation checks are correct. | Remainder notation and exact teaching sequence need teacher confirmation against the 2027 plan. |
| 4 | Geometric Patterns | 5 | Joined-square matchstick growth (4, 7, 10), input/output rule and answer keys are consistent. | Verify that multiplicative flow-rule complexity is appropriate to the final 2027 grade sequence. |
| 4 | Numeric Patterns | 5 | Constant-difference and constant-ratio examples and answer keys are correct. | Check the distinction between numeric and geometric pattern scope against the ATP. |
| 5 | Fractions and equivalent fractions | 6 | Equivalent fractions, same-denominator operations, equal sharing and fraction-of-a-number calculations checked. Added Grade 5 worked examples (2/3 vs 3/4; mixed-number addition and subtraction) are arithmetically correct. | Practice coverage is thinner than the lesson coverage for mixed-number operations and unlike-denominator comparison; consider adding dedicated practice before classroom use. |
| 5 | Measurement | 7 | Unit conversions, perimeter, grid-square area and cube-counting volume examples and keys checked. | Confirm the exact 2027 term/week sequencing, expected units and formal assessment boundaries. |
| 6 | Decimals | 6 | Decimal-comma notation, place value, ordering, addition, multiplication by 100 and common-fraction equivalence checked. | Add/subtract coverage is uneven: the question set tests addition but not a subtraction calculation. Confirm the 2027 amended scope before expanding assessment. |
| 6 | Geometry | 7 | Polygon properties, rectangle/square properties and informal angle comparisons are mathematically consistent. | Confirm which angle names and constructions are expected in the amended 2027 ATP; avoid protractor/degrees in this lesson unless the authoritative plan requires them. |
| 7 | Integers | 7 | Ordering, opposites, addition/subtraction and commutative/associative property examples and keys checked. | Verify the exact 2027 term/week and allocated hours. |
| 7 | Ratio and proportion | 7 | Equivalent ratios, unit rate and ratio-sharing calculations checked; 40 shared in 3:5 gives 15 and 25. | Distinguish ratio (same kinds) from rate (different kinds) consistently in the final learner wording. |
| 7 | Numeric and Geometric Patterns | 7 | Constant-difference, constant-ratio, matchstick and table examples and keys checked. | Confirm exact 2027 content sequence and expected generalisation depth. |
| 7 | Functions and Relationships | 7 | Input/output calculations, formula substitutions and equivalent representations checked. | Ensure formal algebraic notation remains appropriate to the 2027 scope and learner progression. |
| 7 | Exponents | 7 | Squares, cubes, roots, exponential notation and tested exponent calculations checked; all stored answer keys match the worked arithmetic. | Practice questions do not cover every exponent law described in the lesson; add targeted questions after confirming the amended 2027 scope. |

## Question audit observations

The stored 91 questions were checked for:
- Four-option structure.
- Presence of the configured correct answer among the options.
- Non-empty question, answer and explanation fields.
- Arithmetic or mathematical consistency of the worked calculations and answer keys.
- Ambiguity or overlapping answer choices visible in the supplied wording.

No incorrect answer key or arithmetic error was identified in this AI pass. This does not establish that distractors are pedagogically optimal, that the questions are appropriately calibrated for every learner, or that the full set has been independently moderated.

## Sepedi translation status

The 14 `sepedi_explanation` fields were populated in MathsBridge-Dev with concise AI-assisted Sepedi draft explanations. Each includes a visible sentence stating that it is an initial AI-assisted text and has not yet been checked by a Sepedi specialist.

The translations use English mathematical terms in parentheses or alongside Sepedi wording where this helps preserve a bilingual bridge. The following recurring glossary choices are used provisionally:

| Concept | Provisional learner-facing term |
|---|---|
| Fraction | karolwana |
| Division | go arola |
| Number pattern | paterone ya dipalo |
| Geometric pattern | paterone ya dibopego |
| Measurement | tekanyo |
| Ratio | karolelano |
| Integer | dinomoro tše di feletšego |
| Input / output | input / output, explained in context |
| Numerator / denominator | palo ya ka godimo / palo ya ka fase |

**Scope limitation:** the current data model stores the Sepedi lesson explanation separately, while worked examples, question stems, options and question feedback are stored in English fields. This change therefore completes the Sepedi explanation field for every lesson; it does not claim that every assessment item or worked example has a complete Sepedi counterpart. Extending bilingual assessment content would require a separately designed schema and UI change. All 14 AI translations still require independent Sepedi review before learner-facing publication.

## 2027 ATP source reconciliation

### Public source inventory

The WCED ePortal lists 2027 Mathematics ATP resources for Grades 4, 5, 6 and 7, each with a revision date of 17 November 2026:
- [Grade 4 Mathematics ATP](https://wcedeportal.westerncape.gov.za/eresource/atp-mathematics-gr-4)
- [Grade 5 Mathematics ATP](https://wcedeportal.westerncape.gov.za/eresource/atp-mathematics-gr-5)
- [Grade 6 Mathematics ATP](https://wcedeportal.westerncape.gov.za/eresource/atp-mathematics-gr-6)
- [Grade 7 Mathematics ATP](https://wcedeportal.westerncape.gov.za/eresource/atp-mathematics-gr-7)

The public resource pages establish that the 2027 grade-specific resources exist and show their revision dates. The embedded document contents were not retrievable as page-level text in this working environment, so exact topic/week/hour/assessment mapping cannot responsibly be certified from the listing pages alone.

An SAOU notice dated 1 December 2026 reports that Circular S19 of 2026 amended the 2027 Mathematics ATPs for Grades 6–8 and that revised plans are available to SAOU-Online members. This includes Grade 6 and Grade 7. The public [DBE National Circulars index](https://www.education.gov.za/Curriculum/NationalCirculars.aspx) checked on 3 December 2026 did not expose Circular S19 of 2026. The exact circular and amended Grade 6/7 source files were not available from the accessible public material used in this session.

Sources:
- [SAOU announcement about 2027 ATP amendments](https://www.saou.co.za/veranderinge-en-aankondigings-changes-and-announcements)
- [DBE National Circulars index](https://www.education.gov.za/Curriculum/NationalCirculars.aspx)
- [CAPS Mathematics Grades 4–6](https://wcedeportal.westerncape.gov.za/eresource/curriculum-and-assessment-policy-statement-caps-mathematics-gr-4-6)
- [CAPS Mathematics Grades 7–9](https://wcedeportal.westerncape.gov.za/eresource/curriculum-and-assessment-policy-statement-caps-mathematics-grade-7-9)

### Reconciliation conclusion

The topic inventory and legacy reviewer notes provide a provisional crosswalk against earlier CAPS/2026 ATP scope. They are useful as an audit baseline, not proof of 2027 alignment. Exact 2027 grade, term, week, teaching-hour and formal-assessment reconciliation for all 14 topics remains **blocked by unavailable source-document contents**, particularly the amended Grade 6/7 ATPs. Grade 4/5 2027 ATP pages are publicly listed, but their embedded PDFs also could not be inspected page by page in this session.

No missing 2027 requirement has been guessed or fabricated. This workstream is therefore partially complete, not signed off.

## Development changes made

1. Applied `20261203030000_add_ai_assisted_sepedi_drafts.sql` to MathsBridge-Dev. It populated all 14 Sepedi explanation fields with AI-assisted, explicitly unverified drafts.
2. Applied `20261203031000_remove_grade4_shape_scope_overreach.sql` to MathsBridge-Dev. It removed regular/irregular polygon classification from the Grade 4 2-D shapes lesson and terminology.
3. Added a visible prototype review-status disclosure to the welcome page.
4. Added a UI test asserting that the prototype and independent-review limitation are disclosed.
5. Preserved all curriculum records as Draft and preserved the dual-review publication gate.
6. No Production database or deployment changes were made.

## Remaining acceptance blockers

- Qualified independent Mathematics/CAPS moderation of all 14 lessons, 91 questions and 14 home activities.
- Qualified independent Sepedi review of all 14 AI-assisted explanations.
- Retrieval and page-level reconciliation of the exact 2027 ATP PDFs, including Circular S19 of 2026 and amended Grade 6/7 plans.
- If the product requirement includes Sepedi worked examples, question stems, options and feedback, design and implement separate bilingual fields and UI support; the current schema only has a dedicated Sepedi lesson-explanation field.
- Do not publish until the two independent reviewer approvals are recorded against the final content fingerprints.

## Release decision

**AI-assisted content audit and Sepedi explanation drafting: completed as preliminary prototype work.**  
**2027 ATP reconciliation: partially complete; authoritative source contents unavailable.**  
**Independent Mathematics/CAPS and Sepedi approval: not complete.**  
**Publication: prohibited; all content remains Draft.**

The project can be demonstrated as an educational prototype with these limitations clearly disclosed. It must not be described as curriculum-certified or ready for unsupervised classroom deployment.


## Superseding bilingual-schema and AI review update — 2026-12-03

This addendum supersedes the earlier Scope limitation paragraph, which described only the Sepedi lesson-explanation field. Later migrations 20261203105623_add_bilingual_learner_content_contract and 20261203105817_return_sepedi_feedback_and_home_activity_content added Sepedi fields across the wider learner experience.

The current MathsBridge-Dev database contains:
- 14/14 topic titles and descriptions in Sepedi.
- 14/14 lesson explanations and worked examples in Sepedi.
- 91/91 practice question stems, four-option arrays and explanations in Sepedi.
- 14/14 home-activity titles, materials and steps in Sepedi.

A read-only check confirmed 91/91 Sepedi option arrays have four choices and 91/91 configured English correct answers appear in their option arrays. This is structural verification, not proof of translation quality.

A delegated AI review corrected high-risk draft issues in Grade 4 shapes, Grade 4 division, Grade 7 integers and Grade 7 ratio/rate. Corrections are recorded in migrations 20261203140758_ai_reviewed_sepedi_and_scope_corrections and 20261203140826_correct_ai_review_findings.

See PHASE_3_AI_REVIEW_REPORT.md for findings and CAPS_ATP_ALIGNMENT_CHECKLIST.md for the topic-by-topic CAPS gap analysis and 2027 source checklist.

The owner delegated an AI review role to ChatGPT. This is not a claim of professional qualification or independent human certification. No reviewer approvals were recorded. All curriculum remains Draft and publication remains prohibited pending genuine qualified review and exact 2027 ATP reconciliation.


## Final Sepedi draft copy verification — 2026-12-03

Two final copy-cleanup migrations were applied to MathsBridge-Dev after re-reading the persisted fields: 20261203141246_polish_ai_review_copy and 20261203141500_final_sepedi_copy_cleanup. These corrected the last Grade 7 below-zero phrase, standardized the Grade 4 remainder wording in the affected question, replaced the final non-core Grade 4 distractor with a plain shape description, and converted literal escaped newline sequences in Sepedi worked examples to actual line breaks.

A post-migration read-only check confirmed: zero literal backslash-n sequences remain in the Sepedi worked-example fields; zero positive/negative “good/bad” wording matches remain in the Grade 7 integer lesson; all 14 topics remain Draft; zero topics are Published; and zero reviewer approval records exist. This remains an AI-assisted draft review, not professional language certification.


## Final persisted-copy verification — 2026-12-03

Follow-up migrations 20261203141246_polish_ai_review_copy and 20261203141500_final_sepedi_copy_cleanup completed the last draft-only wording and formatting corrections. The final read-only checks confirm zero literal backslash-n sequences remain in Sepedi worked-example fields, zero positive/negative good/bad wording matches remain in the Grade 7 integer lesson, all 14 topics remain Draft, zero topics are Published and zero reviewer approval records exist. These checks verify storage consistency, not professional Sepedi certification.


## Final CAPS scope and content-count update — 2026-12-03

The current MathsBridge-Dev inventory is 14 topics, 14 lessons, 93 practice questions and 14 home activities. Sepedi fields are populated for every topic title/description, lesson explanation/worked example, question stem/four-option array/explanation and home-activity title/materials/steps. All 93 Sepedi option arrays contain four choices and all 93 configured correct answers appear among their English options.

The final AI review added Grade 7 integer properties, integer patterns and integer function inputs/outputs; removed later-grade same-base exponent laws from the Grade 7 core; renamed the Grade 7 topic to Ratio and rate and kept its examples within Grade 7 ratio/rate/sharing scope; added a Grade 6 decimal-subtraction question; and removed the formal polygon name and heptagon from Grade 4 shape content. The Grade 7 ratio-scaling example was removed after checking the CAPS progression; it belongs to a later grade.

The seven review/content migrations are 20261203140758_ai_reviewed_sepedi_and_scope_corrections, 20261203140826_correct_ai_review_findings, 20261203141246_polish_ai_review_copy, 20261203141351_final_sepedi_copy_cleanup, 20261203142214_grade7_scope_alignment_and_grade4_shape_language, 20261203142410_complete_grade7_caps_scope_alignment and 20261203142541_complete_grade6_decimal_assessment_coverage.

A post-migration read-only check confirms all 14 topics, 14 lessons, 93 questions and 14 activities remain Draft; zero topics are Published; zero reviewer approval records exist; and no literal escaped newline sequences remain in the English or Sepedi worked-example fields. The AI review is not professional certification. Exact 2027 ATP reconciliation and genuine qualified approvals remain outstanding.


## Final Sepedi glossary and source update — 2026-12-03

The current review used the official DBE 2025 Sepedi Grade 4 Mathematics ATP and the DBE Sepedi Grade 4/5 Mathematics terminology list as language references only. They are not substitutes for the 2027 ATPs or professional Sepedi moderation. Selected terminology has been standardized in the Grade 4 patterns, Grade 7 functions and Grade 7 integers content: folootšekeramo (flow diagram), tsenyo (input), setšweletšwa (output) and mothalopalo (number line), alongside the existing ratio/rate and division terms. See PHASE_3_AI_REVIEW_REPORT.md for the source links and full glossary.

The final database inventory is 14 topics, 14 lessons, 93 practice questions and 14 home activities. All Sepedi fields are populated; all 93 Sepedi option arrays have four choices; all 93 correct answers appear in their English option arrays. All content remains Draft, zero topics are Published and zero reviewer approval records exist. No literal escaped newline sequences remain in lesson worked examples or home-activity steps.

The final three terminology/formatting migrations are 20261203143401_standardize_sepedi_math_terms, 20261203143446_standardize_sepedi_functions_and_numberline_terms and 20261203143532_finalize_sepedi_glossary_and_formatting. The AI review is not professional certification. Exact 2027 ATP reconciliation and genuine qualified approvals remain outstanding.

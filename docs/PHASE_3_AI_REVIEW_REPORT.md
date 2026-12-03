# MathsBridge Phase 3 — AI review report

**Review date:** 3 December 2026  
**Branch:** phase3/learner-overview-acceptance  
**Environment:** MathsBridge-Dev only  
**Review role:** AI review lead, delegated by the project owner  
**Disposition:** AI first-pass review and draft corrections completed for the identified scope; formal professional certification remains outstanding.

## Reviewer qualification boundary

The project owner delegated the reviewer role to ChatGPT because no qualified reviewer was available. I accepted responsibility for a careful AI first-pass review, source checks, defect identification, conservative draft-only corrections and an auditable review record.

I cannot truthfully claim to be a registered South African Mathematics teacher, CAPS subject specialist, accredited Sepedi translator or human language professional. This is an AI-assisted review, not professional certification or independent human moderation. No fictitious reviewer credentials or approvals have been entered. The database's dual Mathematics/CAPS and Sepedi approval gate remains intact and unapproved.

## Current content inventory

A read-only MathsBridge-Dev audit confirms:

| Content | Count | Sepedi fields populated |
|---|---:|---:|
| Topics | 14 | 14 titles and descriptions |
| Lessons | 14 | 14 explanations and worked examples |
| Practice questions | 93 | 93 stems, four-option arrays and explanations |
| Home activities | 14 | 14 titles, materials lists and steps |

Integrity checks:
- All 93 Sepedi option arrays contain four choices.
- All 93 configured correct answers appear in their English option arrays.
- All 14 topics, 14 lessons, 93 questions and 14 home activities remain Draft.
- Published topics: 0. Reviewer approval records: 0.
- No production database or production deployment was changed.

These checks establish field coverage and answer-option consistency, not full translation quality or professional moderation.

## AI language and content corrections

| Area | Finding | Draft correction applied |
|---|---|---|
| Grade 4 2D shapes | “Khutlotharo ya mahlakore a mane” risks teaching a triangle as a four-sided shape. | Replaced it with DBE-listed “Khwatilitherale”; corrected the question option and explanation. |
| Grade 4 2D shapes | Heptagon appeared in Grade 4 core content, and the formal name “polygon” was introduced too early. | Removed heptagon and the formal polygon name from Grade 4 core text; retained descriptive side-count language. |
| Grade 4 division | “Arola 84 ka 80 le 4” could be read as dividing by 80 and by 4, rather than partitioning 84 into 80 + 4. | Rewrote it as “Arola 84 go ba 80 + 4”; added searolwa, searodi, khoušiente and tšhaledi alongside English terms. |
| Grade 7 integers | “Dinomoro tše botse” / “tše mpe” suggests good/bad numbers for positive/negative integers. | Replaced evaluative wording with descriptions relative to zero; added commutative and associative multiplication examples alongside addition properties. |
| Grade 7 ratio/rate | The original topic title implied broader proportion content than the Grade 7 CAPS scope. | Renamed it “Ratio and rate”; standardised the draft terms to “rešio” and “kelopapišo”; removed Grade 8 ratio-scaling content. |
| Grade 7 exponents | Same-base exponent laws appeared in a Grade 7 core lesson although they belong to later-grade exponent-law work. | Removed the same-base law examples and replaced an exponent-law question with a Grade 7 comparison of powers. |
| Grade 7 patterns | The worked examples did not clearly show an integer sequence. | Added 5, 2, -1, -4, -7 with a constant difference of -3. |
| Grade 7 functions | The function example and questions used only positive inputs. | Added negative, zero and positive inputs/outputs and a practice question using n = -2. |
| Grade 6 decimals | The practice set did not include a decimal-subtraction item, despite subtraction being in Grade 6 CAPS. | Added a two-decimal-place subtraction question using decimal-comma notation. |

Corrections are recorded in these MathsBridge-Dev migrations:
- 20261203140758_ai_reviewed_sepedi_and_scope_corrections
- 20261203140826_correct_ai_review_findings
- 20261203141246_polish_ai_review_copy
- 20261203141351_final_sepedi_copy_cleanup
- 20261203142214_grade7_scope_alignment_and_grade4_shape_language
- 20261203142410_complete_grade7_caps_scope_alignment
- 20261203142541_complete_grade6_decimal_assessment_coverage

All corrections preserve Draft status and create no approvals.

## Provisional topic-by-topic CAPS review

| Grade | Topic | AI review result | Remaining release check |
|---|---|---|---|
| 4 | Fractions | Common-fraction examples and sampled calculations are internally consistent. | Verify exact 2027 sequence and Sepedi fraction vocabulary. |
| 4 | 2D shapes | Quadrilateral term corrected; formal polygon name and heptagon removed from Grade 4 core. | Verify Sepedi shape vocabulary and exact 2027 sequence. |
| 4 | Whole Numbers: Division | Three-digit-by-one-digit examples, partitioning and remainder checks are internally consistent. | Verify exact 2027 sequence and formal assessment expectations. |
| 4 | Geometric Patterns | Joined-square sequence 4, 7, 10, 13 is consistent. | Verify exact 2027 sequence and teaching time. |
| 4 | Numeric Patterns | Constant-difference and constant-ratio examples are consistent. | Verify learner-created pattern coverage and exact 2027 sequence. |
| 5 | Fractions and equivalent fractions | Equivalent forms, comparison/order, same-denominator operations, mixed numbers and fractions of whole numbers are represented. | Verify question coverage against the exact 2027 plan. |
| 5 | Measurement | Unit conversions, perimeter addition, grid-square area and cube-counting volume examples are internally consistent. | Keep area/volume practical; do not require formula memorisation at Grade 5. |
| 6 | Decimals | Place value, decimal comma, comparison/order, addition/subtraction, multiplication by 10/100 and fraction equivalence are represented; a subtraction question was added. | Verify exact amended 2027 sequence and formal assessment. |
| 6 | Geometry | Angle categories and polygon properties are internally consistent; lesson avoids protractor/degrees. | Verify exact amended 2027 sequence. |
| 7 | Integers | Ordering, number-line reasoning, opposites, addition/subtraction and commutative/associative properties of addition and multiplication are represented. | Verify the exact 2027 sequence and contextual problem coverage. |
| 7 | Ratio and rate | Comparing same-kind and different-kind quantities, rate and sharing a given ratio are represented. | Verify exact 2027 sequence; Grade 8 ratio-scaling and Grade 9 direct/indirect proportion are not presented as Grade 7 core. |
| 7 | Numeric and Geometric Patterns | Non-constant patterns, learner-created patterns, tables, verbal rules and an integer sequence are represented. | Verify exact 2027 sequence and cognitive demand. |
| 7 | Functions and Relationships | Flow diagrams, tables, formulae, number sentences and integer input/output values are represented. | Verify exact 2027 sequence and assessment coverage. |
| 7 | Exponents | Squares, cubes, roots, whole numbers in exponential form and calculations with exponential forms are represented; later-grade same-base laws were removed from Grade 7 core. | Verify exact 2027 sequence and ensure extension content stays out of core assessment. |

This is an AI first-pass review of the 14 seeded topics, not a claim that the full Grades 4–7 annual syllabus is implemented or that every language nuance and assessment requirement has been independently moderated.

## Provisional Sepedi terminology reference

The DBE MTbBE Mathematics Toolkit and its Sepedi Mathematics terminology list were used as references for the corrections above:

| English concept | DBE-listed / provisional Sepedi term |
|---|---|
| Quadrilateral | Khwatilitherale |
| Ratio | Rešio |
| Rate | Kelopapišo |
| Dividend | Searolwa |
| Divisor | Searodi |
| Quotient | Khoušiente |
| Remainder | Tšhaledi |

Other terms such as fraction, numerator, denominator, whole number, measurement, area, perimeter, volume, input and output still need a deliberate learner-facing glossary decision. Pair technical loanwords with plain Sepedi explanations at first introduction.

## Bilingual coverage and publication status

The current schema stores Sepedi for topic titles/descriptions, lesson explanations/worked examples, question stems/options/explanations and home-activity titles/materials/steps. All fields remain AI-assisted drafts. No Sepedi approval is recorded. No topic is Published. The learner API continues to expose only Published curriculum; the synthetic demo is separate and uses local in-memory sample data.

## 2027 ATP source limitations

The CAPS baseline was checked against DBE Mathematics Grades 4–6 and Grades 7–9. The WCED ePortal lists 2027 Mathematics ATP resources for Grades 4–7, revised 17 November 2026, but the embedded PDF contents could not be extracted page by page in this review. SAOU's 1 December 2026 notice reports Circular S19 of 2026 amendments to the 2027 Mathematics ATPs for Grades 6–8. The actual circular and amended Grade 6/7 Mathematics ATP files were not obtained from an authoritative public source.

Therefore exact 2027 term/week/hour/formal-assessment mapping is not signed off. Grade 6/7 alignment is especially pending the Circular S19 amendment files.

## Release decision

**AI first-pass review and draft corrections:** completed for the 14 seeded topics.  
**Full 2027 ATP reconciliation:** not complete.  
**Professional Mathematics/CAPS and Sepedi certification:** not complete.  
**Publication:** not authorised; all content remains Draft.

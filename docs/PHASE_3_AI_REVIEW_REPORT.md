# MathsBridge Phase 3 — AI review report

**Review date:** 3 December 2026  
**Branch:** phase3/learner-overview-acceptance  
**Environment:** MathsBridge-Dev only  
**Review role:** AI review lead, delegated by the project owner  
**Disposition:** AI editorial review and corrections completed for identified issues; formal professional certification remains outstanding.

## Reviewer qualification boundary

The project owner delegated the reviewer role to ChatGPT because no qualified reviewer was available. I accepted responsibility for a careful first-pass review, source checks, defect identification, conservative draft-only corrections and an auditable review record.

I cannot truthfully claim to be a registered South African Mathematics teacher, CAPS subject specialist, accredited Sepedi translator or human language professional. This is an AI-assisted review, not professional certification or independent human moderation. No fictitious reviewer credentials or approvals have been entered. The database's two-person Mathematics/CAPS and Sepedi approval gate remains intact and unapproved.

## Current content inventory

A read-only MathsBridge-Dev audit confirms:

| Content | Count | Sepedi fields populated |
|---|---:|---:|
| Topics | 14 | 14 titles and descriptions |
| Lessons | 14 | 14 explanations and worked examples |
| Practice questions | 91 | 91 stems, four-option arrays and explanations |
| Home activities | 14 | 14 titles, materials lists and steps |

Integrity checks:
- All 91 Sepedi option arrays contain four choices.
- All 91 configured English correct answers appear in their option arrays.
- All 14 topics, 14 lessons, 91 questions and 14 home activities remain Draft.
- Published topics: 0. Reviewer approval records: 0.
- No production database or production deployment was changed.

These are structural checks, not proof that every Sepedi sentence is idiomatic or every distractor pedagogically optimal.

## AI language review — findings and corrections

| Area | Finding | Draft correction applied |
|---|---|---|
| Grade 4 2D shapes | “Khutlotharo ya mahlakore a mane” combines the word used for triangle with “four sides”, risking a wrong shape name. | Replaced it with DBE-listed “Khwatilitherale”; corrected the question option and explanation. |
| Grade 4 2D shapes | Heptagon appeared in the Grade 4 core example, although the Intermediate Phase progression introduces it in Grade 5. | Removed heptagon from Grade 4 core content and replaced it with a familiar circle distractor. |
| Grade 4 2D shapes | Polygon and circle terminology was inconsistent with the DBE Sepedi Mathematics terminology reference. | Used “pholikone” and “sekhele” in the affected draft text. |
| Grade 4 division | “Arola 84 ka 80 le 4” could be read as dividing 84 by 80 and by 4, rather than partitioning 84 into 80 + 4. | Rewrote it as “Arola 84 go ba 80 + 4”. Added searolwa, searodi, khoušiente and tšhaledi alongside English terms. |
| Grade 7 integers | “Dinomoro tše botse” / “tše mpe” literally suggests good/bad numbers for positive/negative integers. | Replaced the evaluative wording with descriptions relative to zero. |
| Grade 7 ratio/rate | Ratio and rate terminology was inconsistent across the lesson, worked example and questions. | Standardised the draft to “rešio” and “kelopapišo”. |

Corrections were applied to MathsBridge-Dev through migrations:
- 20261203140758_ai_reviewed_sepedi_and_scope_corrections
- 20261203140826_correct_ai_review_findings

The second migration corrects exact persisted division wording after the first migration. The final stored text was re-read.

## Provisional topic-by-topic review

| Grade | Topic | AI review result | Remaining issue before release |
|---|---|---|---|
| 4 | Fractions | Core examples and sampled practice calculations are internally consistent. | Confirm fraction vocabulary and denominator/numerator register; exact 2027 term/week pending. |
| 4 | 2D shapes | Quadrilateral terminology corrected; heptagon removed from Grade 4 core content. | Sepedi shape vocabulary still needs human review; exact 2027 source page pending. |
| 4 | Whole Numbers: Division | Calculations and remainder checks are correct; partition wording corrected. | Teacher to confirm strategy and remainder language in the 2027 sequence. |
| 4 | Geometric Patterns | Joined-square sequence 4, 7, 10, 13 is consistent. | Confirm flow-diagram and multiplicative pattern depth for 2027. |
| 4 | Numeric Patterns | Constant-difference and constant-ratio examples are consistent. | Verify learner-created patterns and verbal rules. |
| 5 | Fractions and equivalent fractions | Equivalent-fraction comparison, same-denominator operations, mixed numbers and fractions of whole numbers are represented. | Ensure practice coverage matches the lesson coverage. |
| 5 | Measurement | Unit conversions, perimeter addition, grid-square area and cube-counting volume examples are internally consistent. | Keep area/volume practical; do not introduce formula memorisation as a Grade 5 requirement. |
| 6 | Decimals | Decimal-comma notation and sampled calculations are correct. | Practice set has uneven operation coverage; include a subtraction item if full assessment coverage is required. |
| 6 | Geometry | Angle categories and polygon properties are internally consistent; lesson avoids protractor/degrees. | Verify exact Grade 6 scope and sequence against amended 2027 ATP. |
| 7 | Integers | Number-line comparisons, opposites and addition/subtraction examples are correct; positive/negative wording corrected. | Missing parts of full CAPS integer scope, including multiplication/division and distributive-property work. |
| 7 | Ratio and proportion | Equivalent ratios, rate calculation and sharing calculations are correct; terms standardised. | Missing direct/indirect proportion and increasing/decreasing a quantity in a given ratio. |
| 7 | Numeric and Geometric Patterns | Difference, ratio and joined-square examples are consistent. | Strengthen general rules, algebraic generalisation and broader pattern variety. |
| 7 | Functions and Relationships | Input/output, flow-diagram, table and formula representations are internally consistent. | Confirm notation and depth against exact 2027 ATP. |
| 7 | Exponents | Squares, cubes, roots and same-base laws are internally consistent. | Check/expand the full law set, including zero exponent and power of a product. |

This is a first-pass AI review, not complete human moderation of every language nuance, misconception, distractor or assessment requirement.

## Provisional Sepedi terminology reference

The DBE MTbBE Mathematics Toolkit and its Sepedi Mathematics terminology list were used as a reference for the corrections above:

| English concept | DBE-listed / provisional Sepedi term |
|---|---|
| Quadrilateral | Khwatilitherale |
| Polygon | Pholikone |
| Circle | Sekhele |
| Ratio | Rešio |
| Rate | Kelopapišo |
| Dividend | Searolwa |
| Divisor | Searodi |
| Quotient | Khoušiente |
| Remainder | Tšhaledi |

Fraction, numerator, denominator, whole number, measurement, area, perimeter, volume, input and output still need a deliberate learner-facing glossary decision. Pair technical loanwords with plain Sepedi explanations at first introduction. Do not assume literal translation preserves mathematical meaning.

## Bilingual coverage and publication status

The current schema stores Sepedi for topic titles/descriptions, lesson explanations/worked examples, question stems/options/explanations and home-activity titles/materials/steps. This supersedes earlier documentation that described only the lesson-explanation field as bilingual.

All these fields remain AI-assisted drafts. No Sepedi approval is recorded. No topic is Published. The learner API continues to expose only Published curriculum; the synthetic demo is separate and uses local in-memory sample data.

## Curriculum and source limitations

The CAPS baseline was checked against DBE Mathematics Grades 4–6 and Grades 7–9. The WCED ePortal lists 2027 Mathematics ATP resources for Grades 4–7, revised 17 November 2026, but the embedded PDF contents could not be extracted page by page in this review. SAOU's 1 December 2026 notice reports Circular S19 of 2026 amendments to 2027 Mathematics ATPs for Grades 6–8. The actual circular and amended Grade 6/7 Mathematics ATP files were not obtained from an authoritative public source.

Therefore:
- Topic-to-CAPS comparison is a provisional content-scope review.
- Exact 2027 term/week/hour/formal-assessment mapping is not signed off.
- Grade 6/7 2027 alignment is especially blocked pending Circular S19 amendment files.
- No curriculum certification or publication approval is claimed.

## Release decision

**AI review and conservative draft corrections:** completed for identified issues.  
**Full 2027 ATP reconciliation:** not complete.  
**Professional Mathematics/CAPS and Sepedi certification:** not complete.  
**Publication:** not authorised; all content remains Draft.


## Final Sepedi draft copy verification — 2026-12-03

Two final copy-cleanup migrations were applied to MathsBridge-Dev after re-reading the persisted fields: 20261203141246_polish_ai_review_copy and 20261203141500_final_sepedi_copy_cleanup. These corrected the last Grade 7 below-zero phrase, standardized the Grade 4 remainder wording in the affected question, replaced the final non-core Grade 4 distractor with a plain shape description, and converted literal escaped newline sequences in Sepedi worked examples to actual line breaks.

A post-migration read-only check confirmed: zero literal backslash-n sequences remain in the Sepedi worked-example fields; zero positive/negative “good/bad” wording matches remain in the Grade 7 integer lesson; all 14 topics remain Draft; zero topics are Published; and zero reviewer approval records exist. This remains an AI-assisted draft review, not professional language certification.


## Final persisted-copy verification — 2026-12-03

Follow-up migrations 20261203141246_polish_ai_review_copy and 20261203141500_final_sepedi_copy_cleanup completed the last draft-only wording and formatting corrections. The final read-only checks confirm zero literal backslash-n sequences remain in Sepedi worked-example fields, zero positive/negative good/bad wording matches remain in the Grade 7 integer lesson, all 14 topics remain Draft, zero topics are Published and zero reviewer approval records exist. These checks verify storage consistency, not professional Sepedi certification.

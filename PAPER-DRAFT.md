# PAPER DRAFT 1 — cicada (JAMIA Open, Research and Applications)

Status 2026-12-14: first draft, written from the repository's own records.
Every number names where it came from in a bracketed note `[src: …]`; those
notes come out before submission. `[TO DO: …]` marks a gap not yet filled.
Nothing here is decided until Grey says so: title, authors, venue, framing.

---

**Title (working):** An open-source immunization forecasting engine that
implements both CDC and WHO schedules over FHIR, with its agreement against
CDC's published test cases reported case by case

**Authors:** J. Grey Faulkenberry, MD MPH [TO DO: co-authors, affiliations]

## Abstract

**Objective.** To build an immunization evaluation and forecasting engine
that follows the CDC Clinical Decision Support for Immunization (CDSi)
specification and the WHO Expanded Programme on Immunization schedule, takes
and returns FHIR R4, and to report how often it agrees with CDC's published
test cases and why it disagrees where it does.

**Materials and Methods.** The engine (cicada, Dart) is generated from CDC's
CDSi supporting data (version 4.66) and implements the CDSi logic
specification (version 4.6). Every decision-making function names the
specification rule it implements, checked automatically on every change. We
ran CDC's healthy childhood and adult test cases (version 4.47, 1,088 cases)
and underlying-conditions test cases (version 4.6, 337 cases). Each
disagreement was written up with CDC's row and the engine's answer and put to
an evidence review against current ACIP recommendations. To read real charts,
we mapped SNOMED CT and ICD-10-CM codes to CDSi's patient conditions; each
mapping not already given by CDC was reviewed the same way.

**Results.** The engine agreed with CDC on 1,087 of 1,088 healthy cases and
312 of 337 condition cases. [TO DO: the split of the 26 disagreements by
ruling.] The work found nine problems in CDC's supporting data and test
cases. The chart-code review covered 3,600 SNOMED CT codes (1,281 accepted)
and 7,748 ICD-10-CM code–condition pairs (1,157 accepted). [TO DO: NIST FITS
result once the evaluation matching question is settled.]

**Discussion.** Published forecasting engines describe their design but not
their agreement with CDC's test cases. Reporting each disagreement, with its
ruling, is possible, and it shows that the test cases lag the
recommendations.

**Conclusion.** [TO DO after results are final.]

## Background and significance

Immunization forecasting turns a patient's vaccine history into a list of
doses that count and doses that are due. In the United States the reference
logic is CDC's CDSi project: a logic specification, machine-readable
supporting data, and test cases. [cite CDSi 2016, PMID 27789956] Use of CDSi
resources rose from 47% to 78% of surveyed immunization programmes between
2015 and 2019. [cite Shrader 2020, PMID 32908644]

Several forecasters have been described. ICE, an open-source engine, was
published as a software description without accuracy figures; its authors
wrote that its effect on care could not be identified without further
research. [cite Arzt 2022, PMID 35036556] ICE has since passed the American
Immunization Registry Association's (AIRA) "Complete Validation" (announced
2026-07-29), an independent test against CDC's expected answers; that result
is announced, not published as a paper. [cite HLN announcement; AIRA M&I]
Other forecasters built into health records or registries — Texas Children's
Hospital [PMID 25320898], Regenstrief [PMID 20351952], Minnesota's registry
forecast shown in Epic [PMID 27252795, 28050128] — report use, not agreement
with test cases. Two groups wrote the 2022 CDC schedule as Clinical Quality
Language rules and tested them for syntax and logic on invented records, not
against CDC's cases. [PMID 40432049, 40502239] Generating test cases for
forecasters is itself old work. [Miller 1998, PMID 9628750]

AIRA's validation is run on state immunization registries, over HL7 version 2
messages, with 12 measures: evaluation status, earliest date and recommended
date, each for return at all and for agreement at child, adolescent and adult
ages, on routine age-based schedules only. [src: AIRA, "Clinical Decision
Support Validation Results – Complete Level, Q3 2026", Appendix B] Patients
with conditions, contraindications or evidence of immunity are outside it.

No published engine reports its agreement with CDC's test cases, explains each
disagreement, or covers the WHO schedule in the same engine. [search:
PubMed 2026-11-23 (11 queries) and 2026-12-14 (7 queries, 114 records)]

## Objective

[TO DO: one paragraph; mirrors the abstract.]

## Materials and methods

**Engine.** cicada is written in Dart. Its schedule logic is generated from
CDC's CDSi supporting data workbooks (version 4.66) rather than written by
hand, and the WHO schedule is generated from workbooks in the same layout.
[src: README; CLAUDE.md] Input is a FHIR R4 `Parameters` resource (or a
Bundle) holding the patient, immunizations, conditions, allergies,
observations and procedures; output is FHIR R4 `Parameters` with one
`ImmunizationEvaluation` per dose and antigen and one
`ImmunizationRecommendation` per vaccine group, following the HL7
Immunization Decision Support Forecast guide (ImmDS). [src: README]

**Tying code to specification.** Each function that makes a clinical decision
names the CDSi rule it implements (for example `CONDSKIP-1`). A check on
every change refuses a decision-making function with no rule named. Where no
rule supported a behaviour, the behaviour was removed even when a test case
then failed. [src: `tool_check_spec_citations.py`; spec audit, 62 of 62
functions] One case, 2016-UC-0198, fails for this reason.

**Test cases.** CDC healthy childhood and adult cases, version 4.47 (1,088
cases); CDC underlying-conditions cases, version 4.6 (337 cases). The
conditions workbook also carries 439 empty rows, which earlier versions of our
harness counted as passes; both suites now refuse any case without
expectations. [src: README] [TO DO: what counts as agreement — every expected
evaluation and forecast field, or which fields.]

**Disagreements.** Each disagreeing case was printed with every populated
column of CDC's row and the engine's answer [src: CDSI-DISPUTED-CASES.md] and
put to an evidence review (OpenEvidence) against current ACIP
recommendations. Where the review ruled against the engine, the engine was
changed. Where it ruled for the engine, the test suite asserts the ruled
answer. [src: CDSI-OE-ADJUDICATED.md; test/rulings.dart, 26 cases] [TO DO:
name the review tool's limits and say who checked the rulings.]

**Reading charts.** CDSi describes patient conditions (for example
"chronic heart disease") as its own observation codes. CDC supplies SNOMED CT
and other codes for some. We built a map from chart codes to these
conditions: ICD-10-CM codes through NLM's SNOMED CT to ICD-10-CM map, and
SNOMED CT subtypes of CDC's codes. Every derived pair was reviewed against
ACIP's wording for that condition and accepted or rejected. [src:
CROSSWALK-REVIEW.tsv, SNOMED-SUBTYPE-REVIEW.tsv] Allergy records are read for
severity: a condition that ACIP limits to a severe allergic reaction is met
only by a record showing one. [src: CLAUDE.md allergy ruling; PRs #39, #40]

**External test.** NIST's Forecasting for Immunization Test Suite (FITS) was
run against the engine's FHIR endpoint. [TO DO]

## Results

**CDC test cases** (supporting data 4.66, re-run 2026-12-14 on commit
5766f91c):

| Suite | Cases | Agree | Disagree |
| --- | --- | --- | --- |
| Healthy childhood and adult (v4.47) | 1,088 | 1,087 | 1 |
| Underlying conditions (v4.6) | 337 | 312 | 25 |

[TO DO: table of the 26 by outcome — ruled for cicada against a stale CDC
row; CDC data defect; ruled against cicada and engine changed; no
specification rule. Source: CDSI-OE-ADJUDICATED.md, CDSI-DISPUTED-CASES.md.]

**Problems found in CDC's materials** [TO DO: date sent to CDC]: nine,
including a condition defined but used by no series, a meningococcal series
with no maximum start age, a SNOMED CT code with an extra leading digit, and
nineteen inactive SNOMED CT concepts in the supporting data. The
underlying-conditions test cases (version 4.6) predate the supporting data
(4.66). [src: CDC-REPORT.md, findings 1–9]

**Chart codes.**

| Review | Pairs | Accepted | Review changed the first-pass answer |
| --- | --- | --- | --- |
| SNOMED CT subtypes of CDC codes (11 conditions) | 3,600 | 1,281 | 223 (168 no→yes, 55 yes→no) |
| ICD-10-CM (4,911 codes, 159 conditions) | 7,748 | 1,157 | 327 (324 yes→no, 3 no→yes), plus 91 added by policy |

[src: computed 2026-12-14 from the two review sheets]

**A silent error, found and fixed.** An earlier version forecast RSV
vaccination at birth plus 75 years for some patients. The engine did not read
one field of the supporting data (`minAgeToStart`). No error was raised.
Reading the field removed those forecasts (fixed 2026-08-18). [src:
cicada-rsv-forecast-bug record; PUBLICATION-CANDIDATES.md] [TO DO: how many
cases it affected.]

**Speed.** Median 5 ms per patient. [src: tool/bench_forecast.dart,
2026-12-12] [TO DO: name the machine.]

**FITS.** [TO DO]

**WHO schedule.** 22 WHO antigens. There is no WHO test suite to report
against. [TO DO: say how WHO logic was checked.]

## Discussion

[TO DO. Points to make:
- Reporting agreement case by case is cheap once the cases are machine-read.
- The test cases lag the recommendations (seasons, versions). A forecaster
  tuned to pass every case would be tuned to old guidance.
- The RSV error: forecasting errors made by software are silent and invisible
  to reporting systems built for human vaccination errors (VAERS
  "inappropriate schedule", Hibbs 2015; Morse-Brady 2020; Rees 2015).
- Real charts don't carry CDSi's condition codes; the chart-code map is a
  large part of using any CDSi engine on real records, and CDC's own codes
  are both incomplete and, for allergy, broader than ACIP's wording.
- Limits: our own test runs, not an independent test; the evidence review is
  a tool, not a panel; no patient outcomes; no HL7 version 2 interface, so
  AIRA's test cannot be run as AIRA runs it.]

## Conclusion

[TO DO]

## Data and code availability

[TO DO: the repository is private today. A journal will expect code
access. Grey decides.]

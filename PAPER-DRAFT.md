# PAPER DRAFT 1 — cicada (venue not decided; drafted to JAMIA Open, Research and Applications)

Status 2026-12-14: first draft, written from the repository's own records.
Every number names where it came from in a bracketed note `[src: …]`; those
notes come out before submission. `[TO DO: …]` marks a gap not yet filled.
Nothing here is decided until Grey says so: title, authors, venue, framing.

OpenEvidence 2026-12-21 (journal question; Grey asked, answer recorded here, question
file deleted): best fit JAMIA Open, Research and Applications; reach JAMIA; backups
JMIR Medical Informatics, Online Journal of Public Health Informatics. Its reviewer-risk
list, each a [TO DO] until done:
- Done 2026-12-30: the nearest work is cited in Background (PMID 40432049, 25320898,
  33588216; each abstract read on PubMed that day); Methods, the abstract and the
  Discussion say the CDC-case figures are conformance, not independent validation; the
  Discussion places the work at ELICIT's step 4.
- [TO DO: AI-use statement: each ruling checked by the author against the primary ACIP
  source, with the date of the recommendations used.]
- [TO DO: expect 3,000-3,500 words; the full mapping and all 35 rulings as supplementary
  data; the nine CDC problems as a table reviewers can check row by row, with CDC's
  response to each.]
- [TO DO: a second clinician independently reviews a random sample of the code mappings
  and all 35 rulings, with agreement reported. Needs a person Grey names.]

---

**Title (working):** An open-source immunization forecasting engine that
implements both CDC and WHO schedules over FHIR, with its agreement against
CDC's published test cases reported case by case

**Author:** J. Grey Faulkenberry, MD MPH, Department of Hematology and Medical Oncology, Emory University School of Medicine, Atlanta, Georgia, USA (sole author)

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
disagreement was written up with CDC's row and the engine's answer; 23 of the
35 were put to an evidence review against current ACIP recommendations. To
read real charts, we mapped SNOMED CT and ICD-10-CM codes to CDSi's patient
conditions. Every SNOMED CT pair and 19,154 of the 25,185 ICD-10-CM pairs
had the evidence review; the other 6,031 ICD-10-CM pairs, codes that only share
a three-character category with an accepted code and plainly do not name the
condition, were turned down by one reviewer.

**Results.** The engine agreed with CDC on 1,087 of 1,088 healthy cases and
303 of 337 condition cases. Three of the 35 disagreements, and three errors in
the engine itself, were found only when the test began to read the dose
evaluations the engine reports instead of its working state. The engine was built against these cases, so
the figures show conformance, not independent validation. In 22 of the 35 disagreements the CDC case does
not fit current guidance, CDC's own data or CDSi's own rules (8 expect a
schedule ACIP and the data no longer have, 7 a value the data or rules do not
give, 4 an RSV season the data no longer carries, 2 test an observation CDC
took out of use, 1 expects a reason the data cannot produce); in 2 the case's
name and dates describe different patients; in 2 CDC's data has a defect,
which the engine follows to a clinically wrong answer. The work reported nine problems in CDC's supporting data and test
cases to CDC; CDC accepted or is examining eight, and one was our error. The chart-code review covered 3,600 SNOMED CT code–condition pairs (1,281 accepted)
and 25,185 ICD-10-CM code–condition pairs (9,783 accepted). NIST's
Forecasting for Immunization Test Suite (FITS) found no error in 1,150 test
cases. An error, in FITS, is an earliest date, recommended date, series status
or dose evaluation that differs from the expected one; its FHIR connector
could compare no dose evaluation and only 326 of 1,150 series statuses. FITS is not independent of CDC's cases: in an earlier run whose
requests were kept, 1,064 of its 1,126 cases were CDC's healthy cases.

**Discussion.** Published forecasting engines describe their design but not
their agreement with CDC's test cases. Reporting each disagreement, with its
ruling, is possible. In the underlying-conditions suite it shows test cases
written against older supporting data.

**Conclusion.** An open-source engine can follow CDSi rule by rule, read
FHIR, and account for every case where it differs from
CDC's expected answer. This is technical verification by the developer. It
is not an independent test, and it shows nothing about effect on care; AIRA's
graded test and a side-by-side run against a registry forecaster come next.

## Background and significance

Immunization forecasting turns a patient's vaccine history into a list of
doses that count and doses that are due. In the United States the reference
logic is CDC's CDSi project: a logic specification, machine-readable
supporting data, and test cases. [cite CDSi 2016, PMID 27789956] Among surveyed
registry programmes, registry vendors and health record vendors, use of at
least one CDSi resource rose from 47% to 78% between 2015 and 2019. [cite Shrader 2020, PMID 32908644]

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
with test cases. One group wrote the 2022 CDC schedule as Clinical Quality
Language rules and tested them for syntax and logic on hypothetical FHIR
records, not against CDC's cases [PMID 40432049]; the same group reported
deploying a module in OpenMRS and OpenEMR [PMID 40502239]. Generating test cases for
forecasters is itself old work. [Miller 1998, PMID 9628750]

AIRA's Measurement and Improvement initiative, begun in 2015, is a
voluntary, third-party test of registries' pre-production systems with
AIRA's own tool (AART); clinical decision support is one of its content
areas, and 50 of 58 targeted registry programmes took part by spring 2020.
[cite Abbott 2021, PMID 33588216] Its validation is run on immunization information systems (states,
territories and some cities), through the registry's HL7 interface, with 12
measures: evaluation status, earliest date and recommended date, each for
being returned at all and for agreement with CDC's expected value at child,
adolescent and adult ages, for routine age-based recommendations. [src: AIRA,
"Clinical Decision Support Validation Results – Complete Level, Q3 2026",
footnote 2 and Appendix B] AIRA confirmed (2026-12-22) that a forecaster
that is not itself a registry can be measured, through its Product Testing and
Validation program, but its test tool (AART) speaks only HL7 version 2, not
FHIR; its Immunization Integration Program tests EHR interfaces, not
forecasters, and is on hold. [src: AIRA technical analyst,
email 2026-12-22] The engine therefore now also answers HL7 version 2 (see
Methods). A request to AIRA asks what Product Testing needs (registration,
whether AART can reach a public endpoint, sample messages, cost and time).
[TO DO: date sent, AIRA's answer.] [TO DO: confirm whether risk-based recommendations are
excluded; the report says only "routine age-based".]

No published engine reports its agreement with CDC's test cases, explains each
disagreement, or covers the WHO schedule in the same engine. [search:
PubMed 2026-11-23 (11 queries; no record on disk) and 2026-12-14 (6 topic
queries plus 2 known-positive probes, 114 records)]

## Objective

To build an immunization evaluation and forecasting engine that follows
CDC's CDSi specification and the WHO schedule, takes and returns FHIR R4,
and reads the codes real charts carry; and to report its
agreement with every CDC test case, with the reason for each disagreement.

## Materials and methods

**Engine.** cicada is written in Dart. Its schedule logic is generated from
CDC's CDSi supporting data workbooks (version 4.66) rather than written by
hand, and the WHO schedule is generated from workbooks in the same layout.
[src: README; CLAUDE.md]

**Which recommendations.** Supporting data 4.66 is dated 9 October 2026. It
keeps hepatitis B, rotavirus, hepatitis A, meningococcal ACWY and influenza
routine for children; COVID-19 is shared clinical decision-making under 18.
That is the schedule in force while CDC's January 2026 revision of the
childhood schedule is stayed (American Academy of Pediatrics v. Kennedy,
District of Massachusetts, March 2026; the government appealed on 29 April
2026). [src: Version_4.66-508/Release Notes.docx; categories read from
cicada/lib/generated_files/{hepb,rotavirus,hepa,meningococcal,influenza,covid_19}.dart
2026-12-21; APHA news release "Federal Judge Blocks Immunization Schedule
Changes, Stays ACIP Member Appointments"; Congressional Research Service
R48982 "The 2026 Childhood Immunization Schedule"] [TO DO: name the MMWR
report and date behind each of the 26 rulings, and recheck the appeal's
status before submission.] Input is a FHIR R4 `Parameters` resource (or a
Bundle) holding the patient, immunizations, conditions, allergies,
observations and procedures; output is FHIR R4 `Parameters` with one
`ImmunizationEvaluation` per dose and antigen and one
`ImmunizationRecommendation` per patient, holding one recommendation entry per
vaccine-group forecast, following the HL7
Immunization Decision Support Forecast guide (ImmDS). [src: README]

**Tying code to specification.** Each function that makes a clinical decision
names the CDSi rule it implements (for example `CONDSKIP-1`). A check on
every change refuses a decision-making function with no rule named. Five
behaviours with no supporting rule are on record. Two were found first and
led to an audit of all 62 decision-making functions. One (preferring the risk series whose indication begins
latest in life) was removed, and the one case it had been written for,
2016-UC-0198, now disagrees with CDC. One (dating a conditional skip by the
dose that completed the other series) was removed, two cases then failed, the
evidence review found the dated reading clinically right, and it was put back
as a labelled deviation. The audit found two more, both removed with no case
depending on them: the engine chose one forecast for a vaccine group that has
a standard and a risk series group (it now gives both), and it never skipped
a recurring dose. The fifth (a dose recorded before birth is withheld) came
from a later evidence-review question and was kept as a labelled deviation.
Other departures from CDSi are labelled in the code, each naming its ruling:
a recorded sex does not exclude a pregnant patient from Tdap, a "complete for
the season" reason, pregnancy end dates and dating, recalled and partial
doses, the HIV hold, the undated transplant, and medication records asserting
no allergy. [src: `tool_check_spec_citations.py`; spec audit record (commits
8a8475e9, 842f89ad, 64bd94f5, 7523461c, 041eaca4); CDSI-OE-ADJUDICATED.md
§§13, 15, 17; `grep -rn "DELIBERATE DEVIATION" cicada/lib`, 2026-12-30]

**Test cases.** CDC healthy childhood and adult cases, version 4.47 (1,088
cases); CDC underlying-conditions cases, version 4.6 (337 cases). The
conditions workbook also carries 439 empty rows, which earlier versions of our
harness counted as passes; both suites now refuse any case without
expectations. [src: README] A case agrees when every value CDC's row states
is the engine's. For each dose with an expected evaluation: the status, and
CDC's evaluation reason, where the row gives one, among the engine's reasons
for that dose. A dose is compared through the evaluations the engine reports
for it: those of the patient series each vaccine group forecast was made from
(the best patient series of Table 8-14, by rule FORECASTVG-1), for the
antigens of the row's vaccine group and of the row's series type where it
names one. One such evaluation must carry CDC's status, and CDC's reason
among its reasons (a dose has one status for each best patient series; CDC's
row holds one). A test reads the serialized FHIR reply against the same
list for all 1,425 cases.

Until 2026-12-30 the comparison was looser, and what it hid is a result of
this work. It held when any one series of any antigen the dose's vaccine
carries gave the expected status. Of the 2,969 expected doses, 2,931 had the
expected status in every antigen of the row's vaccine group that evaluated
them, 27 (23 healthy cases) were another vaccine the row names, such as the
varicella dose in an MMR live-virus case, and 11 (8 condition cases, all
among the 26 then recorded) disagreed. But the FHIR reply did not send what
the test read. It sent one evaluation per dose and disease, taken from the
first series of the first series group, and for 217 of the 2,931 doses (41 in
27 healthy cases, 176 in 94 condition cases) that status was not CDC's, while
another series of the same antigen held the expected one (in 120 the reply
said extraneous, in 97 not valid). An adult's pneumococcal dose, valid in the
adult series, was reported "not valid, too old" from the childhood series.
The forecasts were not affected: in 115 of those 121 cases the forecast
agreed with CDC, and the other 6 were already recorded disagreements. The
reply had been written the day after the engine's best-series step, did not
receive that step's answer, and chose a series for itself; the chart page and
the app copied it. No test read the reply's evaluations, and neither FITS nor
AIRA's connector compares evaluations with CDC's.

Making the test read the reported evaluations exposed three errors in the
engine and three more disagreements. First, the engine had read CDSi's
Equivalent Series Groups value as a label, two series groups being equivalent
when their series carried the same value. CDC's glossary ("a series group
which provides protection equivalent to an antigen series"), the workbook
column heading ("Series Groups") and the change history ("Completion of a
risk series negates the need for completion of this series", Polio, 4.65)
show the value names the equivalent group, one way and per series; an
independent blind reading of the specification and workbooks reached the same
answer. Under the label reading no standard and risk series group was
equivalent in any of the 11 antigens that carry the field (15 of 17 group
pairs read the other way), so rule 3 of Table 8-14 never dropped a standard
series for a risk one, and 202 of the 337 condition cases held two forecasts
for one vaccine group. Corrected (measured before the third correction
below), 91 did: 237 standard forecasts went. In none
was the standard dose due at the assessment date while the remaining risk
dose was not; in 25 the standard dates were earlier than the risk forecast's
(23 already past at assessment, 2 in the future: 2018-UC-0002 meningococcal
and 2016-UC-0043 hepatitis B, each by about a year), in 9 the risk forecast
has no date (8 complete, 1 on hold), and 1 is contraindicated either way. One
comparison with CDC changed
(2016-UC-0153, a dose number, inside its recorded disagreement). The logic specification does not say how the value is to be read.
Second, a dose that failed the age or interval check left evaluation before
the vaccine conflict step, against the specification's process model (Figure
6-1), so its live virus conflict was never recorded; one healthy case had
passed on another antigen's reason. Third, the engine dropped every series
that was Aged Out or Not Recommended before applying Table 8-14, and blended
the remaining best series of one series type into a single forecast using
the status table for multiple-antigen vaccine groups (Table 9-4). Neither
step is in the specification. Table 8-14 has no exception for those
statuses, and CDC's supporting data says that the best patient series include
"the routine age-based adult series for a pediatric patient" and lists Aged
Out and Not Recommended among the statuses of a best patient series [src:
"Vaccine Recommendation Category Determination.docx", supporting data
4.66-508, read 2026-12-30]. The specification's domain rules give a
single-antigen vaccine group forecast exactly one series group and one
patient series forecast (DEFFORECAST-012, DEFFORECAST-016), while its Chapter
9 introduction speaks of blending; blending by Table 9-4 turned an infant's
pneumococcal forecast Not Recommended, which the dropped step had hidden. The
cost was in the evaluations: an adult's valid childhood pneumococcal dose was
reported only from the adult series, as too young. The engine now gives each
best patient series its own forecast and reports each dose under each of
them, so every one of the 1,088 healthy cases and 324 of the 337 condition
cases has a vaccine group with more than one forecast, and for 166 doses in
82 healthy cases CDC's status is reported from one best series and another
status from a second. One departure from Table 8-14 remains and is stated:
a risk series that is itself Not Recommended or Aged Out does not remove the
routine series of an equivalent group. With all three corrected, no reported
series of the row's series type carries CDC's status for 17 of the 2,969
doses, in 13 cases, each a recorded disagreement. In 9 the status is CDC's
and only the series type is not the one CDC's row names; in 1 (2016-UC-0133)
the adult risk series reports CDC's status and the standard series another;
in 4 the status differs (2016-UC-0060, two doses, by the undated-transplant
ruling; 2016-UC-0153 and 2020-UC-0003, one each); and 3 are the
orthopoxvirus doses of 2022-UC-0030 and -0031, which no series evaluates
since CDC removed the observation. A dose passes when one reported series of
the row's series type carries CDC's status, and a forecast row when one of
the vaccine group's forecasts matches it in every field compared. The
harness also counts a dose whose own status and reasons contradict each
other as a disagreement. For each expected forecast: series status,
dose number (unless blank or "-"), and the earliest, recommended and past-due
dates where the row gives them, to the day. The latest date is not compared.
CDC's row states one forecast for a vaccine group; where the engine gives a
group several, the row is met when one of them matches it, and when none does
the test harness, not the engine, picks the one whose differences are
reported. The engine was built and corrected against these same
cases, so agreement is conformance to CDC's expected answers, not an
independent validation. [src: cicada/test/cdc_suite.dart `cdcMismatches`;
cicada/test/cdc_row_collapse.dart; antigen counts from
cicada/lib/generated_files/test_doses.dart and test_condition_doses.dart,
2026-12-30; cicada/tool/dose_match_census.dart, output in
cicada_generator/results/dose_match_census.txt and .tsv, 2026-12-30 (its
"reported" rows are the old pick, its "now-reported" and "now-differs" rows
the new: healthy 2,291 all, 166 some; condition 495 all, 16 absent, 1 none);
cicada/tool/multi_forecast_census.dart, output in
cicada_generator/results/multi_forecast_census.tsv, 2026-12-30; with
inside and outside the group swapped as a control the tool reports 97 doses
passing outside only or split; four of the 217 were confirmed
in the old reply itself (2022-0003, 2016-UC-0042, 2016-UC-0063, 2016-UC-0108);
cicada/lib/forecast/reported_evaluations.dart;
cicada/test/reply_reports_best_series_test.dart and
no_series_pick_outside_engine_test.dart; cicada/tool/equivalent_groups_census.dart
and multi_forecast_census.dart, 2026-12-30; CDC-REPORT.md findings 17 and 18]

**Disagreements.** Each disagreeing case was printed with every populated
column of CDC's row and the engine's answer [src: CDSI-DISPUTED-CASES.md], and
23 of the 35 were put to an evidence review (OpenEvidence) against current ACIP
recommendations. 20 of the 35 rulings cite that review (2016-UC-0060 for
its undated transplant only; reading its name against its dates is our own
classification), four RSV cases (2023-UC-0047, -0048, -0050,
-0051) on the season mismatch in CDC-REPORT.md finding 5, and two
orthopoxvirus cases (2022-UC-0030, -0031) on CDC's reply that the case is out
of date. Where the review
ruled against the engine, the engine was changed, except in two cases:
2016-UC-0153, where the engine stays with the CDSi specification, and
2016-UC-0198, where the change had no specification rule and was removed. In
every case the test suite asserts the ruled answer. [src:
CDSI-OE-ADJUDICATED.md §§6, 11; test/rulings.dart, 35 cases] [TO DO:
name the review tool's limits and say who checked the rulings.]

**Reading charts.** CDSi describes patient conditions (for example
"chronic heart disease") as its own observation codes. CDC supplies SNOMED CT
and other codes for some. We built a map from chart codes to these
conditions: ICD-10-CM codes through NLM's SNOMED CT to ICD-10-CM map, the
1,450 billable ICD-10-CM codes that map never reaches but that sit beside a
mapped code, and SNOMED CT subtypes of CDC's codes. Every pair, 3,600 SNOMED
CT and 19,154 of 25,185 ICD-10-CM, had the evidence review, including 2,561
ICD-10-CM pairs that had counted with no review because every SNOMED CT
concept NLM maps to the code is the condition; the review turned down some
of those too (for example H54.8 legal blindness under HIV). The ICD-10-CM
pairs also include every code on an NLM Value Set Authority Center list named
for the condition, every billable sibling or same-category neighbour of an
accepted code (8,804 pairs), and the 71 of the 190 codes ICD-10-CM FY2027 added that sit beside an accepted
code (84 pairs). Same-category
neighbours that plainly do not name the condition (6,031) were turned down by
one reviewer (Claude) and not sent to the evidence review; an earlier sample of
the evidence review found yeses among same-category codes 30% of the time and
among neither siblings nor same-category codes 3%. Because the
answers came from many separate conversations, we then compared codes that
differ only by site, side, trimester or subtype under each condition; in two
rounds, 23 such families had been answered both ways, and the evidence review
gave each one answer (75 pairs changed). [src: CROSSWALK-REVIEW.tsv "decided by", "why it is here";
SNOMED-SUBTYPE-REVIEW.tsv] Allergy records are read for
severity: a condition that ACIP limits to a severe allergic reaction is met
by a record showing anaphylaxis or an equivalent reaction, a reaction marked
severe, or criticality high (not enough for an aminoglycoside class record). [src: CLAUDE.md allergy ruling; PRs #39, #40]

**FITS, run by an outside party.** NIST's Forecasting for Immunization Test Suite (FITS),
now hosted by Prometheus Computing (tools.valitheus.com/fits, version 1.4.7),
sent each of its 1,150 test cases to the engine's FHIR endpoint
(`$immds-forecast`) on 2026-12-20. FITS grades each forecast value (dose
number, earliest, recommended, past-due and latest dates, series status) and
each dose evaluation as correct, error, warning or incomplete. It compares
only the vaccines a case states an expected forecast or evaluation for, and
only the values that case states. When several forecasts in the reply fit the
expected vaccine or its vaccine group, FITS grades the one whose earliest and
recommended dates are nearest the expected ones. A value is correct when it
equals the expected one (dates to the day; dose numbers "0" and "-" count as
the same). A value that differs is an error if it is an earliest date,
recommended date, series status or dose evaluation, and a warning if it is a
dose number, past-due date or latest date. A value is incomplete when FITS has
nothing to compare: no matching forecast or evaluation, the value absent, or a
value FITS's FHIR R4 connector does not read. A test case has errors when at
least one of its values is an error; warnings and incompletes do not count
against it, and a case in which nothing was compared counts as correct. So "0
errors" says that no compared earliest date, recommended date, series status
or evaluation differed; it says nothing about a value FITS left incomplete,
and a warning is a real difference.

The connector reads series status from the first coding of `forecastStatus`
and keeps it only if the code is one of fifteen texts ("complete", "not
complete", "aged out", "immune", "due", "overdue" and others). The ImmDS
ForecastStatus code system has seven codes (complete, notComplete,
notRecommended, immune, contraindicated, agedOut, conditional); FITS's list
holds three of them (complete, immune, contraindicated). The engine sends the
ImmDS code first, so FITS drops the series status whenever the engine answers
notComplete, agedOut, notRecommended or conditional, and grades it incomplete.
FITS can therefore find a series-status error only where the engine answers
complete, immune or contraindicated. For evaluations, the connector's code
that reads the vaccine of an evaluation is commented out, and FITS matches an
evaluation to the expected one by vaccine, so no evaluation from a FHIR R4
reply is compared. [src: FITS Aggregate Analysis, 2026-12-20;
NIST-FITS-POST.txt; FITS source, github.com/usnistgov/cds-base:
DefaultValidationConfig.java, ValidationServiceImpl.java,
SimpleAggregateReportService.java, ReportExportService.java,
SimpleMatchCandidateSelector.java, ConfigurableVaccineMatcher.java,
gov/nist/fhir/client/ir/TranslationUtils.java, read at commit 3ba302ce
(2026-10-26, version 1.1.2.3-SNAPSHOT); github.com/usnistgov/fits-webapp
commit 4ed34a0b is version 1.4.7 and names cds-base 1.1.2, which is commit
b42790f7 (2026-09-09); GitHub's comparison of the two cds-base commits lists
none of those files as changed. ImmDS codes: hl7.fhir.us.immds 1.0.0,
CodeSystem-ForecastStatus.json. The hosted build was not inspected. The
eleven reports kept from 2026-11-02 (ten cases; one was downloaded twice) fit
the source where they show a rule: 2 errors, one earliest and one recommended
date; 6 warnings, 2 dose numbers and 4 past-due dates; 16 incomplete values
shown (2 dose numbers, 14 evaluations), none with an actual value. Their
summaries count 11 more forecast values than the reports show, 9 incomplete
and 2 correct, one per report: the export leaves series status out. The 2
correct are the two series-complete cases. No kept report shows a differing
latest date, series status or evaluation, so those three rules rest on the
source alone.]
CDC's healthy-case workbook is itself an export from FITS (its sheet is named
"FITS Exported TestCases"), so we counted how many FITS cases are CDC's. FITS
sends no case name, so we compared inputs. Each request was reduced to sex,
days from birth to assessment, and each dose as days before assessment with
its CVX and MVX codes. A request and a CDC case match when these agree to
within 3 days on each date: FITS and CDC each write a case's dates afresh from
their own start date, and the two differ by up to 3 days and never more (the
pairing is the same with 10 days allowed; cause not measured, probably month
lengths). Because a 3-day allowance cannot tell CDC's one-day boundary cases
apart, the count is the longest one-to-one pairing that keeps both FITS's
sending order and CDC's workbook order. This was run on the last FITS run whose
requests were kept (2026-11-02, 1,126 requests); the 2026-12-20 requests were
not kept. [src: cicada_generator/tool/fits_cdc_overlap.py,
run_fits_cdc_overlap.sh; archive on branch fits-2026-11-02]

**HL7 version 2.** Registries and AIRA's test tool exchange immunization
messages in HL7 version 2.5.1 under CDC's implementation guide (release 1.5):
a vaccination update (VXU), a forecast query (QBP, profile Z44) and a reply
with evaluations and forecast (RSP, profile Z42), over CDC's SOAP web service.
A separate package reads each message into the same FHIR input, runs the same
engine and writes the reply. Two checks: every CDC case was sent both ways and
the forecasts compared (proof 1), and AIRA's own open-source forecast
connector (VaccineForecastConnector, ForecastConnector 3.21.4) sent every case and read the replies (proof 2).
The connector sends doses only, so the 337 condition cases went through it on
their doses alone. The connector stamps each query with today's date, so each
case's dates were moved by the days between its assessment date and the run;
that changes a whole-month age in 154 cases, which does not affect the
comparison, since both answers come from the same shifted dates. [src: V2-PLAN.md steps 3
and 4; cicada_v2/tool/run_aira_proof.sh; github.com/immregistries/
VaccineForecastConnector commit ff8008ba]

## Results

**CDC test cases** (supporting data 4.66, re-run 2026-12-28 on commit
50835e5f):

| Suite | Cases | Agree | Disagree |
| --- | --- | --- | --- |
| Healthy childhood and adult (v4.47) | 1,088 | 1,087 | 1 |
| Underlying conditions (v4.6) | 337 | 303 | 34 |

Nine of the 34 are not in the table below or in any count of "the 26" in this
paper. Three were found on 2026-12-30: 2016-UC-0077, 2016-UC-0084 and
2016-UC-0133. Each dose row names a series type that Table 8-14 does not
select; in two the dose status and forecast agree with CDC, and in
2016-UC-0133 CDC expects a fifth polio dose valid in a standard series that
is complete at four. They are asked of CDC as finding 18 (not yet sent) and
were not put to the evidence review. Six came on 2026-12-31 (2016-UC-0058,
-0093, -0094, -0132, -0166, -0167), when we removed an engine step that no
specification rule states: CDC numbers the next dose by earlier doses that do not
count in the series being forecast. Status and dates agree. They are finding 21 (not yet sent) and
were not put to the evidence review.

The other 26 disagreements, by outcome:

| Outcome | Cases | Reported to CDC | CDC's reply |
| --- | --- | --- | --- |
| The case expects a schedule that current ACIP recommendations and CDC's data do not have | 8 | finding 5; 2016-UC-0165 not yet | is updating these cases and will compare |
| The case expects a value CDC's data or CDSi's own rules do not give | 7 | finding 5 | the same |
| The case expects an RSV season the data no longer carries | 4 | finding 5; one also finding 6 | the same; agrees on finding 6 |
| The case's name and its dates describe different patients | 2 | finding 5; 2016-UC-0060 not yet (finding 16) | the same |
| CDC took the observation the case tests out of use | 2 | finding 1, as a data defect | removed on purpose; the cases will be updated or removed |
| The case expects an evaluation reason the data cannot produce (2018-0022) | 1 | finding 4 | will make "the necessary adjustment"; logic specification 5.0 will give CDC's reason, "inadvertent administration", for a product given outside its age range |
| CDC's data has a defect; the engine follows the data and its answer is clinically wrong | 2 | findings 2 and 3 | a known issue; under investigation |

Finding 5 was sent as "cases older than the supporting data". Sorted case by
case, that describes the first and third rows; the second and fourth are
cases that do not fit the data or their own dates, with nothing on file to
show the data changed under them.

The project's record of the outside evidence review (OpenEvidence) holds a
verdict for 22 of the 26. For 18 it sided with the engine: the 8 in the first
row, the 7 in the second, 2016-UC-0057, 2018-0022 and 2023-UC-0047. Three of
those 18 (2016-UC-0032, 2016-UC-0203, 2025-UC-0010) were in the table put to
it but not in the question asked. For 2 it found the engine wrong (the two
data defects; for 2016-UC-0153 it put the right date earlier than CDC's
too). For the 2 orthopoxvirus cases it found that the recommendation the
cases test still stood, which sides with the cases; CDC's reply says the
observation was removed on purpose. The other three RSV cases were not
put to it. 2016-UC-0060 sends a stem cell transplant with no transplant
date. The specification's default for a missing date (01/01/1900) counts
every earlier dose toward the post-transplant series; the review ruled on
2026-12-29 that an undated transplant validates no dose, and the engine now
follows the review there, a stated departure from the specification
[src: CDC-REPORT.md finding 16, not yet sent]. The
review's answers for sections 1-12 were not kept, only the verdicts. Cases where the engine was found wrong and then changed now agree
with CDC and are not among the 26. [src: RULINGS-SUMMARY.md, one row per
case, written by cicada_generator/tool/rulings_summary.py from
cicada/test/rulings.dart, CDSI-DISPUTED-CASES.md and CDC's reply;
CDSI-OE-ADJUDICATED.md sections 1-12; the questions as put, CDSI-OE-QUERIES.md
at commit 4d261f20]

**Problems reported to CDC** (sent 2026-12-20; CDC replied by 2026-12-28).
Nine reported. CDC agreed with or will act on six: a meningococcal infant
series with no maximum start age (a known issue, for a future release), a test
case expecting an evaluation reason the data cannot produce, a case sending an observation no RSV series
can use for that child (already fixed internally), Tdap in pregnancy also
gated on recorded sex, a SNOMED CT code with an extra leading digit, and
nineteen inactive SNOMED CT concepts. For one, the underlying-conditions test
cases (version 4.6) predating the supporting data (4.66), CDC is updating the
cases and will compare our analysis with that work. One is under
investigation (a pneumococcal age floor that also stops a continuing series).
One was our error: an orthopoxvirus observation for health care personnel
caring for infected patients, used by no series, was removed on purpose ("a
change in the recommendation language"); ACIP 2023 moved that group from
shared decision-making to case by case after a site-specific biosafety risk
assessment (MMWR 2025;74(22)). [src: CDC-REPORT.md findings 1-9;
cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md]
[TO DO: findings 10-14, sent when?]

**Chart codes.**

| Review | Pairs | Accepted | Review changed the first-pass answer |
| --- | --- | --- | --- |
| SNOMED CT subtypes of CDC codes (11 conditions) | 3,600 | 1,281 | 223 (168 no→yes, 55 yes→no) |
| ICD-10-CM (12,812 codes, 162 conditions) | 25,185 | 9,783 | 1,522 of 18,984 (1,355 yes→no, 167 no→yes), plus 170 added by policy; 6,031 turned down by one reviewer |

[src: cicada_generator/tool/paper_counts.py, run 2026-12-20; output in
cicada_generator/results/paper_counts.txt]

**A silent error, found and fixed.** An earlier version did not read one
field of the supporting data, the minimum age to start a series
(`minAgeToStart`). A series meant for older adults was then open to anyone,
and "RSV 75 years+ 1-dose series" forecast RSV vaccination at the birth date
plus 75 years. No error was raised. The logic specification (version 4.6)
defines the field in its glossary and has no rule that uses it, while the
supporting data sets it on 70 of 150 series (61 risk, 8 standard, 1
evaluation only), so an engine built rule by rule from the specification
never reads it. [src: logic-spec-acip-rec-4.6.txt, searched whole for "to
start"; count from cicada/lib/generated_files; CDC-REPORT.md finding 15] We ran the engine one commit before the
fix and at the fix (2026-08-18) over the 1,350 CDC cases held that day (1,013
healthy, version 4.45; 337 underlying-conditions, version 4.6); nothing else
differed between the two runs. The forecast for at least one vaccine group
changed in 951 cases (679 healthy, 272 conditions). In 944 (678 healthy, 266
conditions) an RSV forecast dated at the birth date plus 75 years, 25 to 75
years after the assessment date, was removed; those patients were all under
50, 705 under 18 and 248 under 2. Each CDC case states an expected forecast
for one vaccine group, and in 940 of the 944 that group was not RSV, so no
test could see the error. The fix as first written also removed, in 502
cases, a pneumococcal forecast dated at the birth date plus 50 years
(patients aged 5 to 49); whether those forecasts were wrong was not measured,
and one was the answer CDC expects. In 933 of the 951 changed cases every
changed forecast lay in a group the case does not state.
Of the 18 that could be seen, 4 disagreed with CDC before the fix and still
did after it (three children under 2 for whom CDC expects RSV in the 2023
season, and an 8-month-old CDC expects "aged out"). The other 14 agreed with
CDC before the fix and disagreed after it (11 HPV, 1 hepatitis B, 1
pneumococcal, 1 RSV), so cases agreeing with CDC on the forecast went from
1,324 to 1,310 at the fix. All 14 are in the current healthy cases (version
4.47), and the current version agrees with CDC's current rows for them. [src:
cicada_generator/tool/run_min_age_to_start_ab.sh; output in
cicada_generator/results/min_age_to_start_ab.txt, each changed forecast in
min_age_to_start_ab.tsv; the 14 today: tool_check_all.sh, 2026-12-28, commit
eebd6252, none of them in test/rulings.dart]

**Speed.** Median 5.4 ms per CDC healthy test case, JSON in to JSON out,
in one process with no network (95th percentile 9.1 ms, slowest 18.9 ms;
3,264 timings, rounds 2-4 of 4 over the 1,088 cases, round 1 discarded as
warm-up). Laptop: AMD Ryzen 7 PRO 7840U, 16 threads, 58 GB memory, Linux,
Dart 3.14.4. [src: cicada/tool/bench_forecast.dart, run 2026-12-28 on
commit 50835e5f; raw output cicada_generator/results/bench_forecast.tsv]

**FITS.** 1,150 test cases, 0 with errors: every earliest date (809),
recommended date (809) and series status (326) FITS compared was the expected
one. FITS compared no dose evaluation and left 824 series statuses
incomplete, so its count of errors does not cover them; FITS's connector
reads a series status only when the engine answers complete, immune or
contraindicated (Methods). The 3 warnings are differences in a dose number or
past-due date.

| Value | Correct | Warning | Incomplete | Total |
| --- | --- | --- | --- | --- |
| Dose number | 808 | 1 | 12 | 821 |
| Earliest date | 809 | 0 | 0 | 809 |
| Recommended date | 809 | 0 | 0 | 809 |
| Past-due date | 688 | 2 | 0 | 690 |
| Latest date | 8 | 0 | 0 | 8 |
| Series status | 326 | 0 | 824 | 1,150 |
| Dose evaluation | 0 | 0 | 2,565 | 2,565 |

The full run's cases were not opened one by one. A 62-case run earlier the
same day had the same 1 dose-number warning, 2 past-due warnings and 12
incomplete dose numbers. There AART-HepA-2 gave a dose-number and a past-due
warning: once Hep A dose 1 is given, FITS expects dose 1's number and past-due
date, and the engine forecasts dose 2 from dose 2's interval. AART-CONF-5, with
the same Hep A history, gave the third warning. The incomplete dose numbers we
opened (AART-CONF-4, AART-CONF-6) were cases where FITS expects none (series
complete). FITS left every dose evaluation and 824 series statuses incomplete;
every evaluation has come back unmatched since February 2026, including after
four response changes that each fixed a real defect. These questions were put
to the FITS maintainers on 2026-12-20. Their answer (fits-immunization-testing
group, 2026-12-21): AART-HepA-2 is wrong in FITS and will be corrected, and AART-CONF-5
(a similar case reused) is wrong in the same way; neither expectation stands
against the engine's dose-2 forecast. An
expected dose number of "-" where no dose is due is a leftover FITS default
and will be removed. For series status the maintainer believes the ImmDS ForecastStatus
codes should be used but has no R4 implementation to check; the engine already
sends them first. FITS's source shows why 824 are incomplete and why
evaluations never match (Methods): its connector keeps only three of the
seven ImmDS status codes and does not read an evaluation's vaccine. That the
326 compared statuses were all complete, immune or contraindicated answers
is inferred from the source; the 2026-12-20 replies were not kept. Neither
point has been put to the FITS team yet; the whole-run report export is
still open with them. [src: FITS Aggregate Analysis 2026-12-20;
NIST-FITS-POST.txt; FITS maintainers' reply 2026-12-21; cicada CLAUDE.md,
Test Results] [TO DO: update when FITS fixes the two cases and the
evaluation connector, and re-run.]

Most FITS cases are CDC's own, so FITS is not a test independent of CDC's
healthy cases. Of the 1,126 requests in the 2026-11-02 run, 1,064 paired one
to one, in order, with all 1,064 of CDC's version 4.46 healthy cases (756 with
identical inputs, 308 with a date 1 to 3 days off); with CDC's order reversed
as a control, 35 paired. Four FITS reports kept from that run name a CDC case
(2013-0199, 2013-0200, 2013-0208, 2026-0023); in all four FITS's expected
dose number, dates and evaluations are CDC's workbook row. The other 1,060
were not checked this way, since no other report was kept. The remaining 62
requests are not CDC healthy cases: 26 have the inputs of some CDC healthy
case (11 identical, 6 identical apart from the manufacturer, 9 within 3 days)
and 36 have inputs no CDC case has. The six reports kept for such cases all
carry AIRA AART case names, and the 62-case run of 2026-12-20 was of AART
cases; whether all 62 are AART's was not checked. No request carried a
condition, so FITS repeats none of CDC's 337 condition cases. Against CDC's
current version 4.47 the same requests pair with 1,014 of 1,088 healthy cases:
between the versions CDC added 35 cases, removed 11 and changed 39 by more
than 3 days. The 1,150 cases of the 2026-12-20 run are consistent with CDC's
1,088 current healthy cases plus the same 62 (arithmetic only: it assumes FITS
had loaded version 4.47 and still held 62 others; those requests were not
kept). [src: cicada_generator/results/fits_cdc_overlap_v4.46.txt and .tsv,
fits_cdc_overlap_v4.47.txt and .tsv; FITS reports on branch fits-2026-11-02,
fits-capture/2026-11-02-reports]

**HL7 version 2.** All 1,425 cases gave the same forecast through version 2
as through FHIR, and each version 2 reply matched the one written from the
FHIR forecast. Sending both ways found three engine defects, fixed with tests:
vaccine-level contraindications read today's date instead of the assessment
date (four condition cases differed), CDC's local codes under the PHIN VADS
address that HL7 Terminology lists for them (NamingSystem CDCLocal) matched
nothing, and chikungunya had no vaccine group code. It also found five
clinician notes that named a dose by its record id, which a version 2 sender
never sees; they now name the vaccine. 147 cases need a local code system and 4 carry a planned splenectomy
that version 2 cannot send. AIRA's connector read all 1,425 replies with no
reader errors, one query per case, and every forecast, evaluation and status
it read matched the engine's FHIR answer. Three things it cannot read: series
names in evaluations (3,202 lines in 1,123 cases), the Immune and Not
Recommended statuses (158 in 141 cases; it has no code for them), and dose
numbers of recurring doses, which the reply leaves out by design (46). The
connector run found two defects in the version 2 reply, both fixed: line
breaks escaped so its text reader saw one segment, and doses with no
evaluation left out of the history (233 doses in 191 cases). [src: V2-PLAN.md
steps 3 and 4; cicada_v2/test/cdc_cases_both_ways_test.dart;
cicada_v2/review/aira_proof_summary.txt]

**WHO schedule.** 22 WHO antigens. There is no WHO test suite to report
against, and the WHO forecasts have not been checked against any outside
answer. The WHO SMART immunization guide (draft 0.2.0) carries logic but no
expected forecasts. Our tests show only that WHO mode evaluates the WHO
antigen set and, for hepatitis B in one infant, takes its series from the
WHO data; until 2026-11-01 it had
used CDC's antigen list and returned the United States schedule. WHO output
is a draft for review. [src: README "CDC vs WHO Mode";
cicada/test/forecast_mode_data_test.dart]

## Discussion

Agreement with CDC's test cases can be reported case by case, with a reason
for every disagreement. Earlier descriptions of forecasters report design and
use; none we found reports this.

What the figures mean is narrow. The engine was written and corrected against
CDC's cases, so 1,087 of 1,088 and 303 of 337 show conformance to CDC's
expected answers. FITS adds little: most of its cases are CDC's, and its FHIR
connector could compare no dose evaluation. In the ELICIT framework's twelve
evaluation steps this work is step 4, technical acceptability assessment,
in the development phase ("Does the software meet technical requirements?").
[cite Kukhareva 2022, PMID 35167977; src: full text PMC8959015, Table 3, read
2026-12-30] It is not an assessment by users, of implementation or of
outcomes, and we make no claim about effect on care.

The underlying-conditions cases (version 4.6) were written before the
supporting data they are run against (4.66); the healthy cases match their
data version. Of the 35 disagreements, 12 are cases expecting a schedule or
an RSV season the data no longer has. A forecaster tuned until every case
passed would be tuned to guidance that has been replaced.

Expected-answer testing has a blind side. The RSV error raised no warning,
and 940 of the 944 cases it touched could not have failed: each CDC case
states a forecast for one vaccine group, and the other groups in the same
answer go unchecked. The three reports of vaccination errors we read count
errors such as a wrong schedule or timing, a wrong vaccine, a wrong number of
doses and, in one, storage; none of their abstracts names forecasting
software as a cause, and we do not know whether the reporting systems they
draw on (VAERS in the United States, the national incident system in England
and Wales) would record one. [cite Hibbs 2015, PMID 25980429; Morse-Brady 2020,
PMID 31862198; Rees 2015, PMID 26122580; src: abstracts read 2026-12-30, full
texts not read]

Real charts do not carry CDSi's condition codes. The chart-code map was a
large part of the work, and the review changed 1,745 first-pass answers (223
SNOMED CT, 1,522 ICD-10-CM). CDC's own code lists are incomplete, hold
retired SNOMED CT concepts and, for allergy, are broader than ACIP's wording.
Records also lack what the logic needs: a transplant with no date, HIV with
no CD4 result, a pregnancy with no dates. The specification's default for a
missing transplant date counts every earlier dose; the engine counts only
doses the records place 6 months or more after the transplant, holds the
forecast when the records cannot place the transplant 6 months back, and asks
for the date, a stated departure.

Limits. The test runs are ours. Until 2026-12-30 agreement on dose
evaluations was measured inside the engine while the reply sent another
status for 217 doses (Methods); it is now measured on what the reply sends,
and neither FITS nor AIRA's connector compares evaluations with CDC's. The evidence review is a tool and not a
panel; for the first twelve sections only its verdicts were kept. 6,031
ICD-10-CM pairs were turned down by one reviewer with no evidence review.
[TO DO: second clinician's sample review, when done.] The WHO schedule has no
outside check. AIRA's connector is a reader AIRA publishes, not AIRA's graded
test. No patient outcome was measured.

Next: AIRA's Product Testing and Validation over HL7 version 2, and a run
beside a registry forecaster on the same records, comparing answers before
any clinical use.

## Conclusion

An engine generated from CDC's supporting data, with each decision tied to a
specification rule, agreed with CDC on 1,390 of 1,425 test cases, and each of
the 35 disagreements has a written reason. In 22 the CDC case does not fit
current guidance, CDC's own data or CDSi's own rules, and in 2 its name and
dates describe different patients. Reporting agreement this way found defects in CDC's data and cases
and in our own engine, including one no test case could see. The figures are
conformance; independent testing and a comparison on real records are the
next steps.

## Data and code availability

The source code, generator, crosswalk review sheets and test harness are
public at https://github.com/fhir-fli/cicada under the MIT License. [src:
gh repo view fhir-fli/cicada, 2026-12-19: visibility PUBLIC, license MIT]
[TO DO: name the commit or tagged release the paper's numbers come from.]

# Twenty-one defects to report to CDC — CDSi 4.66-508

Found on 4.65-508. All nine were checked again on 2026-11-28 against 4.66-508
(published 2026-10-09), in its Excel and its XML, and all nine are still there.
Its release notes mention none of them.

Found while running cicada against the published test cases. Findings 1-3 and
7-14 and 20 are defects in the **supporting data**, 15, 16, 17 and 19 are gaps in the **logic
specification**, 4, 18 and 21 are defective **test
expectations**, 6 is an indication asked for by a test and carried by no series
that could apply to that patient, and 5 is the underlying-conditions workbook as
a whole being older than the data it is tested against. Each was
checked in the published **Excel** supporting data — the authoritative form, and
the one cicada's generator builds from — and cross-checked against the XML and
the 4.64 release, so none is new to 4.65.

---

## 1. Orthopox observation 235 is defined but named by no series

**CDC's reply (pasted 2026-12-28; verbatim in cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md): this finding was wrong.** 235 and 240 were removed on purpose because the recommendation changed; the cases will be updated or removed. Checked: in 4.66 the less virulent series names 236-239, not 240 as written below, and ACIP 2023 (MMWR 2025;74(22), PMID 40531798) puts health care personnel caring for mpox patients on a case-by-case basis after a site-specific biosafety risk assessment. The text below is kept as sent.

**Cases:** `2022-UC-0030`, `2022-UC-0031`

**The data already carries the recommendation in prose and fails to wire it to a
series.** `ScheduleSupportingData- Coded Observations` defines observation 235 —
"Healthcare personnel who care for patients infected with more virulent
orthopoxviruses (e.g., Variola virus or mpox virus)" — with the instruction
spelled out in its own `indicationText`: *"Administer to healthcare personnel who
care for patients infected with more virulent orthopoxviruses."*

But no series names it. Across the four risk series in
`AntigenSupportingData- Orthopoxvirus-508`, the indications name observations
**232, 233, 234, 236, 237, 238, 240, 241, 242, 247 and 248** — and not 235. The
"more virulent" series names only 232, 233 and 234; the "less virulent" series
names its own healthcare-personnel observation, 240. So a
patient carrying 235 gets no orthopox recommendation at all, while the
supporting data shipped alongside says plainly that they should be vaccinated.
ACIP agrees (MMWR 71(22), shared clinical decision-making).

The two halves of the package contradict each other, which also makes this cheap
to fix: the clinical decision is already made and written down.

**Fix:** name observation 235 in the indications of the "more virulent" risk
series.

---

## 2. The meningococcal 2–23 month series has no maximum age to start

**CDC's reply (pasted 2026-12-28):** a known issue; a maximum age to start would change nothing, since the logic specification does not apply it to risk series; to be addressed in a future release (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Case:** `2016-UC-0198` — currently failing, and correctly so

"Meningococcal ACWY risk 2-23 month" carries **no maximum age to start**, and
none of its doses carries a maximum age. Nothing ages a patient out of it. A
39-year-old microbiologist therefore remains scorable in it, and because it holds
the higher series priority in its group it wins SELECTSCORE-2 outright — an adult
is handed an infant schedule beginning in his seventh month of life.

ACIP gives that patient one MenACWY dose boosted every five years (MMWR 69(9)).

cicada previously worked around this by preferring, among risk series of
differing priority in one series group, the one whose applicable indication
begins latest in life. **That workaround has been removed**: CDSi defines no
such rule, and an engine that invents one is no longer implementing the
specification. With it gone the engine follows SELECTSCORE-2 as written and
`2016-UC-0198` fails — which is the correct behaviour for supporting data that
cannot express the patient's age.

**Fix:** add a maximum age to start (24 months) to the 2–23 month series. Until
then any conformant engine will hand this adult an infant's schedule.

---

## 3. The pneumococcal 2–5 year risk series serves two different children on one dose

**CDC's reply (pasted 2026-12-28):** under investigation; the 2-year mark has many edge cases (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Case:** `2016-UC-0153`

Dose 1 of "Pneumococcal risk 2-5 years Chronic Medical Conditions PCV-PCV-PPSV"
carries **both** an interval — 8 weeks from the most recent PCV — **and** an
absolute minimum age of **2 years with no grace**. FORECASTDTCAN-1 takes the
latest of all constraints, so the age floor always wins for a child who already
has an infant dose.

That floor is correct for the child *initiating* this pathway at 24 months with
no countable conjugate dose. It is wrong for the child already **mid-series**:
ACIP is explicit that interrupting the schedule does not restart it (MMWR
71(37)), so a prior dose counts and the next is due on the interval from it.

The asymmetry is visible in the data itself — a countable prior dose carries into
the dose **count** but not into the **schedule**.

**Fix:** make the age floor conditional on dose history, or split the pathway
into a starting series and a continuing series. Do **not** simply delete the
floor; the fresh-start child still needs it.

---

## 4. `2018-0022` expects an evaluation reason the data cannot produce

**CDC's reply (pasted 2026-12-28):** will be corrected; logic specification 5.0 will make a product given outside its allowable age an inadvertent administration (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Case:** `2018-0022` — *defective test row, not a data defect. Lower severity.*

The row expects a HepB dose to evaluate as **"Inadvertent Vaccine"**.
`AntigenSupportingData- HepB-508` carries an **Inadvertent Vaccine** row on all
**62** of its target doses, and **not one names a vaccine** — every one is
`n/a`. No conformant engine, CDC's included, can emit that reason for a
hepatitis B dose. For contrast in the same release: Polio names a vaccine on
**31 of 31** such rows, COVID-19 on **37 of 46**.

The clinically correct reason is **"Age: Too Young"**. The patient received her
first Heplisav-B five days before her 18th birthday: the *right product*, before
its licensed minimum age. "Inadvertent" asserts the *wrong product* was given,
which is a different finding and implies a different correction. The paired case
`2018-0019`, the same scenario at four days before the birthday where the grace
period rescues the dose, shows the pair exists to test the **age boundary** —
age is the only variable that changes between them.

**Fix:** correct the row's expected reason to "Age: Too Young". The HepB data is
self-consistent and needs no inadvertent-vaccine definition added.

---

## 5. The underlying-conditions test cases predate the supporting data

**CDC's reply (pasted 2026-12-28):** CDC is updating the underlying-conditions cases, release date not set, and will compare this analysis with that work (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Cases:** `2016-UC-0032`, `2016-UC-0057`, `2016-UC-0079`, `2016-UC-0087`,
`2016-UC-0088`, `2016-UC-0110`, `2016-UC-0130`, `2016-UC-0173`, `2016-UC-0178`,
`2016-UC-0203`, `2017-UC-0015`, `2020-UC-0003`, `2022-UC-0017`, `2025-UC-0010`,
`2025-UC-0015`, and the RSV cases `2023-UC-0047`, `2023-UC-0048`, `2023-UC-0050`,
`2023-UC-0051` — nineteen, reported as one finding.

Each of these rows asks for a series, an interval or an evaluation reason that
the current supporting data no longer contains. A conformant engine reading
4.66-508 (as 4.65-508 before it) cannot produce the expected answer, because the rule the row tests is
gone. Examples:

- **The risk series was retired.** No HPV risk series is indicated by observation
  036 any more, so `2016-UC-0087` and `2016-UC-0088` cannot evaluate a dose in
  one. The same for observation 177 and MenB (`2020-UC-0003`), and for the
  contraindication codes 116 and 172 (`2016-UC-0203`, `2025-UC-0010`).
- **The indication window narrowed.** The HPV sexual-abuse indication now ends at
  11 years; `2016-UC-0079`'s patient is 12 at assessment, and Table 5-4 tests the
  assessment date.
- **The interval was replaced.** `2016-UC-0110` expects a MenACWY fourth dose six
  months after dose 3; that interval exists nowhere in the series now.
  `2022-UC-0017` expects 8 weeks where the dose carries `minInt: 1 year`.
- **The attribute was removed.** `2016-UC-0032` expects an MMR past-due date six
  years out; that dose carries no latest recommended interval at all.
- **The season moved on.** Every RSV series in 4.66-508 carries the 2026-27
  season: `2026-10-01` to `2027-03-31` for the standard and the under-20-months
  risk series, `2026-09-01` to `2027-01-31` for the pregnancy series (4.65-508
  carried 2025-26). The four RSV cases are 2023-season rows expecting 2023
  dates. cicada answers with the season it was given, three years later than
  the row, and for `2023-UC-0048`
  (cystic fibrosis, five days old) and `2023-UC-0050` (American Indian or
  Alaskan Native, 19 months) that pushes the earliest date past the series'
  20-month maximum age, so the correct reading of the current data is that the
  child ages out before the season opens. Same month and day as the expected
  answer in each case, three years on.

The fifteen that are not RSV were reviewed against current ACIP by an independent evidence review,
which found **cicada's answer clinically correct in every one** and the CDC row
stale. Each was also checked against the 4.64 release, so none is new to
4.65-508.

**Fix:** regenerate or retire the underlying-conditions test cases against the
current supporting data. They are dated v4.6 (September 2025) while the data is
4.66 (October 2026), and the healthy childhood and adult cases (v4.47) do not show
this problem: cicada matches 1,087 of 1,088 of those.

---

## 6. `2023-UC-0047` sends an observation no RSV series can apply to that child

**CDC's reply (pasted 2026-12-28):** agreed; already fixed in CDC's internal version (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Case:** `2023-UC-0047` — chronic lung disease, age 9 months 21 days at
assessment. Independent of the season problem above.

The case carries CDSi observation **017 "Chronic lung disease"**. In
`AntigenSupportingData- RSV-508`, observation 017 is named by exactly one series,
**"RSV risk 50-74 years 1-dose series"**, with `beginAge` 50 years and `endAge`
75 years. The series that covers infants, **"RSV risk under 20 months series"**,
names observations **280 "Chronic lung disease of prematurity"**, **200 "Cystic
fibrosis"**, **245 "American Indian or Alaskan Native"** and **246 "Severe
immunocompromise"** — not 017.

So a nine-month-old carrying 017 matches no RSV series: the only series indicated
by that observation begins at 50 years. The row nevertheless expects a dose 1
forecast. A conformant engine reading this data cannot produce it, and no reading
of the data makes 017 select the infant series.

Either the test case should send 280, or the under-20-months series should also
name 017. The sibling cases show which is intended: `2023-UC-0048` sends 200 and
`2023-UC-0050` sends 245, both of which the infant series does name, so
`2023-UC-0047` looks like the odd one out rather than the data being wrong.

**Fix:** send observation 280 in `2023-UC-0047`, or add 017 to the indications of
the under-20-months series if a chronic lung disease that is not of prematurity
is meant to qualify.

---

## 7. Tdap in pregnancy is gated on recorded sex as well as on pregnancy

**CDC's reply (pasted 2026-12-28):** agreed; the gender settings can be removed, 007 is sufficient (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Series:** `Pertussis risk 1-dose series`, in
`AntigenSupportingData- Pertussis-508.xml`.

It carries two conditions at once:

* `requiredGender`: **Female** and **Unknown**
* an indication on observation **007, Pregnant**, whose own text reads
  *"Administer to women who are pregnant."*

An engine applies both, so a pregnant patient whose record carries
`Patient.gender = male` satisfies the indication and is then excluded by the
gender gate, receiving no Tdap recommendation. Recorded as `other`, `unknown`,
or with the element absent, the same patient receives it.

**The gate cannot add a correct exclusion, only a wrong one.** To satisfy the
indication a patient must actually be pregnant, which already entails the
anatomy the gate is a proxy for; the conditions are nested. ACIP recommends
Tdap "during each pregnancy, irrespective of history", the only modifiers being
gestational timing of 27–36 weeks and history-independence, never sex
(MMWR 69(3); ACOG Committee Opinion 718; AAP Red Book, Immunization in
Pregnancy). Independently adjudicated by OpenEvidence, 2026-09-04.

`Patient.gender` is bound required in FHIR R4 to male | female | other |
unknown and its own definition calls the element administrative, so the field
this gate reads is not a statement about reproductive anatomy.

**The point of the fix:** listing `Female` *and* `Unknown` shows the gate was
already widened deliberately to fail open for ambiguity. That `male` was not
also included is arbitrary once the indication guarantees pregnancy.

**Fix:** remove `requiredGender` from this series, or recast it as an anatomy
or pregnancy-capability condition rather than an administrative-sex one
(Dufendach KR et al., *Pediatrics* 2024;154(4):e2024068509).

This is the only one of the eleven gender-gated series in 4.66-508 (as in 4.65-508) whose
indication is the qualifying state itself. The other ten are HPV, gated on age
or immunocompromise, and are duplicated male and non-male pairs with identical
doses, ages and intervals, where the gate routes rather than excludes.

---

## 8. A SNOMED code in the schedule supporting data has an extra leading digit

**CDC's reply (pasted 2026-12-28):** acknowledged (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Observation:** 095, "Severe allergic reaction after previous dose of
Meningococcal", in `ScheduleSupportingData.xml`.

Its SNOMED coded value is **`2219088009`**, labelled *"Adverse reaction to
meningococcal vaccine [disorder]"*. That code resolves in no SNOMED edition:
checked against tx.fhir.org for International and for the US edition
`731000124108` on 2026-09-04, `$validate-code` returns false for both.

The concept CDC means is **`219088009`**, whose display in SNOMED International
is *"Adverse reaction to meningococcal vaccine"* — CDC's own label, verbatim.
The published code carries an extra leading `2`.

**Why it matters clinically.** Observation 095 is a contraindication. While the
code is wrong, a patient recorded with the real SNOMED concept for a
meningococcal vaccine adverse reaction matches nothing, the observation never
fires, and a conformant engine forecasts MenACWY for a patient with a
documented reaction to it.

**Fix:** `2219088009` to `219088009`.

Found by expanding SNOMED with a text filter on "meningococcal", which returns
33 concepts of which one matches CDC's label exactly.

---

## 9. Nineteen SNOMED coded values in the schedule supporting data are inactive concepts

**CDC's reply (pasted 2026-12-28):** CDC will update the inactive codes (cicada_generator/lib/crosswalk/cdc_answers/cdsi-findings-1-9-reply.md).

**Where:** the SNOMED `codedValue`s of the CDSi observations in the schedule
supporting data. Of the 277 SNOMED coded values CDC publishes in 4.66-508, 21 (19 distinct
concepts, on 19 observations) are inactive in SNOMED CT. The two values 4.66
added (observations 281 and 285) are active. The nineteenth inactive concept,
End-stage renal disease, went inactive after the first check: active in the
International 2025-02-01 release checked on 2026-09-07, inactive in
tx.fhir.org's International 2026-07-01 on 2026-11-28, and dated 2026-06-01 by
Ontoserver. First checked on 2026-09-07 with
`CodeSystem/$lookup` and the `inactive` property on tx.fhir.org (International
2025-02-01; US edition 2025-09-01 for the two US-extension concepts) and on CSIRO's
Ontoserver (International 2026-01-01, which also gives the inactivation date). A
known-active concept (73211009, diabetes mellitus) reads `inactive = false` on the
same query, so the flag distinguishes.

| SNOMED code | CDC's label | CDSi observation(s) | inactive since |
|---|---|---|---|
| `102874004` | Possible pregnancy [finding] | 007 Pregnant | 2021-07-31 |
| `255409004` | Pregnant woman [person] | 007 Pregnant | 2024-11-01 |
| `12271241000119109` | Transgender identify [finding] | 075 Transgender person | 2022-06-30 |
| `300916003` | Latex allergy [disorder] | 104 Allergic reaction to latex | 2021-01-31 |
| `441593005` | Anaphylaxis due to latex [disorder] | 104 Allergic reaction to latex | 2021-01-31 |
| `35327006` | Intussusception [morphologic abnormality] | 028 Intussusception | 2018-07-31 |
| `410519009` | At risk context [qualifier value] | 070 Persons at risk during an outbreak | 2023-12-01 |
| `413490006` | American Indian or Alaska Native [racial group] | 245 American Indian or Alaskan Native | 2024-07-01 |
| `419522004` | Gentamycin sensitivity [disorder] | 106 Severe allergic reaction to gentamicin | 2023-04-30 |
| `422608009` | Sexual assault [finding] | 169 History of sexual abuse or assault | 2019-07-31 |
| `429311000124103` | Adverse reaction to human papillomavirus vaccine [disorder] | 090 Severe allergic reaction after previous dose of HPV | US edition 2025-09-01 |
| `451291000124104` | Adverse reaction caused by zoster vaccine [disorder] | 100 Severe allergic reaction after previous dose of live zoster; 172 Severe allergic reaction after previous dose of recombinant zoster | US edition 2025-09-01 |
| `53438000` | Radiation therapy procedure or service [procedure] | 159 Radiation therapy | 2021-09-30 |
| `703936006` | Allergy to yeast [disorder] | 110 Hypersensitivity to yeast | 2020-07-31 |
| `77128003` | DiGeorge sequence [disorder] | 147 T-lymphocyte [cell-mediated and humoral] - Complete defects; 148 T-lymphocyte [cell-mediated and humoral] - Partial defects | 2018-07-31 |
| `77358003` | Congenital leukocyte adherence deficiency [disorder] | 153 Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency | 2021-11-30 |
| `91930004` | Allergy to eggs [disorder] | 101 Allergic reaction to egg protein | 2020-07-31 |
| `233997009` | Dissection of distal aorta [disorder] | 254 Chronic cardiovascular disease | International 2025-02-01 |
| `46177005` | End stage renal disease [disorder] | 114 End stage renal disease | 2026-06-01 |

The two US-extension concepts (HPV and zoster vaccine reactions) are reported
inactive by tx.fhir.org's US edition 2025-09-01, where their preferred term has
become "Adverse reaction to component of vaccine product containing …"; an
unversioned Ontoserver lookup still returned them active, so the US 2025-09-01
release is where they changed.

**Why it matters clinically.** A record coded today carries the concept that
replaced the inactive one, and a conformant engine matching CDC's coded values
matches nothing. For eleven of the 19 observations CDC also lists an active SNOMED
concept, so a modern record can still reach the observation by another code.
**Eight observations have no active SNOMED concept at all:**

- 075 Transgender person
- 104 Allergic reaction to latex
- 245 American Indian or Alaskan Native
- 090 Severe allergic reaction after previous dose of HPV
- 100 Severe allergic reaction after previous dose of live zoster
- 172 Severe allergic reaction after previous dose of recombinant zoster
- 159 Radiation therapy
- 110 Hypersensitivity to yeast

Three of those eight are contraindications (090, 100, 172): a patient with a
documented severe reaction to HPV or zoster vaccine, coded with the current
concept, matches no contraindication, and the vaccine is forecast for them. 104
(latex allergy) and 110 (yeast hypersensitivity) are vaccine contraindications
as well.

**Fix:** replace each inactive concept with its active successor, which SNOMED
publishes in the historical association reference set for each inactivation.
SNOMED's associations for each code (REPLACED BY, SAME AS, POSSIBLY EQUIVALENT
TO), read from CSIRO's Ontoserver, are in
`cicada_generator/results/snomed_history.tsv`; 410519009, 413490006 and the two
US-extension concepts have none there.

Found by the IG publisher's terminology validation of the SNOMED value set
built from these coded values (19 "filter code is inactive" warnings), then
checked over every SNOMED coded value by
`cicada_generator/tool/check_inactive_snomed.py`, whose per-code results are
`cicada_generator/results/inactive_snomed.tsv`.

---

## 10. Tdap in pregnancy falls past due a week before ACIP's window closes

Added 2026-12-24, after the first nine were sent.

**Series:** `Pertussis risk 1-dose series` (Tdap in pregnancy), dose 1, interval
from observation 170 (Onset of pregnancy): minimum and earliest recommended
**27 weeks**, latest recommended **36 weeks**.

FORECASTDT-3 makes the past due date the latest recommended interval date minus
one day, so this series' past due date is **35 weeks 6 days**. ACIP gives Tdap
at 27–36 weeks' gestation (MMWR 2020;69(3):77-83), and a range written that way
runs through 36 weeks 6 days (OpenEvidence 2026-12-24, which judged the 36-week
value "about a week short" and worth reporting to CDC).

The maternal RSV series in the same release reads its range the other way:
ACIP's 32–36 weeks is coded as earliest recommended **32 weeks** and latest
recommended **37 weeks**, so its past due date is **36 weeks 6 days**, the last
day of its window. Tdap's past due date is a week before the last day of its
own.

**Fix:** latest recommended interval **37 weeks** for the Tdap pregnancy dose,
matching RSV.

Cicada keeps CDC's 36 weeks in its forecast and adds a note beside it: "Tdap:
recommended through 36 weeks 6 days of pregnancy; may still be given until
delivery."

---

## 11. CVX 25 (oral typhoid) is listed as the yellow fever vaccine

Added 2026-12-26.

**Observation:** `099` Severe allergic reaction after previous dose of Yellow
Fever. Its one CVX coded value is **25**, with the text "Yellow Fever" (Coded
Observations Excel: "Yellow Fever (25)"; XML the same).

CVX 25 is **typhoid, oral** (Vivotif) in the CVX code system. CDC's own CVX to
Antigen Map gives 25 the antigen **Typhoid** only, and the same release lists
25 correctly under `084` (Typhoid) as "Typhoid oral, live, attenuated". The
yellow fever vaccines are CVX **37**, **183** and **184**, none of which is
listed under 099.

So a severe allergic reaction recorded against oral typhoid vaccine reads as a
contraindication to yellow fever vaccine, and one recorded against a yellow
fever vaccine by its CVX reads as nothing.

**Fix:** under 099, replace CVX 25 with 37, 183 and 184.

Cicada does not assert 099 from CVX 25 and asserts it from 37, 183 and 184.

---

## 12. Observation 194 (reaction to RIV) does not block recombinant influenza vaccine

Added 2026-12-26.

**Observation:** `194` Severe allergic reaction after previous dose of any RIV
influenza vaccine (Influenza antigen data, vaccine-level contraindication).
Its text: "Do not vaccinate with any RIV or egg-based IIV or LAIV influenza
vaccine". Its blocked list is CVX **111, 135, 140, 333**: no recombinant
product, and two egg-based products (141, 168) that 192 and 193 both block are
missing.

So a patient who had a severe reaction to recombinant influenza vaccine is
forecast recombinant vaccine (155) again. CDC's 2026-27 influenza clinical
considerations (Table 3) contraindicate RIV after a severe reaction to any RIV.

**Fix:** blocked list **111, 135, 140, 141, 155, 168, 333** (not 153 or 320:
ccIIV is a precaution after an RIV reaction).

Cicada adds 141, 155 and 168 to 194 in its generator and stops if CDC's data
already lists any of them.

## 13. Typed influenza products trigger 085, and 192–194 have no triggers

Added 2026-12-26.

Observation `085` (Severe allergic reaction after previous dose of Influenza)
blocks every influenza vaccine; its guidance says an allergist consultation is
needed "if the specific type of influenza vaccine is unknown". Its CVX list
holds products whose type is known: egg-based **15, 16, 111, 135, 140, 141,
144, 149, 150, 158, 161, 166**, cell-culture **153** and recombinant **155**.
Observations `192`, `193` and `194` (egg-based, ccIIV, RIV), which block only
some types, list no CVX at all.

So a severe reaction to a known type blocks every type, turning the
precautions in CDC's Table 3 into contraindications.

**Fix:** list the egg-based products under 192, cell-culture under 193 and
recombinant under 194; keep 085 for unknown types (88). Also say how 338
(mRNA influenza), the Southern Hemisphere codes and 151 (nasal, unspecified)
should be handled.

Cicada maps them by type (OpenEvidence 2026-12-26) and adds a precaution note
for the types still allowed.

## 14. CVX 208 (Pfizer mRNA) triggers 122, which blocks every COVID-19 vaccine

Added 2026-12-26.

Observation `122` (Severe allergic reaction after previous dose of COVID-19)
blocks every COVID-19 vaccine. Its one CVX is **208**, an mRNA vaccine.
Observations `287` (mRNA) and `288` (Novavax) block only their own type, and
no other mRNA product is listed under 122.

So a reaction to 208 blocks Novavax. CDC's Interim Clinical Considerations for
Use of COVID-19 Vaccines (2025-11-04) say "Do not vaccinate with the same
COVID-19 vaccine type" and that the alternate type may be given.

**Fix:** list 208 under 287; list the CVX meant to trigger 122 (unspecified,
213), 287 and 288; say how known non-US products of other types should be
handled.

Cicada maps 208 to 287 only, 213 and 500 to 122, and other known types to an
allergist-review note.

---

## 15. Minimum age to start is in the data and in no rule

Added 2026-12-28.

The supporting data sets **Minimum Age To Start** on 70 of 150 series (61
risk, 8 standard, 1 evaluation only). Logic specification v4.6 defines the
term in its glossary ("the earliest age an antigen series may be started")
and no business rule or decision table uses it. Maximum Age To Start is used
once, in SELECTSCORE-2, for Standard series only.

An engine built rule by rule therefore never reads the field. Ours did not:
"RSV 75 years+ 1-dose series" (Standard, minimum age to start 50 years) was
open to infants and forecast RSV vaccine at the birth date plus 75 years. Run
over the 1,350 test cases held on 2026-08-18, 944 lost such a forecast when
the field was applied, and in 940 of them the case's expected forecast is for
another vaccine group, so no test case could show it.

**Fix:** a business rule saying where the field applies (which series types,
and whether a patient who already has a valid dose in the series is exempt).

Cicada treats a series the patient is too young to start, and has no dose
in, as Not Recommended with no dates, for every series type.

---

## 16. A stem cell transplant with no transplant date counts every earlier Hib dose

Added 2026-12-29.

"Hib risk 3-dose series" is indicated by observation 004 (Recipient of a
hematopoietic stem cell transplant). Its dose 1 has one interval, measured
from observation 171 (Date of hematopoietic stem cell transplant): absolute
minimum 0 days, minimum 6 months. The series text says "6 to 12 months after a
successful transplant, regardless of vaccination history".

A record can carry 004 without 171: a problem-list code says the patient is a
transplant recipient and gives no transplant date. CALCDTINT-9 then has no
reference date, and Table 6-17 assumes 01/01/1900 for the absolute minimum
and minimum interval dates. Every Hib dose on record passes the interval,
whenever it was given. Three childhood doses given years before the
transplant complete the post-transplant series, and the revaccination the
series exists for is never forecast. Test case `2016-UC-0060` is such a
record: a 2.5-month-old with 004, no 171, and two doses that both count.

An independent evidence review (OpenEvidence, 2026-12-29) answered that an
undated transplant should validate no dose: "The 1900 default makes every
dose pass the '6 months after' test, so missing data becomes evidence of
protection."

**Fix:** a rule for an interval from a relevant observation whose date is
missing: the dose does not satisfy the interval, and the forecast says the
date is needed.

**A second question on the same interval.** With a dated transplant, the
absolute minimum interval of 0 days makes a Hib dose given on the day of the
transplant, or any day after, valid (measured in cicada: transplant
2026-01-15, doses on 2026-01-15, 2026-01-16 and 2026-02-15 each evaluated
Valid as dose 1). ACIP's text, and the series' own description, put
dose 1 at 6 to 12 months after the transplant. Is 0 days intended?

Cicada counts a dose after an undated transplant only when it is at least 6
months after the latest day the records allow the transplant, forecasts from that
date when it is 6 months or more in the past, and otherwise gives the series
no dates with a note asking for the transplant date. With a dated transplant
it follows the data as published.

One more test case belongs under finding 5 and was left out of it:
`2016-UC-0165` (pneumococcal, the same interval question as `2016-UC-0173`
and `-0178`).

One test case has a name and dates that describe different patients:
`2016-UC-0060` (Hib) is named "36 months of age ... asplenia" and is dated
as a 2.5-month-old with observation 004, sent with no date (DEFPATIENT-012).
It expects an earliest date of dose 2 plus 8 weeks, which no Hib series
gives that child; the transplant series and the routine 4-dose series both
give dose 2 plus 4 weeks as the earliest date.

---

Full working, including CDC's own row for each case and cicada's answer, is in
https://github.com/fhir-fli/cicada/blob/main/CDSI-OE-ADJUDICATED.md.

---

## 17. A contraindicated series with a valid dose has no class, so a series group with no default series gets no forecast

Added 2026-12-30.

When an antigen contraindication applies, "The patient series status will be
contraindicated for each relevant patient series" (section 7.2). SELECTB-24
keeps such a series a candidate scorable patient series when every series of
its series group is contraindicated, so selection goes on. Section 8.3 then
sorts the scorable series into three classes, and a contraindicated series
that holds a valid dose fits none of them:

- **complete** (SELECTB-6) needs a patient series status of 'Complete';
- **in-process** (SELECTB-16) needs a satisfied target dose and a status of
  'Not Complete';
- **zero valid doses** (section 8.6) needs no valid dose.

Where the series group has a default patient series and more than one
scorable series, Table 8-3's fifth rule has already made the default the
prioritized patient series (none complete, none in-process); with one scorable
series, the second rule has taken that one. Where it has none, there is no score, no prioritized patient
series (section 8.7), no best patient series (Table 8-14) and no vaccine group
forecast. Japanese Encephalitis group 1 and Meningococcal B group 1 have no
default series, and the test cases expect a forecast: `2016-UC-0179` and `2016-UC-0180` (Japanese Encephalitis)
and `2016-UC-0203` (Meningococcal B) each have one valid dose, an antigen
contraindication, and an expected series status of Contraindicated.

**Fix:** let SELECTB-16 take a status of 'Contraindicated' as well as 'Not
Complete', or say how a prioritized patient series is chosen for a series
group whose series are all contraindicated.

Where the group has no default series, Cicada classes a contraindicated
series with a satisfied target dose as in-process and scores it by section
8.5. Such a series has no forecast date, so the two conditions of Table 8-9
that need one (completable, SELECTB-3; can finish earliest, SELECTB-11) are
not true for it; the product path, most valid doses (SELECTB-19) and closest to
completion (SELECTB-5) are scored.

**The same gap for an Aged Out series, and a question on Table 8-3.** A child
with two Hib doses seen again at 7 years has several Hib series that hold
valid doses and are Aged Out; none is complete or in-process. Table 8-3's
fifth rule (more than one scorable series, one default, none complete, none
in-process) then makes the default patient series the prioritized one. The
table counts default patient series "in the series group", and SELECTB-7
defines a default patient series on a *relevant* patient series, so the
default need not be scorable. Read that way, a patient whose only valid polio
dose was fractional IPV, seen at 19, is answered from "Polio 4-dose series",
which reads that dose not valid, where "Polio fIPV series" reads it valid; and
an infant with one rotavirus dose given at 15 weeks, seen at 12 months, is
answered from "Rotavirus 3-dose series" (dose too old) where "Rotavirus late
start at 15 weeks 2-dose series" reads it valid. The same holds for a
contraindicated group that has a default: a 19-year-old with one hepatitis A
dose and a contraindication is answered from "HepA 2-dose series", which reads
the dose not valid, where "HepA adult 2-dose series" reads it valid. Against
the letter, Table 8-1 describes section 8.2 as determining "if one scorable
patient series is superior to the other scorable patient series", and the
glossary calls a scorable patient series "a relevant patient series that has
been selected for further consideration as a potential prioritized patient
series" and a prioritized patient series "a scorable patient series within a
series group". No test case separates the two readings. A group may
also be only partly contraindicated: a 65-year-old with a severe allergy to
diphtheria toxoid (observation 117) and no pneumococcal dose is answered
Contraindicated from the default "Pneumococcal 50+ 1-dose PCV series", though
"50+ 2-dose PCV13" and the PPSV23 series are not contraindicated and SELECTB-24
keeps the default itself out of scoring. **Question:** in Table 8-3's
fifth rule, must the default patient series be a scorable patient series?
Cicada reads the rule by its letter (any relevant default series), for Aged
Out, Contraindicated and partly contraindicated groups alike.

---

## 18. Three test cases name a series type for a dose that Table 8-14 does not select

Added 2026-12-30.

The underlying-conditions workbook gives each dose a `Series_Type_n`. In three
cases the best patient series under Table 8-14, read with the supporting
data's Equivalent Series Groups, is of the other type, or no one series gives
the expected evaluations.

- **`2016-UC-0077`, `2016-UC-0084` (HPV, observation 169, age 9).** The row
  says `standard` for dose 1 (in `2016-UC-0084` dose 2 says `risk`, in the
  same case). "HPV risk 2-dose series" (and the male one) is indicated,
  and every standard HPV series names series group 2 as equivalent, so by
  rule 3 of Table 8-14 the standard series is not a best patient series while
  a risk prioritized series stands in group 2. The evaluation status (Valid)
  and the forecast agree with the row; only the series type differs.
- **`2016-UC-0133` (Polio, observation 054, adult, five doses of CVX 10).**
  The row expects all five doses Valid, each `standard`. "Polio 4-dose
  series" is complete at dose 4 and evaluates dose 5 Extraneous; "Polio risk
  adult series" evaluates dose 5 Valid and doses 1 to 4 Not Valid (too
  young). No one series gives five valid doses. Should `Series_Type_5` read
  `risk`?

A question with these: the logic specification never says how the Equivalent
Series Groups value is to be read. The glossary ("a series group which
provides protection equivalent to an antigen series"), the workbook column
heading ("Series Groups") and the change history ("Completion of a risk
series negates the need for completion of this series", Polio 4.65) show it
names the equivalent group, one way, per series. A sentence in section 8.8
would settle it; cicada read it as a shared label until 2026-12-30.

Cicada reports each dose's evaluation from each best patient series, one
vaccine group forecast for each (FORECASTVG-1, finding 19).

`2023-UC-0049` (RSV, observation 200) stood here on 2026-12-30 and was
withdrawn the same day: its row says `risk`, and "RSV risk under 20 months
series", though Aged Out in the 4.66 season data, is a best patient series by
rule 2 of Table 8-14 and carries the dose as Valid. The row is right.

---

## 19. Chapter 9 says to blend best patient series of one type; the domain rules give each its own forecast

Added 2026-12-30. Logic specification v4.6, read 2026-12-30 (PDF pages 92 to
96 and 105 to 106).

A single-antigen vaccine group can have several best patient series of the
same series type: for every child, "Pneumococcal 4-dose series" and
"Pneumococcal 50+ 1-dose PCV series" (series groups 1 and 3, not equivalent)
are both best under Table 8-14, as "Vaccine Recommendation Category
Determination.docx" in the 4.66-508 supporting data says ("This includes
identifying the routine age-based adult series for a pediatric patient").

- The Chapter 9 introduction says "it is important to only blend best patient
  series of the same series type (e.g., risk with risk and standard with
  standard)".
- DEFFORECAST-012: "A vaccine group forecast must be made for exactly one
  series group." DEFFORECAST-016: "A vaccine group forecast made for a single
  antigen vaccine group must contain exactly one patient series forecast."
  SINGLEANTVG-1 gives the forecast "the patient series status of the patient
  series forecast contained", singular.
- SINGLEANTVG-2 speaks of "all the patient series forecasts contained in the
  vaccine group forecast", plural.

Section 9.2 gives no rule for the status of a blended single-antigen
forecast. Blending the two pneumococcal series by Table 9-4, the multiple
antigen table, makes an infant's forecast Not Recommended (the 50+ series is
before its minimum age to start), where the healthy test cases expect Not
Complete. Giving each best patient series its own vaccine group forecast
agrees with every one of the 1,425 test rows that does not already differ for
another recorded reason. Cicada did the first until 2026-12-30 and now does
the second.

**Asked of CDC:** in a single-antigen vaccine group, is there one vaccine group
forecast for each best patient series, and should the Chapter 9 introduction
and SINGLEANTVG-2 say so?

A second question, on Table 8-14 rule 3: a risk prioritized patient series
that is itself Not Recommended or Aged Out still removes the standard series
of an equivalent series group. A woman over 75 whose record carries an
undated pregnancy has "RSV risk pregnant 1-dose series" (Not Recommended) as
the prioritized series of group 2, and "RSV 75 years+ 1-dose series", which
names group 2 as equivalent, is then not a best patient series: she reads
Not Recommended for a dose that is due. That is after the
seasonal end date; until then the same risk series is Not Complete, with no
pregnancy date to count from, and in Cicada, which gives it no dates, it would
remove the dose that is due in the same way. Cicada keeps the standard series
in both cases, and for a woman of 50 to 74 with a risk condition the "RSV risk
50-74 years 1-dose series" of the same group stands in: stated departures. Should rule 3 ask for a risk series that is
Not Complete or Complete?

A third question, on rules 2 and 3 when the risk series is Not Complete or the
standard one Complete. Cicada follows the table in these three, reproduced
2026-12-31, and each patient loses a dose that the other series still
forecasts:

- Rule 3. Born 2005-04-23, exposed to a meningococcal outbreak (observation
  070), CVX 32 given 2016-05-23 and assessed that day. "Meningococcal ACWY
  risk 1-dose series" next asks for a dose on 2021-05-23. "Meningococcal ACWY
  2-dose series", whose dose 1 is due now at age 11, is not a best patient
  series.
- Rule 3. Born 1949-05-01, a pregnancy at 20 weeks recorded 2026-10-01
  (ICD-10-CM Z3A.20, so probably a wrong record), assessed 2026-10-15. "RSV
  risk pregnant 1-dose series" asks for a dose on 2026-12-24. "RSV 75 years+
  1-dose series", due since 2024-05-01, is not a best patient series.
- Rule 2. Born 2012-10-03, travelling (observation 143), three valid CVX 10
  doses, the last at age 4, assessed 2017-10-03. "Polio 4-dose series" is
  Complete, so "Polio risk childhood series", which asks for a fourth dose, is
  not a best patient series.

Is that the intent in each?

---

## 20. "Meningococcal ACWY risk 2-23 month" has no upper age, and four test cases expect another series

Added 2026-12-30. Antigen supporting data 4.66-508, Meningococcal (Excel and
XML read 2026-12-30); logic specification v4.6 sections 8.1, 8.3, 8.6 and 8.7.

Series group 2 (Increased Risk) holds four series: "risk 2-23 month"
(priority A), "risk Hib-MenCY-TT 4-dose series" (A, maximum age to start 16
months), "risk 2-dose series" (A) and "risk 1-dose series" (B, minimum age to
start 2 years).

"risk 2-23 month" has no indication end age (every indication begins at 2
months and has no end), no maximum age to start, no maximum age on any dose
and no series preference. Its doses 1 to 3 are skipped from 7 months of age,
and dose 4 has no minimum age. So for a never-vaccinated person of any age
with one of its indications it is a relevant patient series with no valid
doses and a status of Not Complete.

By the rules as written:

- SELECTSCORE-2 keeps only the highest series priority among the relevant
  risk series, so while "risk 2-23 month" (A) is relevant, "risk 1-dose
  series" (B) is never scorable, for observations 070 and 164 at any age.
- Table 8-5 scores every scorable series when none has a valid dose
  (SELECTB-21 counts satisfied target doses, and a skipped dose is not one).
  "risk 2-23 month" and "risk 2-dose series" then tie under Table 8-11, and
  SELECTBEST-2 breaks a tie by series preference, which neither has.

The test cases expect otherwise:

| Case | Patient | Row expects | The rules give |
| --- | --- | --- | --- |
| `2016-UC-0114` | 7 months, observation 070 | earliest and recommended at 2 months | "risk 2-23 month" dose 4: earliest at birth, recommended at 7 months |
| `2016-UC-0123` | 24 years, observation 160 | earliest at 2 years ("risk 2-dose series") | a tie between "risk 2-23 month" and "risk 2-dose series" |
| `2016-UC-0128` | 60 years, observation 070 | earliest at 2 years ("risk 1-dose series") | "risk 2-23 month" |
| `2016-UC-0129` | 60 years, observation 070, one dose | dose valid in a risk series, "risk 1-dose series" forecast | "risk 2-23 month" |

Cicada reproduces the four rows by two steps that are in no rule, both
labelled in its code: the no-valid-doses scoring takes only series still on
their first target dose, and when a risk group's prioritized series is Aged
Out another Not Complete risk series of the group stands in. Applying the
rules as written instead moves 4,262 of 42,193 synthetic patients onto
"risk 2-23 month" (cicada_generator/results/meningococcal_risk_letter.tsv),
with 12 weeks between the two doses where "risk 2-dose series" has 8.

**Asked of CDC:** should "risk 2-23 month" carry a maximum age to start of 2
years (or its indications an end age), and should the three priority A
series carry a series preference?

Three smaller questions on the same sections. SELECTB-14 ("start earliest")
speaks of a patient series' "start date", which the specification does not
define. SELECTB-12 adds "the latest minimum interval from the remaining
target dose(s)" to the earliest date: is that one interval, or the sum over
the remaining doses? Cicada reads one interval. And Tables 8-9 and 8-11 write
"n/a" for some conditions under "true for two or more scorable patient
series" and "0" for others: Cicada gives an n/a condition's points to every
series that meets it. Is that the meaning?

## 21. Six test cases number the next dose by doses that do not count in the forecast series

Added 2026-12-31.

FORECASTDN-1 numbers a forecast dose by the satisfied target doses "part of the
relevant patient series", plus 1, and FORECASTDN-2 takes the minimum or maximum
over the patient series forecasts in the vaccine group forecast. A risk and a
standard series are in separate vaccine group forecasts (DEFFORECAST-012 and
-016, and the Chapter 9 introduction).

| Case | Patient | Forecast series | Row expects | The rules give |
| --- | --- | --- | --- | --- |
| `2016-UC-0058` | 20 months, observation 151, two Hib doses | Hib risk child 2-dose | 3 | 2: one dose counts in the series |
| `2016-UC-0093` | 6 months, travelling, one MMR dose | MMR 2-dose | 2 | 1: the dose counts only in the 1-dose travel series, which is Complete |
| `2016-UC-0094` | 20 years, perinatal HIV, two MMR doses before antiretroviral therapy | MMR risk 2-dose ART | 3 | 1: neither counts |
| `2016-UC-0132` | 38 years, observation 054, four childhood polio doses | Polio risk adult | 5 | 1: none counts |
| `2016-UC-0166` | 2 years, observation 160, four PCV13 doses | Pneumococcal risk 2-5 years 4-dose | 5 | 2: one counts |
| `2016-UC-0167` | 6 years, observation 160, five pneumococcal doses | Pneumococcal risk 6-18 yrs immunocompromised | 6 | 2: one counts |

Status and dates agree in all six. Every row's number is the count of doses
valid in any series of the patient, plus 1. Read that way for every patient, a
copy of `2016-UC-0168` assessed at 15 later ages was due "dose 7" of a 3-dose
series. Cicada numbered this way
until 2026-12-31, by a step that no rule states, and now follows FORECASTDN-1.

**Asked of CDC:** is the next dose to be numbered across all the patient's
series, and by which rule, or should the six rows be corrected?

## 22. The recommended vaccine's age is tested on the earliest date, which can be years past

Added 2027-01-01.

FORECASTRECVAC-1 recommends a preferable vaccine only if the earliest date or
the adjusted recommended date of the forecast falls between the vaccine's begin
and end age. An overdue dose has both dates in the past, when the patient was
younger. In a synthetic patient built on `2016-UC-0161`, born 2008-09-14 and
assessed 2034-10-14 at 26, dose 3 of "Pneumococcal risk 19+ years CSF Leaks or
Cochlear Implants PCV-PPSV series" has an earliest and a recommended date of
2021-11-09, age 13. PCV20 and PCV21 begin at 19 years for that dose, so no
vaccine is recommended, though both are right for the patient today.

Cicada follows the rule as written since 2027-01-01. Among 42,193 synthetic
patients 398 forecasts name fewer vaccines than the flags alone would give, and
89 name none (60 of them this pneumococcal dose or its immunocompromised
counterpart; 29 are "HepA adult Twinrix 3-dose series", where naming none to a
young child is right).

**Asked of CDC:** should an overdue dose test the vaccine's age on the
assessment date?

# CLAUDE.md

> **Universal rules are in `~/.claude/CLAUDE.md`** — it loads in every session, in
> every directory, so they are not repeated here. Full records: `~/.claude/rule-records/`.
> This file holds project facts only.

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## 🛑 The ImmDS response was built without reading HL7's examples

**2026-08-28.** Four defects, all of which one diff would have caught:
`seriesDosesString` and `doseNumberString` are real element names and both were
the **wrong choice element**; `date` carried the dose date where R4 means the
assessment date; and a vaccine CVX sat in `ImmunizationEvaluation.targetDisease`,
whose examples carry SNOMED diseases only.

🔴 A child given **TriHibit (CVX 50)** had an evaluation reading **CVX 107
"DTaP, unspecified"** and **CVX 17 "Hib, unspecified"** — the vaccine *group*,
not the product. R4 gives `ImmunizationEvaluation` **no `vaccineCode`**: the
product lives only on `Immunization.vaccineCode`, reached via
`immunizationEvent`. We returned no Immunization, so it was unreachable. The
administered Immunization now travels **contained** inside each evaluation.

```bash
unzip -l ../../fhir_generator/fhir_r4/examples-json.zip | grep -i immunization
ls ~/.fhir/packages/hl7.fhir.us.immds#1.0.0/package/example/
```
Diff **both directions** before claiming the response conforms.

🛑 **A test written against your own output defends the bug.**
`immds_response_test.dart` asserted "doseNumberString is present" and guarded
the defect for months.

Full record `~/.claude/rule-records/read-the-published-example.md`.

## Repository Overview

Cicada is a Dart immunization forecasting engine that implements the CDC's [Clinical Decision Support for Immunization (CDSi)](https://www.cdc.gov/iis/cdsi/) logic and WHO Expanded Programme on Immunization (EPI) recommendations. It takes a FHIR R4 `Parameters` resource containing a patient's demographics, immunization history, and conditions, then evaluates past vaccine doses and forecasts future immunization needs.

## Structure

```
cicada/
├── cicada/                  # Main library package
│   ├── bin/
│   │   └── server.dart      # ImmDS HTTP server (Shelf, JSON+XML, CORS)
│   ├── lib/
│   │   ├── forecast/        # Entry point: forecastFromParameters(), ForecastMode, ImmDS response
│   │   ├── models/          # VaxPatient → VaxAntigen → VaxGroup → VaxSeries → VaxDose
│   │   ├── providers/       # Riverpod providers (observations, patient parsing, outcomes)
│   │   ├── supporting_data/ # CDSi data model classes, enums, VaxDate
│   │   ├── generated_files/ # Generated Dart from CDSi XML/Excel specs (do not hand-edit)
│   │   │   └── who/         # Generated WHO antigen + schedule data (do not hand-edit)
│   │   └── utils/           # Helpers (antigen mapping, CVX lookups, condition parsing, XML conversion)
│   └── test/
├── cicada_ehr/              # Pure Dart: SMART sign-in, chart reader, and the
│   │                        #   display-only chart-tab page (web/) for the EHR
│   └── tool/build_web.sh    # Compiles the page: build_web.sh <client id>
├── cicada_flutter/          # Flutter app: hand entry, and the chart launch too
├── cicada_generator/        # Code generator that produces generated_files/
│   └── lib/
│       ├── Version_4.66-508/ # CDSi source XML/Excel files
│       ├── WHO/              # WHO source data (Excel = source of truth)
│       │   ├── antigen/      # WHO antigen definitions (22 .xlsx files)
│       │   └── schedule/     # WHO schedule supporting data (5 .xlsx files)
│       ├── generated_files/  # Intermediate JSON output (CDC and WHO)
│       ├── test_cases/       # Test case Excel/NDJSON files
│       └── generate_who_excel.dart # One-time migration: JSON → Excel
├── cicada_ig/               # FHIR Implementation Guide (FSH/Docusaurus)
└── generate.sh              # Runs the generator
```

## Common Commands

```bash
# Install dependencies
cd cicada && dart pub get
cd cicada_generator && dart pub get

# Run tests
cd cicada && dart test                             # the whole suite — run this, not files by name
cd cicada && dart run test/healthy_test.dart       # 1,088 healthy CDC test cases
cd cicada && dart run test/condition_test.dart     # 337 condition CDC test cases

# Run ImmDS server
dart run cicada/bin/server.dart -p 8080

# Regenerate CDC supporting data from CDSi XML sources
dart cicada_generator/lib/xml_to_json.dart         # Step 1: XML → JSON
dart cicada_generator/lib/main.dart                # Step 2: Excel/JSON → Dart

# Regenerate WHO supporting data from Excel sources
dart cicada_generator/lib/main.dart --who           # Excel → JSON → Dart

# Generate Riverpod code
cd cicada && dart run build_runner build

# Analyze and format
dart analyze cicada
dart format cicada
```

## Architecture

### Forecasting Pipeline

The core pipeline in `forecast/forecast.dart` runs these steps:

1. **Parse** — `PatientForAssessment` provider extracts a `VaxPatient` from FHIR `Parameters` (patient, immunizations, conditions, allergies)
2. **Map** — `antigenMap()` builds a `Map<String, VaxAntigen>` keyed by target disease, distributing past doses to matching antigens. Doses are sorted by date first (Table 4-3; `_byDate` in `patient_for_assessment.dart`): until 2027-01-01 they were evaluated in the order the sender listed them, so a newest-first list lost valid doses (`test/dose_date_order_test.dart`)
3. **Evaluate** — Each `VaxAntigen` → `VaxGroup` → `VaxSeries` evaluates past doses against CDSi rules (age validity, intervals, live virus conflicts, allowable vaccine types)
4. **Forecast** — Each series determines forecast need (immunity, contraindications, series completeness), then generates recommended dates via conditional skip logic and interval calculations
5. **Select Best Series** — `VaxGroup` scores and prioritizes series (complete > in-process > zero-dose) to pick the best recommendation

### ForecastMode (CDC vs WHO)

The engine supports two modes via `ForecastMode` enum in `forecast/forecast_mode.dart`:

- **`ForecastMode.cdc`** (default) — Uses CDSi v4.66-508 antigen definitions and U.S. schedule
- **`ForecastMode.who`** — Uses WHO EPI antigen definitions (22 antigens) and global schedule

Runtime switching uses `activeAntigenMap` and `activeScheduleData` getters that dispatch to the correct dataset. Multi-antigen groups (e.g., DTP, MMR) are derived dynamically from the vaccine-group-to-antigen map.

**WHO antigens (22):** BCG, HepB, Diphtheria, Tetanus, Pertussis, Hib, Polio, Measles, Rubella, PCV, Rotavirus, HPV, HepA, Yellow Fever, Japanese Encephalitis, Meningococcal, Typhoid, Cholera, Rabies, Mumps, Influenza, COVID-19

### Model Hierarchy

- **VaxPatient**: Parsed patient with demographics, past doses, observations
- **VaxAntigen**: One per target disease (e.g., Measles). Contains groups and handles immunity/contraindication checks
- **VaxGroup**: Groups series by vaccine group (e.g., MMR). Implements series scoring and best-series selection
- **VaxSeries**: Tracks one CDSi series — evaluates doses against target doses, manages conditional skips, generates forecasts
- **VaxDose**: Individual administered dose with evaluation status (valid/not_valid/sub_standard/extraneous)

### Key Types

- **VaxDate**: Extends `DateTime` with CDSi date arithmetic. The `change("6 months 4 days")` method parses human-readable offsets. Min/max sentinels: `VaxDate.min()` (1900-01-01), `VaxDate.max()` (2999-12-31)
- **AntigenSupportingData / ScheduleSupportingData**: Deserialized specification data (series definitions, dose rules, intervals, contraindications, live virus conflicts). Used by both CDC and WHO modes.

### Generated Code

Files in `cicada/lib/generated_files/` are produced by the generator and should not be hand-edited.

🔑 **The Excel is the source of truth, not the XML.** `main.dart` builds from
`Version_4.66-508/Excel/` and falls back to XML-derived JSON only when a sheet
fails to parse. Cite the spreadsheets when making a claim about CDC's data.
(Verified 2026-08-27: for indication observation codes the two agree exactly
across all 30 antigens — but the XML is still the fallback, not the source.)

- **CDC**: Each antigen (measles.dart, hepb.dart, etc.) contains an `AntigenSupportingData` instance. `antigenSupportingDataMap` provides disease-name-keyed lookup. `schedule_supporting_data.dart` contains `scheduleSupportingData`.
- **WHO**: `generated_files/who/` mirrors the same structure with `who` prefix: `whoAntigenSupportingDataMap`, `whoScheduleSupportingData`. The barrel file is `who_generated_supporting_data.dart`.

### Chart codes → CDSi observations: one graded ConceptMap

🔴 Until 2026-10-18 a hand-typed crosswalk was merged into CDC's coded values:
21 of its 136 observations held another observation's codes (ICD-10 D73.0
asplenia → 018 hepatitis A immunity), a LOINC antibody test counted whatever its
result, and the matcher kept only the first observation a code reached. **CDC's
test cases send CDSi observation codes directly and never reach this path**;
`test/observation_concept_map_test.dart` does.

- Source of truth: `cicada_generator/lib/crosswalk/ConceptMap-cdsi-observations.json`
  (FHIR R4, every row graded; only `equivalent`/`wider` assert). Built by
  `cicada_generator/tool/build_observation_concept_map.py <schedule.json> <UMLS META>
  <observation_map_policy.json> <CROSSWALK-REVIEW.tsv> <out.json> <decisions.tsv>`.
  UMLS is Grey's 2025AB release at `/home/grey/dev/graiai/2025AB/META`.
- ICD-10-CM rows are derived from NLM's SNOMED CT → ICD-10-CM map
  (`tool/derive_icd10_observation_rows.py`, `tool/umls_snomed.py`). Never type them by hand.
- Hand decisions live only in `crosswalk/observation_map_policy.json` (each with a
  reason) and Grey's yes/no column in `CROSSWALK-REVIEW.tsv` (repo root). The sheet is
  written by `tool/write_review_sheet.py`, which carries the decision and Claude's
  proposal columns over by (observation, code); the builder reads only the decision.
- NLM's UMLS MRMAP holds two SNOMEDCT_US map sets (to ICD10CM and to WHO ICD10); only
  the ICD10CM set is read, and its `?` 7th-character placeholders are expanded to real codes.
- `cicada_generator/lib/main.dart` emits `cicada/lib/generated_files/observation_concept_map.dart`;
  `tool/generate_ig_terminology.py` copies the map into the IG and regenerates the
  ICD-10/LOINC/CPT value sets from it. Rebuild order: review sheet → builder → SNOMED
  closure fetch → SNOMED closure and its review sheet → OpenEvidence questions → main.dart →
  IG generator, all run by
  `cicada_generator/tool/rebuild_observation_map.sh`, which fails if the Dart map and the
  ConceptMap disagree on target count.
- 🔴 **CDC publishes retired SNOMED codes** (21 of 277 in 4.66-508, CDC-REPORT.md finding 9).
  Until 2026-11-29 the map copied them as they were, so a chart coded with the current
  concept missed latex, yeast and HPV/zoster vaccine reaction contraindications.
  `tool/snomed_history.py` now adds what replaces each one: SNOMED's REPLACED BY / SAME AS
  automatically, anything else only by a decision in the policy's `retired_snomed`, and the
  build stops on an undecided retired code. Its inputs come from
  `tool/check_inactive_snomed.py` (network, ~6 min; run after new CDC data or a new SNOMED
  release): `results/inactive_snomed.tsv`, `results/snomed_history.tsv` (Ontoserver's
  historical associations), `results/snomed_policy_targets.tsv`.
- SNOMED subtypes match through `cicada/lib/generated_files/snomed_closure.dart` (engine
  pass 3), built from the ConceptMap's asserting SNOMED codes by
  `tool/build_snomed_closure.py` (tx.fhir.org; raw TSV) and `tool/write_snomed_closure.py`
  (Dart). Until 2026-11-29 it had no generator and was last built 2026-09-03 from SNOMED
  International 2025-02-01.
- A SNOMED subtype reached only through a `broad_codes` entry asserts nothing until
  `SNOMED-SUBTYPE-REVIEW.tsv` (repo root) decides it yes, the same rule as the ICD-10-CM
  rows. 3,600 rows on 2026-11-29 (258: 1,604, 016: 837, 254: 413, 159: 286, 269: 160, ...);
  every one goes to OpenEvidence. Claude's proposals come from
  `tool/propose_snomed_subtypes.py`, which fills only empty proposal cells.
- Unconfirmed, provisional and differential Conditions count (Grey, 2026-10-18); only
  refuted and entered-in-error are dropped. Only completed Immunizations and Procedures count.
- A completed total splenectomy (CPT 38100, 38102, 38120) asserts 160 (Grey, 2026-10-18).
- Race (2026-12-13): the Patient's US Core race extension (ombCategory and detailed) goes
  through the map. CDCREC 1002-5 and the 1,174 codes under it (UMLS CDCREC hierarchy) assert
  245, used only by the RSV risk under-20-months series. CDC's SNOMED 413490006 is retired with
  no successor. Grey: race is acceptable only because this adds a dose; any other race rule
  goes to him first.
- Cicada handles PHI and **stores none** (Grey, 2026-10-18).
- The review sheet's unsure rows were answered by OpenEvidence on 2026-10-19 ("decided by"
  says so on each row). Rulings from that pass:
  - Z79.82 alone does not establish 034 long-term aspirin; 034 stays never-from-a-code.
  - Asthma codes are not 017. CDC's pneumococcal data names 017 from age 2 and 027 asthma
    only from age 19.
  - 017 chronic lung disease excludes upper-airway disease (sinusitis, rhinitis, tonsillitis).
  - 254 chronic cardiovascular disease is cardiac and arterial disease. It excludes venous
    disease, cerebrovascular disease and isolated hypertension.
  - 080 is a severe allergy to a vaccine component, not any adverse effect.
  Applied 2026-10-21 to the rows reached only through CDC SNOMED codes broader than their
  observation: `observation_map_policy.json` `broad_codes` (016, 017, 040, 080, 086-088,
  254, 258, 269) and `review_rows` (013 D81.30). `derive_icd10_observation_rows.py` marks
  those rows, the sheet holds them (1,997 rows), and they count only on a yes. Claude
  proposed every one (262 yes, 1,426 no, 309 unsure and undecided); all go to OpenEvidence
  as well (Grey, 2026-10-21: "You should review them AND open evidence should review
  them"). The codes were found by a census of every CDC code
  (cicada_generator/tool/broad_code_census.py); 254 and 258 feed only the RSV 50-74 risk
  series.
- OpenEvidence 2026-10-20 answered the last five borderline rows:
  - 066 chronic renal failure needs stage 4-5 or ESRD. I12.9 and N18.9 are 161, not 066.
  - 076 progressive neurologic disorder: unspecified encephalopathy (G93.40, G93.49) and
    P91.811 count until shown static; P91.819 (usually hypoxic-ischaemic) does not.
- OpenEvidence 2026-10-21 answered all 1,997 broad-code rows (each row's "decided by" in
  CROSSWALK-REVIEW.tsv holds the reason).
  It agreed with Claude on all but 265:
  - 016: I21.A9 (types 4-5 follow revascularization) and I51.2 are yes.
  - 254: A52.04/A52.05 (cerebrovascular, reach 206), Q21.12 PFO, Q25.46-48 arch variants,
    Q93.82 Williams are no.
  - 258 is non-malignant chronic blood disease only. Every C code, D45, D46.x, D47.4,
    D47.Z1/Z2/Z9 (neoplasms; they still reach 178/180/181/198) and D50.1 are no.
    **Reversed in part 2026-12-12** (OpenEvidence policy question): clonal myeloid
    neoplasms (polycythemia vera D45, myelodysplastic D46.x, myeloproliferative D47.1,
    myelofibrosis D75.81, and their SNOMED codes) are 258; CDC does not name them as
    immunocompromising regardless of treatment, so a no left untreated patients under no
    risk condition. The follow-up the same day added the chronic myeloid, neutrophilic,
    eosinophilic, myelomonocytic and juvenile myelomonocytic leukemias, C92.10, C92.20,
    C93.10, C94.6 and D47.4. Lymphoid and acute leukemias stay no.
  - 102 chronic arterial and aortic rows under 254 were answered yes in one section and no
    in another (that one used the pneumococcal "chronic heart disease" wording; 254 is RSV
    50-74 only). The policy answer, same day: 254 is cardiac plus chronic arterial and
    aortic disease (ACIP adult schedule addendum 2025-07-02 excludes only isolated
    hypertension), so 101 are yes; I77.4 celiac artery compression is no. 016 stays
    heart-only.
- OpenEvidence 2026-12-12: 260 counts amyotrophic lateral sclerosis and muscular
  dystrophy by themselves (CDC names both with no qualifier) plus four bulbar
  neuromuscular diseases; 209 counts TTS after adenovirus-vector COVID-19 vaccine and
  VITT. CDC lists no code reaching these, so they live in the policy's `snomed` section
  and, for ICD-10-CM, `added_icd10cm`.
- OpenEvidence 2026-12-13, allergy records naming only a substance (built 2026-12-13, Grey approved):
  "Severe allergic reaction to" conditions need anaphylaxis or an equivalent manifestation,
  reaction severity severe, or criticality high (a delayed-type or non-allergic manifestation
  overrides); type intolerance neither qualifies nor disqualifies. "Allergic reaction to",
  "Hypersensitivity to" and "Known allergy to" conditions count on the substance alone,
  except intolerance with a clearly non-allergic manifestation (PEG laxative diarrhea). Egg
  (101) matters for yellow fever, not influenza. An aminoglycoside class record counts for
  neomycin, gentamicin and streptomycin only with anaphylaxis or a severe reaction;
  polymyxin B only by name. Follow-up the same day (CDC's own codes for the severe
  conditions, such as 294468006 Allergy to neomycin, carry no severity): apply the severity
  rule to every record, CDC's codes included; an unqualified record is "possible, verify",
  counted only where a clinician sees and can override, never in unattended forecasting.
  A CVX alone never meets an "after previous dose of" condition; an unqualified "adverse
  reaction to vaccine" is not met. Severe alone: anaphylaxis (39579001), laryngeal edema
  (51599000), airway angioedema, stridor (70407001; OpenEvidence gave 70076002, which is
  rhinitis), bronchospasm, wheezing, hypotension, shock, respiratory or cardiac arrest.
  Severe in combination: skin (urticaria, angioedema, itching, flushing) plus dyspnea,
  syncope, vomiting or abdominal pain. Override only when every manifestation is delayed
  (contact dermatitis, injection-site reaction), immune-complex, dose toxicity, vasovagal or
  non-allergic; SJS/TEN/DRESS go to verify. Non-allergic: GI and constitutional symptoms
  (egg vomiting stays allergic). Intolerance with no manifestation counts presumptively.
  For the non-severe conditions: intolerance with only non-allergic manifestations does not
  count; type allergy with only non-allergic manifestations is verify; egg is cleared only by
  non-specific complaints (bloating, aversion); latex with only contact dermatitis and alum
  with only injection-site nodules do not count. A named non-vaccine aminoglycoside
  (tobramycin, amikacin, ...) with anaphylaxis is verify for neomycin and gentamicin. The
  class record (substance, product, 294462007 Allergy to aminoglycoside, 292921008 adverse
  reaction) needs a severe reaction; criticality high alone is not one. Third answer, same
  day, a record with no type (AAAAI 2022 EHR work group: a missing type is "unspecified"):
  the manifestations decide. Only non-allergic: not met, for contraindications and the latex
  precaution alike; any allergic one, however mild (skin, or a severe-alone reaction): met,
  as type allergy; unrecognised or free text: verify; egg with vomiting: verify; none:
  met on the substance.
  Built as: substance codes in the policy's `allergy_substances` (SNOMED substance and
  product roots; RxNorm IN, with PIN/MIN/BN added from UMLS by `tool/umls_rxnorm.py`), all
  'wider'; reaction tiers and aminoglycoside lists in `allergy_rules`, written to
  `cicada/lib/generated_files/allergy_rules.dart` by `tool/build_allergy_rules.py`; the
  verdict in `cicada/lib/utils/allergy_assertion.dart`. A verify record is forecast as not
  met, listed in the `outcome` parameter (clinical-check#allergy-to-verify) and on every
  recommendation it would contraindicate (supportingPatientInformation). Each warning states its own
  reason (`VerifyReason`, one per path above: no severe reaction, coded record with no
  severity, SJS/TEN/DRESS, other aminoglycoside, typed allergy with only non-allergic
  reactions, no type with an unclassed reaction); until 2026-12-25 all six printed the first.
  OpenEvidence 2026-12-25 (`oe_answers/allergy-agep-vasculitis-2026-12-25.md`,
  `allergy-immune-complex-arthus-2026-12-25.md`): AGEP, unspecified and ANCA vasculitis, Goodpasture
  and systemic rheumatoid vasculitis stay verify; immune-complex vasculitis (IgA, hypersensitivity,
  cryoglobulinemic, urticarial, leukocytoclastic, serum sickness), Kawasaki, giant cell and Takayasu
  arteritis and the two nailfold rheumatoid codes are not met (policy `severe_delayed_except`,
  `_keep`). An immune-complex reaction on a previous-dose or toxoid record is not met but noted
  (`allergyRecordNote`; clinical-check arthus-precaution with a defer-until date 10 years after the
  last tetanus dose, rabies-immune-complex, immune-complex-after-dose); a component-only one
  (neomycin) gets nothing. Review fixes the same day: organ involvement (SNOMED due-to children,
  Henoch-Schönlein nephritis, myocarditis due to Kawasaki) follows its vasculitis; 83699005 and
  both retired giant cell arteritis codes are not met; nailfold plus gangrene, skin ulcer or
  neuropathy is verify; the Arthus note covers only DTaP-group observations, so Pediarix's polio
  and hepatitis B get the general note; a toxoid-carrier conjugate (policy `arthus_carrier_cvx`,
  not CRM197) gets arthus-carrier-verify; recalled tetanus doses count for the clock; each note
  carries its observations (`ClinicalNote.observations`). Second review: due-to children of
  verify concepts (Meningitis due to GPA, 28 in all, along live SNOMED links only) are verify; the nailfold escalator is digital
  gangrene only; Histioid leprosy and blood-product urticaria are excluded from immune-complex; CVX
  190 left out (no product); the carrier note needs no observation. No UNII: no US Core
  binding of AllergyIntolerance.code includes it. A direct CDSi observation code is met as
  stated, and WHO mode's own observation numbers are untouched. CDC's test cases send CDC's
  own codes, not CDSi codes, so `test_case_generator.dart` gives a severe-tier case's
  AllergyIntolerance the reaction the case asserts (anaphylaxis, severity severe); without
  it 23 condition cases fell to "verify".
- 2026-12-26 (Grey "ok"): the allergy reaction groups that make a reaction count as allergic
  (`severe_alone`, `skin`, `other_system`) widen along live SNOMED links only. Retired "is a" links
  had filed acute myocardial infarction under shock and acute contact dermatitis under the skin
  reactions; 2,182 of the 2,454 skin concepts came only that way (skin is now 277, severe alone 340,
  other system 371). Concepts that keep their group come back by name in the policy's
  `retired_link_back` (the builder stops if one is not live or has live subtypes not named). Every
  other list (not an immediate allergy, non-allergic, severe delayed, latex/alum not counted,
  nailfold escalators, vasculitis) keeps its retired-link members and is not asked again: two
  reviews the same day found concepts dropped from them (drug erythema nodosum, SJS/TEN spectrum,
  BCG granuloma, toxic myocarditis, ~25 after two rounds of put-backs) falling into no group, where
  a severe record with an unrecognised reaction is met, so the vaccine would be withheld. Those
  sets are unchanged from before this date. The aminoglycoside walk uses every link (SNOMED moved
  the salts off "is a"). Census: `tool/allergy_retired_link_census.py` ->
  `results/allergy_retired_links.tsv`. Same day (Grey "yes", after Claude's audit replaced the
  18 retired-link pastes): broad roots of the three allergic groups (Shock, Hypotension, Wheezing,
  respiratory and cardiac arrest, Flushing, Itching, Dyspnea, Syncope, Collapse, Vomiting, Abdominal
  pain) count only themselves and the exact codes in the policy's `root_only`; `allergic_exclude`
  takes hereditary and ACE-inhibitor angioedema, urticarial vasculitis, laryngitis and the like out of
  the roots that keep subtypes (septic shock, orthostatic hypotension, hot flashes and dysmenorrhea had
  counted as allergic). Retired "on examination" and NOS codes count only when listed. OpenEvidence
  2026-12-26 (`oe_answers/allergy-roots-2026-12-26.md`, built the same day) confirmed it with changes:
  asystole and electromechanical dissociation are cardiac arrest; physical and chronic urticarias
  (traumatic and reflex urticaria too, Grey 2026-12-27),
  Skeeter syndrome, one-eye itching, injection-site urticaria, dialysis and contrast reactions and
  eczema terms go to the clinician (unrecognised); named-cause shock, arrest and hypotension,
  menopausal flushing, bradykinin angioedema and congenital stridor are `non_allergic` (an
  unrecognised term on a severe record is met, so septic shock had still counted). The protective
  lists lose a named concept and its subtypes, less any subtype in `_keep` (injection site
  erythema stays in alum not counted), in the policy's `protective_exclude` (papular urticaria is
  unrecognised; latex contact urticaria and
  protein contact dermatitis are skin signs; allergic diarrhea and headache are not non-allergic).
  Substances: `closure_exclude` drops egg dishes (not cheese pudding), argininosuccinic acid and
  alum combination products from the SNOMED subtypes, and alum's `single_ingredient` drops RxNorm
  multi-ingredient concepts and brands; newborn findings no longer end a pregnancy. Never flip a protective list to live links wholesale; drop a concept from one
  only by name.
- 2026-12-26 (Grey "yes"): CDC's coded values list only some products under each "after previous
  dose of" observation (113 Rabies lacked Imovax 175 and RabAvert 176). The builder adds every CVX
  CDC's own cvx-to-antigen map gives the observation's antigen (policy `previous_dose_cvx`;
  combination products go under each antigen they carry). A generic observation blocks the whole
  group and a formulation's own observation only its type, so only an unknown type reaches a
  generic one (OpenEvidence 2026-12-26, `oe_answers/previous-dose-influenza-covid-2026-12-26.md`,
  built the same day, Grey "yes"). COVID-19: mRNA (display "mRNA", CDC's own 208 included) 287
  only; Novavax 288 only; 213 and 500 (unspecified) 122; known other types (210, 212, 501-518,
  521, allergy_rules `covid_other_type_cvx`) block nothing and get a covid-allergist-review note.
  Influenza by CDC's 2026-27 Table 3: egg-based (CDC's own 15, 16, 111, ... moved off 085; nasal
  151; high-dose Southern Hemisphere 231, 337) 192; cell-culture 193; recombinant 194; 88, the
  other Southern Hemisphere codes and 338 (mRNA, a local interim rule) 085. CDC's 194 blocked no
  recombinant vaccine: `main.dart` `_cdcContraindicationAdditions` adds 141, 155, 168 and stops
  if CDC lists one. After 192, 193 or 194 the types still allowed (mRNA from CDC's 338 begin age,
  50 years, since none of them blocks it) get an influenza-type-precaution note (supervised setting); none under 085.
  The COVID-19 note is dropped when 122 holds; both read CVX from code and reaction substance. 167 (unknown serogroups) is not 116; 100
  and 172 take nothing (188 is unspecified). CDC-REPORT.md findings 12-14.
  CDC lists CVX 25 (oral typhoid) under 099 Yellow Fever; graded `disjoint`, yellow fever is 37,
  183, 184 (CDC-REPORT.md finding 11). The build stops on any policy entry that matches nothing
  (tests in `cicada_generator/tool/tests/test_previous_dose_cvx.py`). Medication records
  (MedicationStatement, MedicationRequest, MedicationAdministration) assert no allergy
  observation: until this date a flu shot recorded as one raised "allergy to verify" for 085.
- 2026-12-14 (Grey "yes"): every ICD-10-CM row not yet answered by OpenEvidence goes to it,
  including the 5,104 Claude decided alone (4,845 confident proposals of 2026-10-18 and the
  later rebuilds; 569 yes). `write_oe_code_questions.py` now asks every row whose "decided
  by" does not start with OpenEvidence, and packs short questions into one paste (114 files,
  each question keeping its heading). `apply_oe_answers.py` takes either sheet and overwrites
  a Claude-only decision, never an OpenEvidence one.
- 2026-12-14 (Grey "your plan sounds ok"): NLM's SNOMED map reaches 38,041 of 74,719 billable
  ICD-10-CM codes, so 301 of 432 diabetes codes (E11.3211, E13.22, ...) reached nothing.
  `derive_icd10_observation_rows.unmapped_neighbours` now puts every billable code NLM never
  reaches that sits under the parent of a code graded 'wider' (not through a broad code) on the
  sheet as a candidate ("why it is here" starts "NLM map reaches no SNOMED concept here"),
  tentative yes, unsure; it counts only on a yes. 1,450 rows on 2026-12-14; E11.A is not one
  (NLM maps it to a non-diabetes concept), asked in the policy question instead.
- OE-PASTE file names are stable (2026-12-14, Grey keeps several OpenEvidence windows open):
  `write_oe_code_questions.py` never rewrites or renumbers a file; codes any earlier file asked
  (on disk, or its last committed copy) are not asked again, and new codes get new numbers.
  The index keeps a deleted file listed "(pasted; answers not yet applied)" until its rows are
  answered. When OpenEvidence says every tentative answer in some files held,
  `tool/oe_held_answers.py` writes the answer file from the sheet (with `--override` for a
  corrected reason) and prints yes/no counts per file to check against OpenEvidence's counts.
- 2026-12-16 (Grey "yes, go ahead and write the 66 files"): the 2,561 'wider' rows that had
  counted with no review (every SNOMED concept NLM maps to the code is the observation) are on
  the sheet ("why it is here" `write_review_sheet.WHOLE`), proposed yes, and keep counting until a
  decision says no; the builder now obeys that no. OpenEvidence had named 64 of them wrong while
  answering other questions (H54.8 legal blindness under 186 HIV, gestational diabetes under 014,
  Z22.7 latent tuberculosis under 031, plasmacytoma under 181, ...); those are proposed no and
  asked first.
- OpenEvidence 2026-12-16 policy questions: gestational diabetes (O24.4-) is not 014;
  presymptomatic type 1 (E10.A-) is not 014; E11.A (remission) is 014; E84.0/E84.9 are 017;
  D81.89/D81.9 are 003; O92.03/O92.13 are 009 (the yes ones are `added_icd10cm`). A18.84
  tuberculosis of heart is neither 016 nor 254 (active infection; lasting damage has its own code).
  MHC class I and II deficiency (D81.6, D81.7) are partial T-cell defects: 148, not 147 or 013.
- OpenEvidence 2026-12-16, pastes 214-233 (1,010 rows, 303 no): 198 cancer is a malignant
  neoplasm only; in situ, benign, uncertain-behavior codes, D47.02, Castleman, HES, MEN IIA,
  AL amyloidosis and M84.5- fractures are no; D45, D46, D47.4, D47.Z1 and carcinoid syndrome
  are yes. 199 excludes infectious pneumonia, byssinosis, pulmonary edema and ARDS. 206 excludes
  every traumatic code, birth injury, low-grade germinal matrix hemorrhage, retinal vein
  occlusion, MELAS and giant cell arteritis. Thalassemia minor (D56.3) is not 205; Prader-Willi
  alone is not 204; P29.30 is not 201.
- OpenEvidence 2026-12-16, pastes 234-243 (336 rows, 135 no; every ICD-10-CM row now answered):
  254 includes pulmonary hypertension, cor pulmonale, peripheral artery disease and aortic
  aneurysm or dissection; excludes stroke (I63), HUS, thrombotic microangiopathy and obstetric
  embolism. 258, 259 and 279 exclude N48.32 priapism NOS, thalassemia minor and (279) HPFH,
  methemoglobinemia, M90.5- osteonecrosis and carbon monoxide. 285 neuromuscular is chronic
  junction or muscle disease only (myasthenia, Lambert-Eaton, Schwartz-Jampel); botulism, toxic
  myoneural disorders, ophthalmoplegia, neuralgic amyotrophy, diabetic amyotrophy and P94.0 no.
- OpenEvidence 2026-12-17, sibling conflicts (39 rows reversed via the `supersedes` column of
  apply_oe_answers.py): a site, side, trimester, remission, ascites or bleeding character never
  changes an answer. All B02 zoster -> 025 only, not 024. Blood cancers never 258 (D47.0- too).
  C83.0- is lymphoma: not 178, added to 179. MDS (all D46), D45, D47.1, D47.3, D47.4 -> 198;
  D47.02 and D75.81 not. O98.7- HIV in pregnancy -> 186, not 039. O99.31- and K70 not 043. All
  I26.9- and I74 not 254. All H34.1- -> 206; both I97.13- -> 016; both I85.1- -> 015. Z79.82
  -> 034 (age is checked from birth date; 034 stays not_from_a_code, Z79.82 is the one
  not_from_a_code_except key); F10.26, F10.96, F10.97 -> 202 (DSM-5 major NCD).
- 2026-12-17, published code lists (Grey approved): NLM's map misses codes (G71.01 Duchenne
  never reached 285). `crosswalk/vsac_picks.json` names, per observation, the NLM Value Set
  Authority Center lists whose title is the condition, picked with `tool/vsac_candidates.py`
  (agreement with reviewed answers), with include/exclude filters and Claude's first-pass
  proposal rules; a rule with `decided_by` cites an earlier OpenEvidence ruling and writes the
  row decided. `write_review_sheet.py` adds every listed code not already on the sheet; it
  counts only on a reviewed yes. Package: us.nlm.vsac 0.24.0 in ~/.fhir/packages (expansions
  dated 2025-05, so FY2026+ codes are absent). 003 takes the immunocompromising lists because
  CDSi's Orthopoxvirus guidance names HIV, leukemia, lymphoma, malignancy and transplants.
  The question writer folds codes differing only by trimester, fetus, side or lymph-node
  location into one line that names every code, and stops if a paste does not parse back.
- 2026-12-17, the final widening (Grey "do it, and we'll see", after asking whether rounds
  would ever end). OpenEvidence's earlier answers measured where yeses are
  (`tool/neighbour_yield.py`): a sibling of a counted code 95% yes, same 3-character
  category only 30%, neither 3%. So the scope is
  every billable code that is a sibling of, or shares a category with, a counted code for
  the same observation, and nothing wider: `crosswalk/neighbour_pairs.tsv` (8,804 pairs,
  written once by `tool/neighbour_census.py` and committed; never rerun without telling
  Grey the count first). Claude read every pair into `crosswalk/neighbour_reads.tsv`
  (rules by code prefix and name, read by `tool/neighbour_reads.py`; every pair must match
  a rule and every rule a pair). Every sibling and every same-category yes or unsure goes
  to OpenEvidence; a same-category clear no is written decided no, "decided by"
  `neighbour_reads.CLAUDE_NO`, and not asked. The reads file is re-applied on every rebuild, so a
  corrected read reaches the sheet; only OpenEvidence's own answer to a row is kept over it. After this, new codes come only from the
  yearly ICD-10-CM update (FY2027 adds 190 billable codes not in UMLS 2025AB) and from
  CDSi releases that add conditions.
- OpenEvidence 2026-12-18, pastes 001-020 of the final round (2,393 rows, 92 no;
  `oe_answers/paste-001-020-immunocompromised-pregnant-icd.tsv`). 003 immunocompromised now
  also counts MDS (D46.22, D46.9, D46.Z), D47.1, PTLD D47.Z1, constitutional aplastic anemia
  D61.09, chemotherapy cytopenias D61.810 and D70.1, D70.0, cyclic neutropenia D70.4, HLH
  D76.1, graft-versus-host disease D89.810-813, ALPS D89.82, and T86.89-, T86.9- and Z94.89
  (T86.89- includes pancreas). D84.1 complement deficiency is not 003. 007 pregnant: every
  antepartum chapter-15 code is yes; labor, delivery and puerperal codes (O42.0-, O42.1-,
  O61-O75, O86.04, O90.3) and O36.4XX0 (death of the only fetus) are no. 011: Z96.20
  unspecified otological implant is not a cochlear implant.
  Pastes 021-040 except 028 (607 rows, 155 no; `oe_answers/paste-021-040-liver-heart-drugs-kidney-icd.tsv`):
  016 adds I27.89; 027 adds J45.990 exercise-induced bronchospasm; 032 dialysis is N18.6 only
  (not N18.5, I12.0, I13.x); 114 ESRD adds I13.2 (ACIP's group includes predialysis). 040
  illicit drug use: abuse and dependence yes, remission no, F11.9- F13.9- F19.9- "use,
  unspecified" no (can be prescribed use), cannabis and inhalants yes. 043 alcoholism: F10.9-
  yes only for withdrawal, psychosis, amnestic disorder and dementia.
  Pastes 041-050 (591 rows, 70 no; `oe_answers/paste-041-050-lymphoma-cancer-ild-dementia-thal-cvd-icd.tsv`)
  and 051-060 (422 rows, 47 no; `oe_answers/paste-051-060-cvd-substance-use-mental-health-icd.tsv`):
  every tentative answer held except F06.1 catatonia, not 208 (judgment call: neither a mood
  nor a schizophrenia-spectrum disorder by itself). 208 is mood (F30-F39) and schizophrenia
  spectrum (F20-F29) plus F06.0/F06.2/F06.3-; anxiety, phobia, stress and adjustment
  disorders (F40-F43, incl. F41.8, F43.21, F43.23) are no. 207 is every F1x.1- and F1x.2-
  code. HbS/beta-thalassemia (D57.4-) is 205. O99.4- is not 206.
  Pastes 061-075 except 066 (524 rows, 206 no; `oe_answers/paste-061-075-mental-lung-diabetes-neuro-immuno-icd.tsv`):
  208 excludes F43-F98 (personality, developmental, ADHD, tic disorders). 214 COPD adds J41.-
  chronic bronchitis and J44.89, not J47 bronchiectasis; 215 emphysema is J43 only. 253 needs
  moderate or severe persistent asthma in the title. 256: E08.21/E08.22 yes, E08.29 no. 257:
  E66.2 yes, pediatric Z68.54 no. 266: every E10 and O24.0- code. 285 and 260: G61.0
  Guillain-Barre (acute), G72.1, G72.2, G72.81, G72.89 no. 262 frailty: R41.81 no. 003 now
  counts plasmacytoma (C90.2-, C90.3-, an inference), every C96 except C96.6 unifocal LCH, and
  E70.338; C80.1, B54, B97.3- and Z94.5/6/7/9 no.
  Pastes 028, 066, 076-083 (467 rows, 185 no; `oe_answers/paste-028-066-076-083-drugs-neuro-preg-liver-heart-lung-icd.tsv`):
  040 illicit drug use excludes the six F15.9- codes caffeine diagnoses go to (F15.920, F15.929,
  F15.93, F15.980, F15.982, F15.99). 260 excludes nondystrophic myotonia (G71.12, G71.13,
  G71.19), G61.0, G72.3, G72.9, G73.7, M34.82, M35.03. 015 adds K76.82 hepatic encephalopathy.
  016 adds E85.81 AL amyloidosis, I27.9, Q25.41-43 and balloon pump T82.513/523/533; excludes
  T82.118, T82.128 (loop recorders) and unspecified T82.519/529/539/599. Open conflict: T82.593
  (balloon, other mechanical) was asked separately and answered no.
  Pastes 084-093 (263 rows, 145 no; `oe_answers/paste-084-093-lung-std-renal-neuro-allergy-icd.tsv`):
  017 excludes heart-lung and lung transplant complications (T86.3-, T86.81-; they are
  transplant). 029 adds A08.8. 076 adds E71.53, E71.540, E71.541 and G93.41 (while active);
  excludes E71.528, E71.529, E88.40. 101 adds T78.12- (egg, non-anaphylactic). Open conflict:
  paste 091 ruled the muscular dystrophies G71.00-G71.035 not 076 (ACIP's examples are seizure
  and encephalopathy disorders), paste 092 ruled G71.036/038/039 and G71.11 yes to match G71.09.
  Pastes 094-103 (255 rows, 126 no; `oe_answers/paste-094-103-immune-transplant-kidney-cancer-lung-icd.tsv`):
  146 adds D80.7; 148 partial T-cell adds every non-SCID combined code (D81.30, D81.39, D81.4,
  D81.5, D81.89, D82.3, D82.4, D82.8, D82.9); D81.9 (SCID NOS) and D81.32 (DADA2) are not 148.
  169 excludes Z04.41/Z04.42 (abuse ruled out). G13.1 is not 198 (benign neoplasms too).
  Pastes 104-113 (348 rows, 252 no; `oe_answers/paste-104-113-dementia-cerebro-substance-immuno-cvd-icd.tsv`):
  202 dementia adds G31.1 and F13.26; storage diseases and neurosyphilis without F02 are no. 206
  adds every F01 vascular dementia code, I67.83 PRES and H34.0- transient retinal artery
  occlusion; G45.4 transient global amnesia is no. 207 substance use disorder: remission and
  every F1x.9- use-unspecified code are no except F10.93- alcohol withdrawal. 216 adds
  D84.822; 246 adds D84.0 (leukocyte adhesion deficiency).
  Pastes 114-123 (470 rows, 63 no; `oe_answers/paste-114-123-cardiovascular-icd.tsv`): 254 counts
  every limb bypass-graft atherosclerosis code, type 2 MI I21.A1, I24.1, I27.89, left bundle-branch
  block I44.7, bi- and trifascicular block I45.2/I45.3, Q24.1, Q25.9, Marfan Q87.40 and arterial
  tortuosity Q87.82; excludes torsades I47.21, takotsubo I51.81, I5A, single-fascicle and right
  bundle-branch block, premature beats, and umbrella or unspecified devices T82.515/525/535 and
  T82.519/529/539.
  Pastes 124-133 (355 rows, 130 no; `oe_answers/paste-124-133-cvd-obesity-heme-neuro-diabetes-icd.tsv`):
  254 adds balloon pump T82.523/533/593, Z95.9 and the Z95 device codes; excludes T82.595 and
  T82.599 (filters, unnamed devices) and the residual vascular-graft and other-device codes. 257
  severe obesity is E66.813 and Z68.56 only (Z68.55 no). 258 adds D59.9 (chronic idiopathic
  hemolytic anemia); P61 neonatal codes no. 260 is G12.0 SMA type I and G80.3 dyskinetic CP only;
  other CP, paraplegia, myositis and Sjogren codes no. 263 adds diabetic Charcot joint (.610).
  264 and 265: every diabetic retinopathy code, resolved macular edema (.37X-) included; .39 no.
  Pastes 134-141 (283 rows, 79 no; `oe_answers/paste-134-141-diabetes-transplant-ig-preterm-neuromuscular-icd.tsv`;
  every ICD-10-CM row of the final round now answered): 265 adds .39, .59 and .622 (other eye,
  circulatory and skin-ulcer complications) for E10, E11, E13; .65 hyperglycemia no. 266 insulin:
  O24.414/424/434 yes; pre-existing diabetes in pregnancy (O24.1-/.3-/.8-) no without Z79.4. 269
  adds Z48.2- transplant aftercare; Y83 other operations and I25.810 no. 273 adds D80.0-D80.8
  except D80.7. 279 hemoglobinopathy: D58.0/.1/.8/.9 no. 280: P27.0 yes, P27.8 and P27.9 no.
  281 born before 32 weeks: P07.0- and P07.35-39 no. 285 adds E74.03-05, G12.0, G60.1, G61.81, G61.82, G80.3 and every M33 code
  except the amyopathic M33.x3. Open conflict: .618 other diabetic arthropathy under 265 is no for
  E10 and E13 (pastes 134, 137) but yes for E11 (paste 135, tie-break); resolved below.
- OpenEvidence 2026-12-18, second sibling-conflict question (13 code families answered both ways;
  36 rows reversed, `oe_answers/policy-2026-12-18-sibling-conflicts-icd.tsv`). The type of diabetes
  never changes the answer for one complication. An 'other' code takes the parent's answer only when
  the whole parent meets the observation; an 'unspecified' code is no when its specified siblings split.
  076: every muscular dystrophy (G71.0-, G71.11) no. 016: T82.593 yes; T82.119, T82.129, T82.198,
  T82.199 (unspecified or other cardiac electronic device, may be a loop recorder) no; A52.09 no
  (A52.03, A52.06 are the heart); I44.39 yes. 265 .618 no for every type. 263 .49 no. 161 and 256
  .29 no (diabetic CKD is .22). 254: every .59 yes, I47.10 yes. 040 every F19.9- no. 043 F10.988 no.
- 2026-12-18, ICD-10-CM FY2027 (the yearly step; Grey "just write the 71 pairs as one file"). UMLS
  2025AB holds FY2026, so `tool/icd10cm_release.py` reads CMS's icd10cm_codes_2027.txt (dated
  2026-06-01) into `crosswalk/icd10cm_fy2027.tsv`: 190 billable codes added, 30 retired. The sheet
  writer takes the added codes' names from it. `tool/release_census.py` applies the 2026-12-17
  neighbour rule to the added codes only: `crosswalk/neighbour_pairs_fy2027.tsv`, 84 pairs (8
  siblings). Their reads sit at the top of neighbour_reads.tsv with exact codes, so an older broad
  rule never reads a new code (Glanzmann, Brugada and Loeys-Dietz fell to old catch-all no rules).
  71 asked in one paste (`write_oe_code_questions.py --max-chars`); 13 same-category clear no
  (BMI under 20, C. difficile history, gender-transition history, intestinal-failure liver disease
  under the heart observations). Retired I42.0, I42.8, I49.8, D69.1 keep counting (older charts).
  OpenEvidence 2026-12-19 answered the 71 (66 yes, 5 no; `oe_answers/fy2027-paste-001-icd.tsv`):
  every tentative answer held except F64.A gender identity disorder in remission, not 075 (its
  inclusion term covers desistance), and I49.89, not 016 or 254 (I49.8's reason moved to I49.81
  Brugada; the rest resembles premature beats). Ectopic pregnancy without an intrauterine one is
  007 while it lasts. I49.82 bigeminy no. Retired I49.8 on older charts keeps counting (OE agreed).
- OpenEvidence 2026-12-19 policy answer (the last open question). Z85.6 -> 178; Z85.71 -> 179, 180;
  Z85.72 -> 179; Z85.79 -> 178, 179, 181 (policy `added_icd10cm`), with no time limit: ACIP names the
  diseases with no treatment-status qualifier and the four conditions only add pneumococcal and
  recombinant zoster vaccine (judgment call; never a live-vaccine contraindication). Pregnancy (007)
  ends no later than 42 weeks after its date: date + (42 - W) weeks, W the lowest gestational age
  the code allows (Z3A weeks; trimester 0/14/28; Z3A.49 a short grace), the earliest ceiling wins,
  onset preferred over recorded date; a later delivery, postpartum (O80, O82, Z37, Z39) or loss code
  ends it on its date; O00 without intrauterine pregnancy and O01-O03 about 6 weeks (design choice);
  O00 with intrauterine pregnancy and O07 follow the continuing rules; O04 and O08 are an end, not
  pregnant; nothing counts postpartum. Built 2026-12-19 (Grey "yes"): O01, O02, O03 (short) and O07
  (continuing) added to 007 (50 codes, `added_icd10cm`); `tool/build_pregnancy_rules.py` writes
  `generated_files/pregnancy_rules.dart` (weeks per code, end prefixes O01-O04, O08, O80, O82, Z37,
  Z39; Z3A.49 and O48.1 grace 2 weeks; O48.0 2 weeks; 'at or after 37 weeks', full-term and at-term
  titles 5 weeks; short codes are never grouped and never ended by an end code) from the sheet; `utils/pregnancy_period.dart` bounds every Pregnant
  observation (a record with no date at all stays open). Before, indications ignored dates and group
  contraindications too: a 2024 pregnancy still gave Tdap and blocked HPV. Now the Pregnant indication,
  the varicella birth-date exclusion and every group contraindication (Table 7-5, the vaccine-level
  test) check the observation's period at the assessment date. Other indications stay undated on
  purpose: a history keeps counting (the Z85 ruling). End codes are read in every system (Grey
  2026-12-19 "yes"; a birth recorded only in SNOMED CT or as a procedure ended nothing): SNOMED CT
  subtypes of delivery, cesarean, mother delivered, postpartum state, live birth, stillbirth,
  miscarriage, induced termination (disorder and procedure), evacuation of retained products and
  molar pregnancy, walked over live SNOMED links only (`umls_snomed.load_graph(active_only=True)`;
  retired links brought in 451 more, clavicle osteotomy and fetal aspiration among them), less
  tubal-ectopic miscarriage, recurrent miscarriage, one live birth from a multiple pregnancy and
  vanishing twin (359 concepts); CPT 2025 delivery, postpartum-care, abortion and obstetric
  anesthesia codes (40); ICD-10-PCS 10A0, 10D0, 10D1, 10E0; every system address HL7 Terminology
  lists; from Conditions, Procedures and Observations (a Procedure dated by its period's end, since
  a global obstetric code can span the whole pregnancy). Not done: a miscarriage or molar pregnancy
  coded only in SNOMED CT asserts no 6-week Pregnant window, where O01-O03 do.
- OpenEvidence 2026-12-24, built the same day (`oe_answers/engine-pregnancy-dating-recall-2026-12-24.md`,
  `v2-followup-2026-12-24.md`). Pregnancy counts to 42 weeks 6 days; an end code counts only 4 or
  more weeks after week 0. Observation 170 (onset of pregnancy) is gestational week 0, dated when
  not sent by `utils/pregnancy_dating.dart`: due dates (LOINC 11778-8, 11781-2, 11780-4, 53692-0 over
  11779-6), last menstrual period 8665-2, gestational age, Z3A (6-day range: RSV start uses the
  latest week 0, RSV end the earliest), SNOMED 248986005 less 14 days; trimester codes give only a
  lower bound (third: Tdap now, RSV confirm; second: Tdap within 91 days). Without a week 0, Tdap and
  RSV are "indicated, timing unknown" with no dates (before: Tdap fell due at birth). RSV past its
  window, or with a window wholly before CDC's maternal season, is not recommended, "Window closed;
  plan infant RSV antibody". Tdap keeps CDC's 36 weeks (CDC-REPORT.md finding 10) with a note.
  Recalled doses (immunization-origin recall, NIP001 04) count only for influenza, COVID-19 (not CVX
  213), PPSV23 and polio from 18; others are left out before evaluation. Partial doses
  (subpotent reason partial/partialdose) count only for rotavirus and LAIV; two same-day partials
  combine under five tests. Notes for the clinician travel as `outcome` warnings
  (clinical-check: recalled-dose-not-counted, recalled-live-dose, confirm-gestational-age,
  rsv-vaccine-in-pregnancy (2026-12-31), pregnancy-timing-unknown, tdap-in-pregnancy, partial-doses-combined, partial-doses-to-review).
  Moved 2023-UC-0051 (already ruled) to window closed.
  OpenEvidence 2026-12-25 (`oe_answers/engine-pregnancy-split-rsv-note-2026-12-25.md`): sources more
  than 6 weeks apart are one pregnancy in conflict when the older is a gestational-age or Z3A
  record made after the newer pregnancy's conception (week 0 + 14 days), or a due date entered at
  14 weeks or later; otherwise two pregnancies ("Confirm the pregnancy due X ended"). The RSV note
  drops the 7-day gate: it fires when a source's range never gives the top source's state today
  (before, inside, after the window); RSV is then forecast only on the dates all sources allow, or
  with no dates when none do. The 7-day disagreement is its own note (pregnancy-dates-disagree).
- OpenEvidence 2026-10-21, transplant codes: the three transplant observations are nested.
  Every billable T86/Z94 code (91) is ruled: bone marrow / stem cell -> 004 + 269; named
  solid organ, incl. Z94.83 pancreas (islet counts) -> 157 + 269; unspecified (T86.9x,
  Z94.9) and other tissue (T86.89x, Z94.89) -> 269 only; skin, bone, cornea -> none.
  D82.1 DiGeorge -> 148 only (complete DiGeorge needs immunologic evidence). NLM's map
  reaches none of the 75 added pairs, so they live in the policy's `added_icd10cm`
  section; `write_review_sheet.py` writes them onto the sheet decided yes and refuses a
  key the derivation already reaches. Z94.89 under 269 reverses OpenEvidence 2026-10-19
  ("corneal or tissue graft"): cornea has its own code, Z94.7.
- OpenEvidence 2026-10-21: CDC lists SNOMED 77128003 DiGeorge sequence under both 147 and
  148; that is the concept spanning the spectrum, not every patient having both. Graded
  'narrower' under 147 in `code_grades`, so the code asserts 148 only. A CDC SNOMED code
  graded 'narrower' or 'relatedto' is also no longer a root for the ICD-10-CM derivation
  (`derive_icd10_observation_rows.asserting_roots`).

- 2026-12-27, found by sending every CDC case through HL7 version 2 as well (V2-PLAN.md step 3):
  vaccine-level contraindications (Table 7-6) were tested against today's date, not the
  assessment date, so a dated pregnancy did not contraindicate LAIV
  (`models/vax_series.dart`, `test/vaccine_contraindication_date_test.dart`); CDC's VXC codes
  under the PHIN VADS URI that HL7 Terminology's NamingSystem CDCLocal lists matched nothing
  (`_systemAliases`, `test/cdc_local_system_alias_test.dart`); Chikungunya had no vaccine group
  CVX (`vaccineGroupCvx`, now checked against CDC's VG table in `test/cdc_tables/VG.txt` by
  `test/vaccine_group_cvx_test.dart`).

- 2026-12-27 (Grey "yes"), the rest of OpenEvidence's 2026-12-22 ruling on CDC's IIS value sets
  (`oe_answers/v2-condition-codes-2026-12-22.md`, V2-PLAN.md step 3b). ConceptMap equivalence
  `inexact` is "possible, verify": a Condition or allergy record gets a verify verdict
  (`VerifyReason.possibleMatch`, issue code record-to-verify), never an Observation, Procedure or
  medication record; the closure carries inexact roots too. Policy `cdcphinvs` holds CDC local
  codes CDC's Coded Observations omit (VXC15 028, VXC19 080 inexact, VXC23 030, VXC26 076
  inexact); `snomed` gains 018/019 inexact (hepatitis A/B disease) and 112 (402306009). VXC23
  counts on its own date only (`countsOnItsDateOnly`), then re-check (`illnessRecheck`); a stated
  end (abatement) is kept, a missing onset falls back to recordedDate (`illnessPeriod`), and with
  no date at all it is `illnessUndated` (listed, never met) plus a note asking whether it is current. An end date alone is a
  date (current until it); an inactive, resolved or remission status with no end date makes VXC23
  and the acute-illness note say nothing (`conditionStatedOver`); with an end date the date decides. 81308009 on a pertussis
  record meets 079 when `reaction.onset` is within 7 days after a pertussis dose (v2 writes OBX-14
  there, never MSH-7). CDC reaction codes are non-allergic only on records naming a CVX; a Procedure
  or Observation coded with a CVX asserts no allergy observation.
  `cross_vaccine` adds every diphtheria CVX to 117 (R2); a vaccine record's notes skip 117
  (`crossVaccineObservations`). `allergy_rules` `exact_non_allergic` (VXC9-VXC15, 81308009, exact),
  `reaction_observations` (VXC15 028, 81308009 079 verify after pertussis), `gbs_after_dose`.
  `record_notes` -> `generated_files/record_note_codes.dart` (`tool/build_record_note_codes.py`):
  acute-illness-precaution, arthus-precaution (VXC25), mmr-thrombocytopenia-precaution,
  rabies-exposure. Measured before: fever, crying, collapse, convulsions, rash or GBS after a dose
  made the vaccine "allergy to verify".

- 2026-12-27 (Grey "yes"), end dates (`oe_answers/condition-end-date-2026-12-27.md`; CDSi gives an
  observation one date and no end rule, DEFPATIENT-012). A sender's Period.end includes its date; a
  Condition's abatement is the first day over; a month- or year-only end is the month's or year's
  last day (`VaxDate.tryFhirEnd`). `utils/observation_end_rules.dart`: allergy observations, 012, 013,
  028, 079, 209, 224, 225 and 278 last (an end never clears them; note ended-record-still-counts);
  transplants 004, 157, 268, 269 ignore an end; CALCDTINT-9 takes the latest start, and a 171 with
  only an end is the latest possible transplant date (note transplant-date-needed); ART (120) with
  no start, ended or not begun drops the ART series (note art-start-date-needed). Waiting periods
  after immune globulin, blood products, antivirals, antimicrobials and chemotherapy come from
  CDC's own contraindication text (`waitingPeriods`; an Immunization with an IG CVX asserts 125-129);
  immunosuppressive (158) and radiation (159) therapy block from 14 days before the start to 3 months
  after the end, with notes therapy-starting-soon (15-28 days before) and anti-b-cell-wait (158, 3-6
  months after), OpenEvidence 2026-12-28 (`oe_answers/therapy-wait-hiv-mmr-2026-12-28.md`). HIV (186)
  with no stated immune status (154, 155, 026) keeps a still-needed MMR or varicella series Not Complete
  with no dates, reason cd4-result-needed, ImmDS forecast status `conditional` ("Needed, on hold"),
  unless immune or complete (`utils/hiv_cd4_hold.dart`, `VaxAntigen._holdForCd4`; CDC mode only), with
  note hiv-cd4-unconfirmed; no CDC case checks MMR or varicella with plain HIV. Status Not Recommended
  was tried and dropped, measured 2026-12-28: with measles immunity (020) MMR read Immune and the mumps
  and rubella hold vanished; a health care worker's held risk dose hid behind the complete standard
  series. Not built: drug-specific waits (anti-B-cell 6 months, leflunomide, alemtuzumab, cladribine,
  steroid dose) and reading CD4 results; both need drug and lab codes mapped first.

- 2026-12-29 (Grey "yes"), a stem cell transplant (004) with no transplant date (no 171 with a
  start): OpenEvidence 2026-12-29 (`oe_answers/undated-transplant-hib-2026-12-29.md`), a deliberate
  departure from Table 6-17's 01/01/1900 (CDC-REPORT.md finding 16). `undatedTransplant`
  (`utils/observation_end_rules.dart`) gives the latest day the records allow the transplant (how is below). A Hib dose counts toward "Hib
  risk 3-dose series" only from that date plus the interval's minimum (6 months); otherwise it reads
  Not Valid, interval too short (no "undetermined" status exists). With that date 6 months or more
  before the assessment the forecast counts from it; otherwise, or with no dated record, the series
  is Not Complete with no dates, reason transplant-date-needed, ImmDS `conditional`
  (`VaxSeries._applyUndatedTransplant`, `ForecastReason.isOnHold`). A dose that did not count still
  puts the next 4 weeks later (the forecast only: CDSi's dose 1 has no interval from a previous dose,
  so a dose 11 days after an uncounted one can count). One rule dates a transplant record
  (`TransplantWhen`, `transplantWhen`, `transplantWhenOfCondition`): only a single date is the
  transplant's date (a dateTime, read as its last day when it has no day or month, or a period
  that starts and ends on one day), and only that makes a 171 with a start. Anything spanning days
  says only that the transplant was no later than its last day: a period, an onset or abatement
  age or age range (the last day of the upper age), a Condition with an abatement, the date on a
  004 record (its onset, else its recordedDate; never its abatement, the day the record was closed).
  Those travel as a 004 start or a 171 with only an end. `undatedTransplant`: with any 171 record,
  the latest day any of them allows, because a later record may be a later transplant ("If there
  was more than one transplant, time from the most recent"), and a 171 start is the transplant's
  date only when no 171 end is later (`observationEventDate`); when no 171 record gives a day, the earliest
  004 date. Until 2026-12-29 a 171 end stood in as the transplant date, so a dose the day after it
  counted. A record that starts and gives no end (a period with a start only, an age range with only a lower
  age) may be the most recent transplant and has no latest day: while one stands nothing counts
  and the forecast is held (it travels as a 171 ending on `VaxDate.max`). On a 004 Condition such
  an onset leaves the recordedDate only when that is not before the start. A date before birth
  says nothing. A Procedure's performedAge, performedRange and a performedString that is a date
  are read, for the transplant only. An age "older than" (comparator > or >=), as an onset, an
  abatement or a Procedure's age, has no upper age and "younger than" no lower one. A 171
  Condition's abatement is read whatever its status (active with an abatement is an R4B con-4
  error; the later day is kept; a period written the wrong way round, judged by the first day of its start, ends on its
  later day), and
  one that gives no latest day (older than, a range with a readable lower age and no readable upper age whatever the comparators, a
  period with no end, text that is not a date) leaves the record with none, as does
  an onset that starts after the abatement and gives no end. A Procedure
  sent with code 171 itself is read like any transplant Procedure. An age in days is one day, so it is a date. A start wholly before birth
  says nothing; a year or month that birth falls in is no earlier than birth. A 171 code sent as
  the value of an Observation is dated by that Observation.
  A 171 Observation's value[x] (dateTime, Period, or a string that is a date) is read before its
  effective[x]; only a yes (true, or a coding "Y" of HL7 table 0136 or 0532, as version 2 senders answer and date
  in OBX-14, or the 171 code itself) leaves effective[x], and only when every other coding, and
  the text (unless the 171 code stands alone), carries the same non-blank display as a coding that
  says yes (a version 2 alternate `1^Yes^L`); no list of codes meaning no or unknown could be
  complete. Cost, the safe side: a yes whose alternate has no display, or another display
  ("Affirmative"), is held. Any other value, or a
  dataAbsentReason even beside a date, means the record dates nothing. Version 2: HL7's map
  (cicada_v2/third_party/hl7-v2-to-fhir, OBX[Observation]) has no OBX-5 row for types ID and TS and
  makes no value from a repeated OBX-5, so the adapter keeps whatever a 171 OBX sent when the map
  made no value, whatever OBX-11 says: one TS that is a calendar date as that date (year, month or
  day), anything else as a string, which the engine reads only when it is a FHIR date (so a bare ID "Y",
  two dates, or a timestamp whose first component is not wholly a timestamp, is held, the safe
  side). The map itself still dates a DT, DTM, ST, TX or FT list with one empty member by the
  other, and converts a malformed DT or DTM ("2024.5") without the adapter's checks.
 Version 2:
  a 171 answer with no usable OBX-14 has no date (never the message date), under either address
  CDSi codes arrive by. Not solvable here: cicada stores nothing, so a version 2 sender that
  resends an undated 004 is dated by its latest message and never leaves hold (the safe side); and
  a later transplant known only from a 004 record is not told from the earlier one (a 004 date,
  onset or recorded, is only a day by which a transplant had happened; a problem-list entry made
  after the procedure is the usual case, so it never displaces a dated transplant). Text that is
  not a date ("March 2024") says nothing. The line between a date and a latest day: a year or a
  month given as the transplant date is a date ("month and year, or best estimate"; "An
  approximate year is enough"), so CDC's absolute minimum of 0 days applies from its last day; the
  same year sent as a period is a latest day and the 6 months apply. Whether 6 months should apply
  after a dated transplant too is the one open OpenEvidence question (OE-PASTE/001, 2026-12-29). Time zones are
  compared as written. Found on the way and fixed for every Condition
  (`period_of_condition.dart`): an onset age was read as the birth date ("44.0 years" is not an
  offset the date arithmetic reads); the unit is read from the UCUM code when there is one, weeks
  are read, a part of a year is whole months, an age past year 2999 gives no date, and a UCUM code
  that is not years, months, weeks or days gives none. Left as
  they were: an onset or abatement age on any other observation is the first day of that age, and
  a version 2 OBX-14 of a year or year and month is dropped for the records the adapter rewrites
  (they then take the message date); an OBX whose own code is 171 passes through and its partial
  OBX-14 is a date (its last day).
  The transplant series' forecast keeps its own dose number, dated or not (it no longer adds
  the routine series' valid doses). Note transplant-date-needed (written after the forecast, in
  `evaluateForForecast`) until 171 is dated or the series is complete. Since 2026-12-30 the routine Hib
  series is NOT forecast beside it: every standard Hib series names series group 2 as
  equivalent, so Table 8-14 rule 3 drops it while a risk prioritized series stands (and
  OpenEvidence 2026-12-29: "Do not default to the routine schedule").
  No chart code maps to 171 (0 map targets, 2026-12-29). 004 is reached by 12 ICD-10-CM codes
  (Z94.81, Z94.84, T86.0x, T86.5, D89.81x) and two SNOMED CT procedure codes with their subtypes
  (234336002, 23719005); no CPT or ICD-10-PCS code reaches it. A completed Procedure that asserts
  004 and is dated on or after birth also asserts 171 (`patient_for_assessment.dart`): with a
  start when performed on one day, with only an end when performed over a period, so two
  transplants are read by the later one (CALCDTINT-9); a transplant known only from a Condition
  is undated. In the both-ways test the version 2 side dates an undated record by the message
  (2026-12-22 ruling, R3), so the note's record-date sentence is left out of that comparison. With
  a dated transplant the data's absolute minimum of 0 days still makes a dose valid on the day of
  the transplant or any day after, at any age from the series' minimum (6 weeks less 4 days); that is asked of CDC in finding 16, not
  changed. Found by review, not fixed here: a Procedure
  234336002 reaches 004 only, where Z94.84 reaches 003, 004 and 269 (the 2026-10-21 ruling nests
  the transplant observations), so the two give different varicella answers.

### ImmDS Server

`bin/server.dart` runs a Shelf HTTP server implementing the ImmDS forecast operations:
- Accepts `POST /$immds-forecast` (CDC) and `POST /$immds-forecast-who` (WHO) with JSON or XML FHIR Parameters
- Returns FHIR Parameters with evaluations and recommendations
- Supports CORS for browser-based clients
- NIST FITS: forecasts pass (70 values correct, 0 errors over 22 cases, 2026-08-29). FITS evaluations have never matched — see Test Results.

### State Management

Uses Riverpod (non-Flutter) with `ProviderContainer` for managing:
- `patientForAssessmentProvider` — parses FHIR Parameters into VaxPatient
- `observationsProvider` — shared observation state across evaluation
- `seriesGroupCompleteProvider` — tracks series group completion across antigens
- `operationOutcomesProvider` — collects errors

## Code Style

Uses `very_good_analysis`. The CDSi supporting data currently implemented is **4.66-508** (Oct 2026). A weekly CI job (`.github/workflows/cdc-release.yml`, `cicada_generator/tool/check_cdc_release.py`) fails when CDC publishes a newer release. The logic specification is v4.6 (Dec 2024) — CDC versions them separately.

## Vaccine group forecasts come in a list

`ForecastResult.vaccineGroupForecasts` is
`Map<String, List<VaccineGroupForecast>>`. A single-antigen vaccine group gets
**one forecast for each best patient series** (Table 8-14): DEFFORECAST-012
makes a vaccine group forecast for exactly one series group, DEFFORECAST-016
gives it exactly one patient series forecast, SINGLEANTVG-1 gives it that
series' status, and the Chapter 9 intro says a patient "may end up with more
than 1 vaccine group forecast". `$immds-forecast` emits a recommendation per
forecast. Each carries `isRiskForecast`, `seriesGroupName`, `seriesName` and
`antigensNeedingDose` so a consumer can tell them apart.

Since 2026-12-30 that includes series that are Aged Out or Not Recommended:
every one of the 1,088 healthy cases and 324 of the 337 condition cases has a
vaccine group with more than one forecast (an infant has the routine
pneumococcal forecast and a Not Recommended one from the 50+ series). CDC's
"Vaccine Recommendation Category Determination.docx" (supporting data
4.66-508, read 2026-12-30) says so and leaves showing or hiding such a
forecast to the implementer. What the chart page and the app show is Grey's
decision (asked 2026-12-30); the engine and the reply carry all of them.

🛑 **The engine does not choose between them.** CDC's workbook records one row
per case and never says which series group it means, so the test harness picks
one via `collapseForComparison` in `cicada/test/cdc_row_collapse.dart`. That
rule is an artefact of CDC's file format and **must not move into `lib/`**. It
is duplicated into `cicada_generator/lib/cdc_row_collapse.dart` because another
package can import only `lib/`; `cdc_row_collapse_sync_test.dart` fails if the
copies drift.

## One answer to "which series speaks for the patient"

🔴 **2026-12-30.** From 2026-02-10 the FHIR reply, the chart page and the Flutter
app each took a dose's evaluation from the first prioritized series of the first
series group, while the engine's best patient series (Table 8-14) stayed private
to `forecast.dart`. Against CDC's rows the reply sent another status for 217 of
2,931 doses; the CDC suites could not see it because they passed a dose on any
series of any antigen.

- `ForecastResult.bestPatientSeries` holds Table 8-14's answer, computed once.
- `lib/forecast/reported_evaluations.dart`: `reportedSeries` / `reportedEvaluations`
  are the series behind each vaccine group forecast (FORECASTVG-1). The reply
  (one ImmunizationEvaluation per dose, disease and reported series; the id is
  `eval-<dose>-<disease>-g<series group>`, with a digest for the dose when that
  is not a valid R4B id, `evaluationId`), `cicada_ehr`, `cicada_flutter` and, through the
  reply, `cicada_v2` read only that. `reportedEvaluationsOfDose` is the one dose
  comparison for the CDC suites, `report_disputed_cases.dart` and `audit_case.dart`.
- `test/no_series_pick_outside_engine_test.dart` fails when code outside
  `lib/models/` and `forecast.dart` reads `prioritizedSeries`, `bestSeries`,
  `bestPatientSeries` or `.groups`; `test/reply_reports_best_series_test.dart`
  reads the serialized reply for all 1,425 cases.
- **Equivalent Series Groups names the equivalent group, one way, per series**
  (glossary Table A-1 page 110; Excel column "Series Groups"; Polio 4.65 change
  history). Until 2026-12-30 `forecast.dart` treated groups as equivalent when
  their series carried the same value, which made no standard and risk group
  equivalent in any antigen. Condition cases with two forecasts for one vaccine
  group: 202 before, 91 after (that day, while Aged Out and Not Recommended
  series were still dropped; 324 since). 237 standard forecasts in condition cases went
  (in none was the standard dose due at assessment while the risk dose was not; 25
  had earlier dates than the risk forecast, 2 of them still in the future:
  2018-UC-0002 MenACWY and 2016-UC-0043 HepB); one CDC forecast comparison
  changed, 2016-UC-0153's dose number (2 to 1, in its ruling).
  `tool/equivalent_groups_census.dart`, `tool/multi_forecast_census.dart`.
- A dose has one evaluation for each best patient series (section 4.4, page 38
  of the logic specification PDF, read 2026-12-30: a status "per dose per
  relevant patient series"), each reported under its series' name. A
  51-year-old with two infant PCV doses reads dose 1 valid under "Pneumococcal
  4-dose series" (Aged Out) and both doses "Not Valid, Age: Too Young" under
  "Pneumococcal 50+ 1-dose PCV series" (the forecast). CDC's row holds one
  status for a dose, so the suite passes a dose when one reported series of the
  row's series type carries it, and a forecast row when one of the group's
  forecasts matches it in every field.
- 🔴 The step that dropped Aged Out and Not Recommended series before Table
  8-14 (commit 2d594c7e, 2026-02-09) was in no specification and is gone for
  standard series. It existed because best series of one type were blended by
  Table 9-4, the MULTIPLE antigen table, which turned an infant's pneumococcal
  forecast Not Recommended. Grey 2026-12-30, furious: the spec and CDC's own
  document answered this, and it was patched for five review rounds instead of
  read.
- In-process scoring counts most valid doses (SELECTB-19) and closest to
  completion (SELECTB-5) for a series with no forecast date.
- NOT reachable in 4.66, guarded by the sweep in
  `test/reply_reports_best_series_test.dart`: a series group with no default
  whose started series are all Aged Out or Not Recommended selects no series
  (26 groups have no default; none has two such series for one patient in
  112,558 synthetic runs).
- Every evaluation step runs (Figure 6-1): a dose that fails age or interval
  still records its live virus conflict and vaccine reasons.
- KNOWN DEVIATIONS around Table 8-14, all in `forecast.dart`:
  (1) Two steps that go together, both labelled in code, both waiting on CDC
  (CDC-REPORT.md finding 20) and OpenEvidence (OE-PASTE/002): the
  no-valid-doses scoring takes only series on their first target dose
  (`VaxGroup.classifyScorableSeries`, against Table 8-5), and `_riskFallback`:
  when a RISK group's prioritized series is Aged Out or Not Recommended,
  another Not Complete risk series of the group stands in. Cause, established
  2026-12-30: "Meningococcal ACWY risk 2-23 month" (priority A) has no upper
  age of any kind in CDC's data and no series preference, so by the letter it
  is scored for every risk patient, ties "risk 2-dose series" and keeps the
  priority B "risk 1-dose series" out. The letter moves 4,262 of 42,193
  synthetic runs onto the infant series and makes CDC rows 2016-UC-0114,
  -0123, -0128, -0129 differ (`cicada_generator/results/
  meningococcal_risk_letter.patch` and `.tsv`). The same shape as the removed
  2016-UC-0198 workaround, except that here the letter contradicts four CDC
  rows and ACIP's 8-week interval; do not remove either step alone.
  (2) `_setAside`, rule 3 only: a risk series that is Aged Out, Not Recommended or
  indicated by a pregnancy that cannot be dated (Not Complete, no dates) (it
  is itself best, rule 2) does not remove the routine series of an equivalent
  group (a woman over 75 with an undated pregnancy record would lose the RSV
  75+ dose; found by `tool/dismissed_risk_census.dart`). Adds a forecast, never
  removes one. An undated pregnancy series also yields to another Not Complete risk
  series of its own group (`_riskFallback`): a woman of 65 with heart disease keeps
  the RSV 50-74 dose (outside review, 2026-12-31; main loses it). There the one
  forecast replaces the pregnant series' and the 75+ one, and whenever she is
  recorded as pregnant now (dated or not) the engine's RSV 50-74 forecast names only the
  vaccine both series prefer (CVX 305 Abrysvo; the FHIR reply still lists the group code
  304 first, and version 2 sends only the group code), with the pregnant series' guidance
  and `pregnancyCaution` on the forecast (Abrysvo only, 32w0d to 36w6d: the label), shown
  on both cards and sent as the note rsv-vaccine-in-pregnancy, plus the reason pregnancy-timing-unknown when
  undated (`_limitedByPregnancy`; ours, not CDSi's). Whether that dose should be given at
  all early or late in a dated pregnancy is asked of OpenEvidence (OE-PASTE/003). CDC-REPORT.md finding 19.
  (3) a contraindicated series the patient is too young to start is not best.
  (4) with no best series a forecast is still made when every group's
  prioritized series is Aged Out, Not Recommended or Contraindicated.
  `test/no_best_series_forecast_test.dart`.
- Fixed 2026-12-31 from chapters 7 and 9 (the first four were the same on main): a
  single-antigen forecast that is not Not Complete has no dates, dose number,
  vaccines or antigens needing a dose (sections 7.4 and 7.5); a Contraindicated
  series carries Table 7-10's reason; a vaccine group forecast carries the reasons
  of all its series (`forecastReasons`, FORECASTVG-7; `forecastReason` is the
  first); a multiple antigen forecast recommends the vaccines of every series that
  needs a dose (FORECASTVG-9). A multiple antigen forecast reads dates, dose number
  and vaccines from the series that need a dose WHATEVER its own status: a child
  allergic to pertussis vaccine is Contraindicated for DTaP/Tdap/Td with the
  diphtheria and tetanus dates on it (for some hours that day they were dropped).
  One multiple antigen forecast per series group (DEFFORECAST-012), not per series
  type: MMR risk groups 2 (infant travel, outbreak) and 3 were blended.
- Dose numbers come from the forecast's own series (FORECASTDN-1, -2). Until
  2026-12-31 a patient with a risk and a standard series got the count of doses
  valid in either plus 1, in no rule; without it six CDC rows differ, in the dose
  number alone (CDC-REPORT.md finding 21). Do not put it back.
  `test/vaccine_group_forecast_rules_test.dart`.
- Scoring, 2026-12-31 (`VaxGroup`, `test/series_scoring_test.dart`, one test per
  condition): the forecast finish date is the earliest date plus the latest minimum
  interval of the remaining doses (SELECTB-12; until then it added a field no series
  has, so it was always the earliest date); a series with no finish date is not
  completable and cannot finish earliest (SELECTB-3, -11); an n/a cell of Tables 8-9
  and 8-11 gives its points to every series that meets the condition (it was scored
  0, which the tables write where they mean it). Over 42,193 synthetic patients the
  changes together move nothing; the finish date alone moved 22 HepB forecasts.
- Still open: "can start earliest" (SELECTB-14) reads the seasonal start date; the
  specification defines no "start date" (CDC-REPORT.md finding 20, with the reading
  of SELECTB-12 and of n/a).
- WHO mode, 2026-12-31: alternative schedules (PCV 2+1 and 3+0, rotavirus RV1 and
  RV5, HPV 1-dose and 2-dose) are one series group, as in CDC's rotavirus data; as
  two groups each patient got two forecasts and a finished child was still due the
  other schedule. The 1-dose HPV series is not a default: with it as default an
  unvaccinated 25-year-old got the 1-dose series. The workbooks had CVX 116 and 119
  the wrong way round (116 is pentavalent RotaTeq), so two RotaTeq doses read as a
  complete RV1 series. `test/who_series_group_test.dart`. An infant with one PCV
  dose is forecast on 3+0 (it finishes earlier), one with none on 2+1.
- 🔴 WHO data, `WHO-DATA-AUDIT.md` (against WHO Tables 2 and 3 of December 2026):
  the safety rows (contraindications, wrong SNOMED and CVX codes, early measles
  doses, hepatitis B, influenza, oral polio conflicts) were fixed 2027-01-01
  (`test/who_safety_test.dart`). The rest (8, 11 to 19, 21 to 24; 22 is ICD-10 codes and 24 medicines reaching nothing) are not. Do not
  rely on `ForecastMode.who` until they are.
- WHO mode reads CDC mode's reviewed chart code map and asserts only observations
  the WHO schedule lists. WHO data uses CDSi's observation numbers for what CDSi
  names, 1010 and up for the rest. 1072 to 1076 (symptomatic HIV; current blood or
  metastatic cancer; immunodeficiency not known to be mild; thymus disorders; mild
  primary immunodeficiency), and a few codes the map lacks for 004, 148, 153, 157, 158, 159, 168, 186,
  come from `crosswalk/who_observation_codes.json` ->
  `who_snomed_word_search.tsv` (concepts outside the trees, found by word with
  `tool/who_snomed_word_search.py`, each decided by hand; rerun it after a SNOMED
  release) -> `tool/build_who_observation_codes.py` (`--fetch` rereads SNOMED subtypes; read the
  `.tsv` it lists them in after any change) ->
  `generated_files/who/who_observation_codes.dart`.
  `cicada/tool/who_contraindication_sweep.dart` lists any due forecast that names no
  vaccine (only typhoid with a toxoid allergy, 2027-01-01). To edit
  the WHO data by script, change `lib/generated_files/who/*.json`, then
  `dart run lib/write_who_workbooks.dart --from-json` (stops unless every workbook
  parses back the same), then `main.dart --who`.
- An Observation coded as a condition and answered no (false, a coded no, the word, or a
  negative interpretation beside a value that says neither yes nor no) asserts nothing, in both modes (`observationSaysNo`, 2027-01-02; 171
  keeps its own reading). Before, "HIV infection: negative" counted as HIV. LOINC 82810-3
  answered Pregnant in any form is 77386006 (IPS's example asserted nothing before). Unknown is
  not read as no, any yes in the value (or a value naming the condition) beats a no beside it, an
  interpretation of N is Normal, and for 074 and 243 (negative
  findings themselves) only a plain no denies. Words in a display or in text are read by
  `_wordSays` and `_codingSays`: text that opens with "yes" is a yes whatever comment
  follows, unless the whole comment denies it ("Yes, no longer pregnant" is neither; "Yes, delivered" is a yes).
  Do not add comment words that take a yes back: each one tried lost real pregnancies.
  A no with words beside it, in the text or in the display of a published or local code, is a
  no only when every one of them opens with a listed denial (`_denies`) and every comment after
  a bare "No" is a listed one (`_plainComment`). A wording missing from those lists withholds a
  vaccine and never offers one; do not add a list of ways to say there is no answer.
- WHO mode: a record with the engine's own code and a chart code is read as two records
  (`recordParts`, 2027-01-02), so the own code neither hides the chart code nor lifts its
  allergy, remission or end rules; the general-code exceptions are listed there. CDC mode:
  the own code stands alone. `who_safety_test.dart` checks every own code beside every kind
  of chart code.
- WHO mode: a risk series stops once every record of its observation has ended, except
  lifelong ones; one yet to start counts (`applicableIndications`, `_hasEnded`). An end
  date on HIV or a primary immunodeficiency is ignored for indications and
  contraindications alike (`whoLastingCodes`, by chart code, for every record type; `VaxObservation.endIgnored`;
  the list and its reasons: `_lasting` in `who_observation_codes.json`); CDC mode reads indications undated, as before.
- FORECASTRECVAC-1 (`VaxSeries._recommendVaccines`, 2027-01-01, both modes): a forecast
  names no contraindicated vaccine and none outside its age on the forecast dates.
  Until then the filtered list was computed and dropped: an infant with a severe
  diphtheria toxoid allergy was recommended PCV15 and PCV20. CDC-REPORT.md finding 22:
  the rule tests age on the earliest date, so an overdue adult dose can name none.
- Table 8-3's fifth rule takes the default series of the group, scorable or not
  (SELECTB-7 defines default on a relevant series; until 2026-12-30 it looked among
  scorable series only), so a child who started Hib and aged out reads Aged Out
  from "Hib start at 2 months 4-dose series" with both doses evaluated. The same
  letter answers a Contraindicated group that has a default (SELECTB-16: it is not
  in-process), so the finding 17 deviation in `classifyScorableSeries` is reached
  only by groups with no default (Japanese Encephalitis, Meningococcal B, risk
  groups). Cost of the letter: the default may read a dose not valid that another
  series reads valid (fractional-IPV adult; contraindicated 19-year-old with one
  HepA dose). Whether the default must be scorable is asked of CDC in finding 17
  (not sent). SELECTBEST-2's tie-break now reads Series Preference (it read Series
  Priority, and a tie went to file order); CDC's preference 10 (HepB Twinrix
  4-dose) was parsed as none, and an unknown number now stops the build.
  `test/series_selection_test.dart`.
- NOT changed, the table's letter: a patient whose only valid polio dose was
  fractional IPV reads Aged Out at 18, the dose not valid from the default series, though "Polio adult catch-up series" is Not
  Complete (section 8.1 keeps only standard series with a valid dose; same on main).
- A contraindicated antigen runs selection (8.1 to 8.7, SELECTB-24). KNOWN
  DEVIATION: a contraindicated series with a satisfied dose is classed
  in-process (CDC-REPORT.md finding 17); the minimum age to start gate reaches
  contraindicated series too.
- Three rows became visible disagreements (2016-UC-0077, -0084, -0133;
  2023-UC-0049 was a fourth for some hours and CDC's row was right:
  CDC-REPORT.md finding 18, not yet sent, not reviewed by
  OpenEvidence). `tool/case_series.dart <case> <antigen>` prints every series.

- The CDC suites pass a row that ONE of the patient's forecasts matches, so
  `test/forecast_sets.tsv` records every forecast for each row's vaccine group and the
  suites fail on any change (written by `tool/write_forecast_sets.dart`; it is our own
  output, so read each changed line against Table 8-14 before recording it). An outside
  review found it 2026-12-31: a false "Complete" forecast in every group had failed only
  3 of 1,425 cases. FORECASTVG-4 has no test: no patient found has two different latest
  dates in one forecast (8,438 synthetic patients, both modes).

- The chart page and the app show "Still needed: Diphtheria, Tetanus" with the dates
  on a Contraindicated DTaP/Tdap/Td card (until 2026-12-31 both, and the reply's dose
  number, were shown only on a Not Complete forecast). SELECTB-7 in `getScorableSeries`
  changes no result found in 42,193 synthetic patients (`series_selection_test.dart`
  builds the group by hand).

## Check every package, not the one you have open

```bash
./tool_check_all.sh    # every package: cicada, cicada_ehr, cicada_flutter, cicada_generator
```

🛑 `dart analyze` in one package cannot see the others. `64bd94f5` changed a
type on `ForecastResult`; cicada and cicada_generator were checked, and
**cicada_flutter did not compile for four commits** — 8 analyzer errors, and
`flutter test` could not run. It surfaced only during an unrelated dependency
bump. Run the script before claiming a change is clean.

## Test Results

Both suites compare against CDC's expected results and both must be run before
and after any engine change — from `cicada/`, with absolute paths:

```bash
dart test                            # every case passes — run THIS
dart run test/healthy_test.dart      # 1,088 cases (1 ruled)
dart run test/condition_test.dart    #  337 cases (34 ruled)
```

🔑 **The 35 rows the project has ruled against are in `test/rulings.dart`**,
each with where the ruling is written (CDSI-OE-ADJUDICATED.md by section,
CDC-REPORT.md by finding, CDSI-DISPUTED-CASES.md). A ruled case asserts the
ruling: the engine must differ from CDC's row in exactly the recorded way. If
it comes to match the row the ruling is stale and the case fails until the
entry is deleted; a new difference fails as a regression. Nothing is skipped,
so `dart test` is green and CI (`.github/workflows/ci.yml`) gates on it. Both
suites share one comparison, `test/cdc_suite.dart`.

🛑 **Run `dart test`, not files by name.** Running only healthy and condition by
name hid four failures in `forecast_test.dart` — a stale weaker duplicate of
`healthy_test.dart` — for an entire session.

🔴 **The condition denominator is 337, not 777.** The workbook carries 439 empty
rows after its last real case; those loaded as test cases, matched no
expectation, asserted nothing and were counted as passes. Fixed in the generator
2026-08-25; both suites now fail if any case has no id or no expectations.

- **Healthy (v4.47 cases, 4.66-508 data — versions match, so this is the gate; 1,088 cases).**
  Its 1 failure is `2018-0022`, a dose-**evaluation reason label**, not a forecast.
🔴 **One of the 35 ruled rows is a deliberate non-conformance** — `2016-UC-0198`. Rules that had made them pass existed in **no CDSi
specification** and were removed. **Do not "fix" them.** Before any engine
change run `python3 tool_check_spec_citations.py` from `cicada/`: every
decision-bearing function must name the rule it implements, and it exits
non-zero if one does not. It runs by itself after every edit to an engine file
(`.claude/hooks/check_spec_citations.py`) and inside `tool_check_all.sh`.

Two more project hooks (2026-09-19): every edited `.dart` file is analyzed on the
spot (`analyze_edited.py`, ~0.5 s), and when Dart under `cicada/lib` or `cicada/test`
changed since the last pass, the reply cannot end until 56 fast tests pass
(`fast_tests_on_stop.py`, ~27 s). The 1,425-case CDC suites stay in `tool_check_all.sh`.

- **Condition (v4.6 cases, Sept 2025).** Version-mismatched by construction:
  several failures are cases written against supporting data CDC has since
  changed. Movement in this suite is the signal, not its absolute number.
- ⚠️ `test/cicada_test.dart` asserted **nothing** — zero `expect()` calls — and
  `test/forecast_test.dart` was a weaker duplicate of `healthy_test.dart`. Both
  deleted 2026-08-25. The "1010/1014 (99.6%)" that used to sit here came from
  the first of them — do not quote it.
- **FITS (external)**: **forecasts only.** 22 cases run 2026-08-29: **70
  forecast values correct, 0 errors.** **Evaluations have never matched** —
  every vaccination event comes back `Assessment: NO_MATCH` with 0 correct,
  including 2026-02-23 runs that predate all current work. 🛑 **The old
  "167/169 (98.8%)" counted forecasts only — do not quote it as an overall
  score.** The response was checked element-for-element against the ImmDS
  canonical `Parameters-parameters-out-example.json` and matches, including the
  OperationDefinition's `evaluation` 0..* / `recommendation` 1..1 parameter
  names. Four candidate causes were tested against FITS and **falsified**:
  targetDisease coding order (NO_MATCH with CVX first *and* with SNOMED first),
  `date` semantics, the `seriesDoses` choice type, and missing `id`/`meta`.
  Each was a real defect and was fixed anyway. The remaining cause is inside
  the FITS connector — **ask NIST rather than reshaping the response further.**
  Located in FITS's source 2026-12-28 (usnistgov/cds-base, `TranslationUtils.java`;
  PAPER-DRAFT.md Methods): the R4 connector leaves an evaluation's vaccine unset
  (the `setAdministred` block is commented out), so no evaluation can match; and
  it reads series status from `forecastStatus.coding[0].code` against texts like
  "not complete" and "aged out", which hold only three ImmDS codes (complete,
  immune, contraindicated). In FITS an "error" is a differing earliest date,
  recommended date, series status or evaluation; a differing dose number,
  past-due or latest date is a "warning"; anything it cannot read is
  "incomplete" and does not count. Follow-up for the FITS group:
  `NIST-FITS-POST-2.txt` (not posted).
  FITS maintainers 2026-12-21: AART-HepA-2 expectation is wrong and will be fixed,
  AART-CONF-5 "ditto"; "-" dose numbers are a FITS default to be removed; series
  status: maintainer "believes" ImmDS ForecastStatus, unverified on R4 (we already
  send it first, so this is still open);
  evaluations and the export button are with their developers. AIRA 2026-12-22:
  AART tests HL7 v2 only, not FHIR; standalone forecasters go through Product
  Testing and Validation (contact: AIRA technical analyst who replied).

⚠️ **"Verified as version mismatch" was too strong, and it cost us.** That line
went unquestioned for months and hid a real engine bug: `selectSeries
.minAgeToStart` was parsed and never read, so "RSV 75 years+ 1-dose series"
applied to infants and forecast them at **birth date plus 75 years** — a
5-day-old with cystic fibrosis included. Fixed 2026-08-18.

**Adjudicate the remaining failures per case, not as a block.** Cases whose
supporting data has genuinely moved under them (observation codes retired, an
RSV season rolled forward, a licensed minimum age lowered) are written up with
CDC's own row and the clinical question in
`cicada_generator/lib/crosswalk/oe_policy_questions.md` (pasted to OpenEvidence
one file at a time from `OE-PASTE/`, listed in `CHART-CODE-OE-QUESTIONS.md`); anything we
conclude CDC got *wrong* goes in there too, for outside adjudication, rather
than being silently conformed to or silently ignored.

## Critical File Access Rules

**NEVER recursively list or read:**
- `cicada_generator/lib/Version_4.66-508/` — Large CDSi XML/Excel source files
- `cicada_generator/lib/WHO/` — WHO source data files
- `cicada_generator/lib/generated_files/` — Large intermediate JSON files
- `cicada_generator/lib/test_cases/` — Test case data files

**Safe to read:**
- `cicada/lib/**/*.dart` — All source code
- `cicada/test/*_test.dart` — Test logic
- Config files: `pubspec.yaml`

# WHO data audit, 2026-12-31

All 22 WHO antigens, the contraindications, the live-vaccine conflicts, the
vaccine codes and the observations in `cicada_generator/lib/WHO/`, read against:

- WHO summary Table 2 (children and adolescents) and Table 3 (interrupted or
  delayed), both "updated: December 2026", from
  cdn.who.int/media/docs/default-source/immunization/immunization_schedules/immunization-summary-table-{2,3}.pdf,
  read whole 2026-12-31. Table 1 (all
  ages, same date): its grid and every sentence not in Tables 2 and 3 read; no conflict
  with the rows below. It suggests 60 years for older adults (75 or 80 for the oldest).
- CDC's CVX list (www2a.cdc.gov ... cvx.txt), read 2026-12-31.
- SNOMED CT displays from tx.fhir.org, 2026-12-31.

"Run" means a made-up patient was put through `ForecastMode.who` and showed it.

**2027-01-01: rows 1 to 7, 9, 10, 20 and the vaccine codes are fixed**
(`cicada/test/who_safety_test.dart`, each test seen failing first; an outside
review of the first version found more, its tests are the group "reviewed"; the edit is `cicada_generator/tool/who_safety_2027_01_01.py`).
Rows 8, 11 to 19 and 21 to 24 are not.

## Wrong for a patient

| # | Our data | WHO | Seen |
|---|---|---|---|
| 1 | No antigen has any contraindication | Live vaccines avoided in pregnancy and severe immunosuppression; rotavirus not after intussusception or in severe immunodeficiency; yellow fever not under 6 months; and others (Table 2 notes 7, 8, 9, 11, 21) | Data: all 22 empty |
| 2 | SNOMED 365861007 means both hepatitis B immunity and measles immunity. It is "Finding of immune status" | - | Run: child reads Immune for hepatitis B |
| 3 | SNOMED 161152002 means five things (lives in a meningitis, JE, yellow fever, cholera, typhoid area). It is "Social problem" | - | Run: "Social problem" makes five travel or area vaccines due |
| 4 | SNOMED 170497006 means high rabies risk. It is "Isolation because of infection" | - | Data |
| 5 | A measles dose from 6 months counts as dose 1 | Under 9 months it is supplementary (MCV0); MCV1 and MCV2 still follow (note 8) | Run: 6 and 10.5 months reads Complete |
| 6 | Hepatitis B dose 3 not before 24 weeks | Birth dose, then with the first and third DTP, at least 4 weeks apart (note 2) | Run: birth + 6, 10, 14 weeks reads dose 3 due |
| 7 | Influenza: a dose every 4 weeks for ever | One dose a year; two, 4 weeks apart, only for a first-time child of 6 months to 8 years (note 24) | Run: adult due again 4 weeks after each dose |
| 8 | Polio: 4 doses of any product complete it | 3 bOPV and 2 IPV (note 3) | Run: 4 OPV and no IPV reads Complete |
| 9 | Oral polio and MR conflict for 28 days | OPV any time before or after measles, rubella, yellow fever vaccines (notes 8, 9, 21) | Run: MR a week after OPV not counted |
| 10 | Oral polio and RV1 conflict for 28 days | "may be administered simultaneously with other vaccines"; no spacing rule found in Tables 2 or 3 | Data |
| 11 | Rotavirus stops at 8 months for later doses and never for dose 1 | To 24 months (note 7) | Run: 10-month-old Aged Out; a 30-year-old due |
| 12 | Hib: 3 doses at any age under 5 | One dose if the first is after 12 months (note 5) | Run |
| 13 | PCV: 3 doses at any age, adults included | Started at 12-24 months: 2 doses; 2-5 years: 1 dose; no recommendation over 5 years (note 6, Table 3) | Run: 3-year-old due dose 2; 30-year-old due |
| 14 | HPV from 21 years: 2 doses | 1 dose for all licensed older ages; 2-dose interval at least 6 months (ours accepts 5) (note 10) | Run |
| 15 | JE live: 2 doses, coded 39, which is an SC vaccine CDC does not call live | Live: 1 dose from 8 months; inactivated: 2 doses, 4 weeks apart, from 6 months (note 15) | Run |
| 16 | COVID-19: from 12 years, 2 doses 3 weeks apart | High-risk groups from 6 months, at least one dose a year, preferably two about 6 months apart (note 22) | Data |
| 17 | DTP doses 1-4 allow only children's vaccines at any age; 6 doses at any starting age | From 7 years only Td, and only acellular pertussis; started in adolescence, 5 doses; started at 1-7 years, 0, 1, 6 months (note 4, Table 3) | Run: 10-year-old and 30-year-old due infant series; vaccine list from data |
| 18 | Pertussis booster has no upper age | 1-6 years (note 4) | Data |
| 19 | Hib booster 8 weeks after dose 3 | At least 6 months (note 5) | Data |
| 20 | Pregnancy, health workers, immunocompromised and chronically ill people (1020, 1022, 1023, 1024) had no chart code, so influenza, COVID-19 and the immunocompromised HPV schedule were never due from a chart | Groups WHO names for them (notes 10, 22, 24) | Run: adult with diabetes, no influenza forecast |
| 21 | Age groups (1021, 1025, 1026: young children, older adults) still have no chart code, so age alone never makes influenza or COVID-19 due | Notes 22 and 24 | Data |
| 22 | ICD-10 codes (`http://hl7.org/fhir/sid/icd-10`, not -CM) reach no observation at all, so a chart coded in ICD-10 gets no contraindication | Countries that use WHO's ICD-10 | Run: B24, outside review 2027-01-01 |
| 23 | HPV when immunocompromised or HIV-infected: dose 2 accepted at 4 weeks, recommended at 2 months | "at least two HPV vaccine doses (minimum 6 months interval)" (note 10) | Run |
| 24 | Medicines sent by RxNorm code (methotrexate, prednisone, tacrolimus, rituximab, ...) assert nothing, so immunosuppression known only from the medication list blocks no live vaccine | "treatment with high-dose steroids, alkylating agents or antimetabolites" (measles 2017) | Run, outside review 2027-01-01; CDC mode has no drug codes either |

## Vaccine codes

163 is Bexsero, not MenAfriVac (CDC's list has no MenA conjugate; 191 is a
MenA polysaccharide). 215 is PCV15, not PCV20 (216). 152 is unspecified PCV,
not PCV15. 26 is unspecified cholera (173 BivWC, 172 WC-rBS). 39 is JE SC; 129
is unspecified JE. Missing: 177 PCV10, 102 and 146 (DTP/DTaP with Hib and HepB), 182
unspecified OPV, 324 fractional IPV, 175 and 176 rabies, current influenza
and COVID-19 codes. No code found in CDC's list for Men5CV.

## Where WHO leaves the choice to a country

- Polio: preferred schedule (IPV at 14 weeks and at least 4 months later) or
  the early, hexavalent, sequential and IPV-only options.
- Mumps: "countries should consider"; ours makes it due for everyone.
- Hib 3p, 2p+1 (absent from ours) or 3p+1. PCV 2p+1 or 3p+0. Measles at 9 or
  12 months. Hepatitis B 3 or 4 doses. BCG universal at birth in high-incidence
  settings.
- Rubella: 1 dose with measles vaccine; ours asks for 2.

## Not in ours

RSV, dengue, malaria, tick-borne encephalitis, varicella, herpes zoster.

## Right as it stands

Tuberculosis (a dose at birth), yellow fever (one dose from 9 months), rabies
(days 0 and 7) and typhoid's first dose (from 6 months, 9 recommended) agree
with Tables 2 and 3. Typhoid's booster at about 5 years, hepatitis A's two-dose
schedule for adults over 40 and cholera revaccination are absent.

## Order of work

1. Safety: rows 1 to 7, 9 and 10, and the vaccine codes. Contraindications from
   WHO's tables and position papers.
2. Schedules: rows 8 and 11 to 19. Polio as two series groups, 3 bOPV and 2 IPV
   (untested idea: the data layout allows it, the engine has not run it).
3. Defaults where WHO leaves a choice: WHO's preferred schedule where it names one
   (polio), else what our data holds now; mumps only when asked for.

Every row gets a test seen failing first, from the made-up patients above.

## Contraindications, and where each comes from (added 2027-01-01)

WHO names a category; the numbers are the CDSi observations we read it as. "IIP"
below is WHO, "Immunization in practice: a guide for health workers" (2025, ISBN
9789240113275, iris.who.int 10665/385080), whose Module 1 has a contraindications
row for each vaccine. WER is the Weekly Epidemiological Record, year;volume(issue).

- **Our reading, not WHO's words:** which CDSi observations stand for "severe
  immunodeficiency"; PEG and polysorbate 80 as the components that rule out the
  mRNA and protein COVID-19 vaccines; and that a combined vaccine is ruled out by
  what rules out any of its parts.
- Conditions WHO names and no CDSi observation carries have their own numbers:
  1072 symptomatic HIV or AIDS; 1073 current blood cancer or metastatic cancer
  (WHO: "advanced leukaemia or lymphoma; other serious malignant disease"; no code
  says "advanced", so any not in remission counts; a localized solid tumor does not
  unless treated); 1074 immunodeficiency not known to be mild; 1075 thymus
  disorders; 1076 primary immunodeficiency short of severe. Every chart code they
  hold, by name: `cicada_generator/lib/crosswalk/who_observation_codes.tsv`
  (definitions in the `.json` beside it). SNOMED files many conditions outside the
  tree their name suggests, so the words are searched too, SNOMED's whole
  "Drug therapy" tree is read, and so is every concept the National Library of
  Medicine's map takes to an ICD-10-CM code on these lists: 3,106 concepts found those
  ways are decided, mostly by word rules whose results were then read, in `who_snomed_word_search.tsv` ("-" is none).
  Left out there on purpose: an HIV antibody test alone (an infant's may be the
  mother's), steroid treatment with no dose or length, a past treatment with no
  date, a transplant of cornea, skin, bone, valve or an unnamed tissue. The sorting of SNOMED's immunodeficiency
  tree into 1074, 1076 or neither was done by name and read through once; no
  outside clinician has reviewed it.
- 1074 blocks every live vaccine. 1076 (IgA and IgG subclass deficiency,
  complement defects, chronic granulomatous disease, congenital neutropenia) and
  1075 block oral polio and yellow fever vaccines, where WHO says "primary
  immunodeficiency" and "thymus disorder"; 1076 also blocks BCG. Neither blocks
  measles-rubella.
- Myelodysplastic syndrome counts as a blood cancer (1073), and so do smoldering myeloma
  and smoldering leukemia, as their ICD-10-CM codes (C90.00, C91.10) do.
- A named immunosuppressive drug therapy ("Infliximab therapy") counts as
  immunosuppressive treatment (158). WHO names alkylating drugs, antimetabolites and
  TNF inhibitors; the other biologics, JAK and calcineurin inhibitors are our reading.
  Hydroxychloroquine, sulfasalazine, mesalamine, apremilast, mepolizumab and
  "Drug therapy" with no drug named do not count.
- "History of immunodeficiency disorder" counts, as an immunodeficiency stated
  resolved with no date does.
- SNOMED is read in its US Edition, which holds the International Edition and the
  codes US charts add ("Lymphoid leukemia in relapse"). Other national editions are not.
- Solid cancers count when the code says stage IV, metastatic or extending into another
  organ. Pathology findings about one specimen ("Tumor invades dermis") do not.
- Bone marrow depression, pancytopenia and aplastic anemia with no cause named do not
  count; the inherited forms do. WHO names none of them.
- An adverse reaction to, or poisoning by, a cancer drug is not taken as current treatment.
- Graft-versus-host disease rules the vaccines out while it lasts, and until 24 months
  from its start (the transplant came before it). Nothing is added after it ends.
- A risk schedule stops once its condition has ended (both the injected-only polio
  schedule and the influenza and HPV ones): a child whose steroid course ended over 3
  months ago is on the routine polio schedule. A condition yet to start counts, because
  a trip or a job is vaccinated for beforehand. HIV and the primary immunodeficiencies
  do not end: an end date on one is ignored for every vaccine, with a note to review the
  record. The list is by chart code ("lasting" in `who_observation_codes.tsv`), so
  transient hypogammaglobulinemia of infancy does end. It holds for any record type, and
  each code of a record speaks only for itself. IgA, IgM, IgG subclass and specific
  antibody deficiency and idiopathic CD4 lymphocytopenia also end: they can resolve
  (PubMed 30269248, 31129864, 41009569, 41229043, 37933937, 39294904, 18456875). So does
  a positive HIV test whose record ended before 18 months of age, which may be the
  mother's antibodies. A current record of any of these still counts. An ICD-10-CM code
  that is the only one for a lifelong disease does not end, though it also covers
  conditions that do (D76.1, D80.1, D80.8, D84.89). An Observation answered no, negative
  or not detected asserts nothing, in both modes. The mother's HIV infection
  (428571000124107) is not the child's. Nothing else changes in CDC mode.
- A leukemia stated in remission with no date is over. An immunodeficiency,
  graft-versus-host disease or drug treatment stated resolved with no end date still
  counts: the waiting time after it cannot be worked out. Entering the date clears it.
- HIV: an infant with HIV and no symptoms may have oral polio, measles-rubella,
  rotavirus and yellow fever vaccines. ICD-10-CM R75 (inconclusive HIV test) blocks
  nothing: WHO wants BCG given when the infant's status is unknown.
- Stem cell transplant: WHO says "recent" and gives no number. **The 24 months is
  ACIP's** (General Best Practice Guidelines, Altered Immunocompetence, read
  2027-01-01), from the transplant's date. With no date the vaccine stays ruled out.
- Immunosuppressive therapy (158) and the antibody and phagocyte defects (145, 150,
  153) do not rule out rotavirus vaccine.
- Toxoid allergies rule out the conjugates that carry the toxoid (CRM197 counts as
  diphtheria). CVX 190 typhoid conjugate does not say which carrier, so either
  allergy rules it out and typhoid is due with no vaccine named; the guidance says
  to give a product with another carrier.
- A severe reaction to pertussis vaccine makes the whole DTP group Contraindicated
  (Table 9-4, as in CDC mode). Diphtheria and tetanus are still listed as needed
  with their dates; no vaccine is named, and the guidance says DT or Td.
- Hepatitis B: child strength (CVX 08) under 15 years, adult (43) from 15, for a
  first dose. Someone who began as a child and is overdue is still named 08,
  because FORECASTRECVAC-1 tests age on the forecast date (CDC-REPORT.md finding 22).
- An immunodeficient child with four oral polio doses, or a girl with HIV and one
  HPV dose, gets two forecasts: the routine series Complete and the risk series Not
  Complete (Table 8-14, as in CDC mode).
- Yeast allergy rules out HPV CVX 62 and 165, not 118 (not made in yeast).
- COVID-19 and rabies: a severe reaction to an unnamed product blocks the whole
  group; the guidance says another product may be given.
- Live vaccines 4 weeks apart: CDC's list of live vaccines (varicella and dengue
  among them) is used for the earlier dose, without the oral ones.
- Rotavirus: IIP Table 1.16 says "but not HIV infection", and IIP Table 5.1 says
  do not vaccinate in symptomatic HIV infection or AIDS. We follow Table 5.1.
- BCG in HIV: WHO allows it when the patient is on antiretroviral therapy,
  clinically well and immunologically stable. No chart code says all three, so any HIV
  rules it out, 155 (not severely immunocompromised, which speaks only for the third)
  included; the guidance text says when it may be given.
- Pregnancy does not rule out yellow fever vaccine (a risk-benefit assessment).
- Who must not have oral polio vaccine gets a 3-dose injected series: "should
  receive IPV alone" (WER 2022;97(25)), 3 doses from 6 weeks, 4 weeks apart, no
  booster since March 2025 (Table 2 note 3).
- One record with the engine's own code and a chart code is read as two records, in WHO
  mode, each by its own rules. Our reading, not WHO's words: where the own code states the severity (145 to 153, 1076),
  a chart code general enough to hold mild defects adds nothing (D80.1, D80.8, D80.9,
  D84.8, D84.89, D84.9 and eleven SNOMED codes such as 58606001 primary immune
  deficiency disorder). Beside 155, AIDS codes and "immunodeficiency" alone add nothing.
- High fever and acute illness, which WHO calls a reason to postpone, are not
  contraindications here.
- Not built, because no CVX code names the vaccine: live Japanese encephalitis
  vaccine. The live series was removed; ours had it under CVX 39, an inactivated
  vaccine.

| Antigen | Vaccines | Observations | Source |
| --- | --- | --- | --- |
| COVID-19 | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of COVID-19 (122) | WER 2026;101(30): an alternative COVID-19 vaccine type may be given |
| COVID-19 | CVX 211, 313 | 187, 288 | WER 2026;101(30) |
| COVID-19 | CVX 207, 208, 217, 218, 219, 221, 227, 228, 229, 230, 300, 301, 302, 308, 309, 310, 311, 312, 334, 519, 520 | 188, 287 | WER 2026;101(30) |
| Cholera | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of cholera (119) | WHO Immunization in practice (2025), Table 1.1 |
| Diphtheria | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Diphtheria (087); Severe allergic reaction to diphtheria toxoid (117) | WHO Immunization in practice (2025), Table 1.2 |
| Diphtheria | CVX 110, 120, 130, 132, 146, 170 | 081, 107, 108, 109 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Diphtheria | CVX 01, 20, 22, 50, 102, 106, 107, 110, 115, 120, 130, 132, 146, 170, 198 | 086 | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| Diphtheria | CVX 01, 09, 20, 22, 28, 50, 102, 106, 107, 110, 113, 115, 120, 130, 132, 138, 139, 146, 170, 196, 198 | 088, 118 | WHO Immunization in practice (2025), Table 1.19 |
| Diphtheria | CVX 102, 110, 132, 146, 198 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| Diphtheria | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 098 | WHO Immunization in practice (2025), Table 1.3 |
| Diphtheria | CVX 110, 120, 130, 132, 146, 170 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| HPV | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of HPV (090) | WHO Immunization in practice (2025), Table 1.5 |
| HPV | all | Pregnant (007); Pregnant (1023) | WHO position paper, WER 2022;97(50) |
| HPV | CVX 62, 165, 137 | 110 | WHO Immunization in practice (2025), Module 5 section 3.2 (any ingredient); yeast-made products as in CDSi, CVX 118 is not |
| HepA | all | Severe allergic reaction after previous dose of Hepatitis A (096) | WHO position paper, WER 2022;97(40) |
| HepA | all | Adverse reaction to vaccine component (080) | WHO Immunization in practice (2025), Module 5 section 3.2 |
| HepA | CVX 169 | 004, 007, 013, 1022, 1023, 1072, 1073, 1074, 145, 147, 148, 150, 153, 154, 156, 157, 158, 159, 168, 190, 216, 246 | WER 2022;97(40) |
| HepA | CVX 104, 193 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| HepB | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Hepatitis B (097); Hypersensitivity to yeast (110) | WHO Immunization in practice (2025), Table 1.4 |
| HepB | CVX 110, 132, 146 | 081, 107, 108, 109 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| HepB | CVX 102, 110, 132, 146, 198 | 086 | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| HepB | CVX 102, 110, 132, 146, 198 | 087, 117 | WHO Immunization in practice (2025), Table 1.2 |
| HepB | CVX 102, 110, 132, 146, 198 | 088 | WHO Immunization in practice (2025), Table 1.19 |
| HepB | CVX 104, 193 | 096 | WHO position paper, WER 2022;97(40) |
| HepB | CVX 51, 102, 132, 146, 198 | 098 | WHO Immunization in practice (2025), Table 1.3 |
| HepB | CVX 110, 132, 146 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| HepB | CVX 102, 110, 132, 146, 198 | 118 | WHO position paper, WER 2013;88(39): tetanus toxoid carrier |
| Hib | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Hib (098) | WHO Immunization in practice (2025), Table 1.3 |
| Hib | CVX 120, 132, 146, 170 | 081, 107, 108, 109 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Hib | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 086 | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| Hib | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 087 | WHO Immunization in practice (2025), Table 1.2 |
| Hib | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 088 | WHO Immunization in practice (2025), Table 1.19 |
| Hib | CVX 148 | 095 | WHO Immunization in practice (2025), Table 1.11 |
| Hib | CVX 51, 102, 132, 146, 198 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| Hib | CVX 120, 132, 146, 170 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| Hib | CVX 46, 47, 17, 22, 50, 102, 120, 132, 146, 170, 198 | 117 | WHO position paper, WER 2013;88(39): diphtheria toxoid or CRM197 carrier |
| Hib | CVX 48, 50, 102, 120, 132, 146, 148, 170, 198, 17, 22 | 118 | WHO position paper, WER 2013;88(39): tetanus toxoid carrier |
| Influenza | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Influenza (085) | WHO Immunization in practice (2025), Table 1.18 |
| Influenza | CVX 111, 149, 151, 333 | 003, 004, 007, 013, 014, 015, 016, 017, 027, 066, 076, 1022, 1023, 1072, 1073, 1074, 145, 147, 148, 150, 153, 154, 155, 156, 157, 158, 159, 161, 168, 186, 190, 204, 206, 216, 246, 253, 279 | WHO Immunization in practice (2025), Table 1.18 |
| Japanese Encephalitis | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Japanese Encephalitis (082) | WHO Immunization in practice (2025), Table 1.6 |
| Japanese Encephalitis | CVX 134, 39, 129 | 115 | WHO Immunization in practice (2025), Table 1.6 |
| Measles | all | Pregnant (007); Adverse reaction to vaccine component (080); Severe allergic reaction to gelatin (102); Severe allergic reaction to neomycin (107); Recipient of a hematopoietic stem cell transplant (004); Severe Combined Immunodeficiency [SCID] (013); B-lymphocyte [humoral] - Severe antibody deficiencies (145); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); T-lymphocyte [cell-mediated and humoral] - interferon-gamma or interferon-alpha deficiencies (150); Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency (153); HIV/AIDS - severely immunocompromised (154); Generalized malignant neoplasm (156); Solid organ transplantation (157); Immunosuppressive therapy (158); Radiation therapy (159); Chemotherapy (168); Active treatment for hematologic malignancies (190); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Severe allergic reaction after previous dose of Measles (091); Pregnant (1023); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.10 |
| Measles | CVX 03, 04, 94 | 031, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141 | WHO position paper, WER 2020;95(27) |
| Measles | CVX 03, 94 | 092 | WHO Immunization in practice (2025), Table 1.12 |
| Measles | CVX 03, 04, 94 | 093 | WHO Immunization in practice (2025), Table 1.17 |
| Meningococcal | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Meningococcal (095) | WHO Immunization in practice (2025), Table 1.11 |
| Meningococcal | CVX 114, 136, 328, 108, 147 | 117 | WHO Immunization in practice (2025), Table 1.11 |
| Meningococcal | CVX 203, 316, 108, 147 | 118 | WHO Immunization in practice (2025), Table 1.11 |
| Mumps | all | Pregnant (007); Adverse reaction to vaccine component (080); Severe allergic reaction to gelatin (102); Severe allergic reaction to neomycin (107); Recipient of a hematopoietic stem cell transplant (004); Severe Combined Immunodeficiency [SCID] (013); B-lymphocyte [humoral] - Severe antibody deficiencies (145); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); T-lymphocyte [cell-mediated and humoral] - interferon-gamma or interferon-alpha deficiencies (150); Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency (153); HIV/AIDS - severely immunocompromised (154); Generalized malignant neoplasm (156); Solid organ transplantation (157); Immunosuppressive therapy (158); Radiation therapy (159); Chemotherapy (168); Active treatment for hematologic malignancies (190); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Severe allergic reaction after previous dose of Mumps (092); Pregnant (1023); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.12 |
| Mumps | CVX 03, 38, 94 | 031, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141 | WHO position paper, WER 2020;95(27) |
| Mumps | CVX 03, 94 | 091 | WHO Immunization in practice (2025), Table 1.10 |
| Mumps | CVX 03, 38, 94 | 093 | WHO Immunization in practice (2025), Table 1.17 |
| Pertussis | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Pertussis (086) | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| Pertussis | CVX 110, 120, 130, 132, 146, 170 | 081, 107, 108, 109 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Pertussis | CVX 01, 20, 22, 50, 102, 106, 107, 110, 115, 120, 130, 132, 146, 170, 198 | 087, 117 | WHO Immunization in practice (2025), Table 1.2 |
| Pertussis | CVX 01, 20, 22, 50, 102, 106, 107, 110, 115, 120, 130, 132, 146, 170, 198 | 088, 118 | WHO Immunization in practice (2025), Table 1.19 |
| Pertussis | CVX 102, 110, 132, 146, 198 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| Pertussis | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 098 | WHO Immunization in practice (2025), Table 1.3 |
| Pertussis | CVX 110, 120, 130, 132, 146, 170 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| Pneumococcal | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Pneumococcal (094) | WHO Immunization in practice (2025), Table 1.14 |
| Pneumococcal | CVX 133, 177, 215, 216, 152 | 117 | WHO position paper, WER 2025;100(39): CRM197 or diphtheria toxoid carrier |
| Pneumococcal | CVX 177, 152 | 118 | WHO position paper, WER 2025;100(39): one PCV10 has a tetanus toxoid carrier |
| Polio | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Polio (081); Severe allergic reaction to neomycin (107); Severe allergic reaction to streptomycin (108); Severe allergic reaction to polymyxin B (109) | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Polio | CVX 02, 178, 182, 89 | 004, 013, 1022, 1072, 1073, 1074, 1075, 1076, 145, 146, 147, 148, 149, 150, 151, 152, 153, 154, 156, 157, 158, 159, 168, 190, 216, 246 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Polio | CVX 110, 120, 130, 132, 146, 170 | 086 | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| Polio | CVX 110, 120, 130, 132, 146, 170, 195 | 087, 117 | WHO Immunization in practice (2025), Table 1.2 |
| Polio | CVX 110, 120, 130, 132, 146, 170, 195 | 088, 118 | WHO Immunization in practice (2025), Table 1.19 |
| Polio | CVX 110, 132, 146 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| Polio | CVX 120, 132, 146, 170 | 098 | WHO Immunization in practice (2025), Table 1.3 |
| Polio | CVX 10, 324, 110, 120, 130, 132, 146, 170, 195, 89 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| Rabies | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Rabies (113) | WER 2018;93(16): give an alternative rabies vaccine product; no contraindication after an exposure |
| Rotavirus | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Rotavirus (083); Intussusception (028); Recipient of a hematopoietic stem cell transplant (004); Severe Combined Immunodeficiency [SCID] (013); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); HIV/AIDS - severely immunocompromised (154); Generalized malignant neoplasm (156); Solid organ transplantation (157); Radiation therapy (159); Chemotherapy (168); Active treatment for hematologic malignancies (190); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.16 and Table 5.1 |
| Rubella | all | Pregnant (007); Adverse reaction to vaccine component (080); Severe allergic reaction to gelatin (102); Severe allergic reaction to neomycin (107); Recipient of a hematopoietic stem cell transplant (004); Severe Combined Immunodeficiency [SCID] (013); B-lymphocyte [humoral] - Severe antibody deficiencies (145); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); T-lymphocyte [cell-mediated and humoral] - interferon-gamma or interferon-alpha deficiencies (150); Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency (153); HIV/AIDS - severely immunocompromised (154); Generalized malignant neoplasm (156); Solid organ transplantation (157); Immunosuppressive therapy (158); Radiation therapy (159); Chemotherapy (168); Active treatment for hematologic malignancies (190); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Severe allergic reaction after previous dose of Rubella (093); Pregnant (1023); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.17 |
| Rubella | all | Tuberculosis (031); Tetanus IG administration (125); Hep A IG administration (126); Hep B IG administration (127); Rabies IG administration (128); Varicella IG administration (129); Measles prophylaxis IG administration - Standard (130); Measles prophylaxis IG administration - Immunocompromised Contact (131); RBC [adenine-saline added] blood transfusion (132); Packed RBC blood transfusion (133); Whole blood transfusion (134); Plasma/platelet products blood transfusion (135); Cytomegalovirus IGIV (136); IGIV - Replacement therapy for immune deficiencies (137); IGIV - Immune thrombocytopenic purpura treatment (138); IGIV - Postexposure varicella prophylaxis (139); IGIV - Immune thrombocytopenic purpura treatment (140); IGIV - Kawasaki disease (141) | WHO position paper, WER 2020;95(27) |
| Rubella | CVX 03, 04, 94 | 091 | WHO Immunization in practice (2025), Table 1.10 |
| Rubella | CVX 03, 38, 94 | 092 | WHO Immunization in practice (2025), Table 1.12 |
| Tetanus | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Tetanus (088); Severe allergic reaction to tetanus toxoid (118) | WHO Immunization in practice (2025), Table 1.19 |
| Tetanus | CVX 110, 120, 130, 132, 146, 170 | 081, 107, 108, 109 | WHO Immunization in practice (2025), Table 1.15; WER 2022;97(25) |
| Tetanus | CVX 01, 20, 22, 50, 102, 106, 107, 110, 115, 120, 130, 132, 146, 170, 198 | 086 | WHO Immunization in practice (2025), Table 1.13; give DT or Td: diphtheria and tetanus doses are still needed |
| Tetanus | CVX 01, 09, 20, 22, 28, 50, 102, 106, 107, 110, 113, 115, 120, 130, 132, 138, 139, 146, 170, 196, 198 | 087, 117 | WHO Immunization in practice (2025), Table 1.2 |
| Tetanus | CVX 102, 110, 132, 146, 198 | 097, 110 | WHO Immunization in practice (2025), Table 1.4 |
| Tetanus | CVX 22, 50, 102, 120, 132, 146, 170, 198 | 098 | WHO Immunization in practice (2025), Table 1.3 |
| Tetanus | CVX 110, 120, 130, 132, 146, 170 | 111 | WHO Immunization in practice (2025), Table 1.15 |
| Tuberculosis | all | Adverse reaction to vaccine component (080) | WHO Immunization in practice (2025), Table 1.20 |
| Tuberculosis | all | Pregnant (007); Pregnant (1023) | WHO position paper, WER 2018;93(8) |
| Tuberculosis | all | Severe Combined Immunodeficiency [SCID] (013); B-lymphocyte [humoral] - Severe antibody deficiencies (145); B-lymphocyte [humoral] - Less severe antibody deficiencies (146); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); T-lymphocyte [cell-mediated and humoral] - interferon-gamma/Interleukin 12 axis deficiencies (149); T-lymphocyte [cell-mediated and humoral] - interferon-gamma or interferon-alpha deficiencies (150); Persistent complement, properdin, or factor B deficiency (151); Phagocytic function - Chronic granulomatous disease (152); Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency (153); Recipient of a hematopoietic stem cell transplant (004); HIV/AIDS - severely immunocompromised (154); HIV/AIDS - not severely immunocompromised (155); HIV Infection (186); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Primary immunodeficiency short of severe (mild antibody, complement, phagocyte, interferon-gamma axis) (1076); Generalized malignant neoplasm (156); Cancer (198); Active treatment for solid tumors (189); Active treatment for hematologic malignancies (190); Solid organ transplantation (157); Immunosuppressive therapy (158); Radiation therapy (159); Chemotherapy (168); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.20; vaccinate if HIV infected, on antiretroviral therapy, clinically well and immunologically stable |
| Typhoid | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Typhoid (084) | WHO Immunization in practice (2025), Table 1.21 |
| Typhoid | CVX 25, 91 | 003, 004, 007, 013, 035, 1022, 1023, 1072, 1073, 1074, 1076, 145, 146, 147, 148, 149, 150, 151, 152, 153, 154, 156, 157, 158, 159, 168, 190, 216, 246 | WER 2026;101(32) |
| Typhoid | CVX 190, 91 | 117, 118 | WHO position paper, WER 2026;101(32): carrier is tetanus toxoid, diphtheria toxoid or CRM197 by product, and CVX 190 does not say which: give a product with another carrier |
| Yellow Fever | all | Adverse reaction to vaccine component (080); Severe allergic reaction after previous dose of Yellow Fever (099); Allergic reaction to egg protein (101); Severe allergic reaction to gelatin (102); Severe allergic reaction to chicken protein (105); B-lymphocyte [humoral] - Less severe antibody deficiencies (146); T-lymphocyte [cell-mediated and humoral] - interferon-gamma/Interleukin 12 axis deficiencies (149); Persistent complement, properdin, or factor B deficiency (151); Phagocytic function - Chronic granulomatous disease (152); Disorder of the thymus (1075); Primary immunodeficiency short of severe (mild antibody, complement, phagocyte, interferon-gamma axis) (1076); Recipient of a hematopoietic stem cell transplant (004); Severe Combined Immunodeficiency [SCID] (013); B-lymphocyte [humoral] - Severe antibody deficiencies (145); T-lymphocyte [cell-mediated and humoral] - Complete defects (147); T-lymphocyte [cell-mediated and humoral] - Partial defects (148); T-lymphocyte [cell-mediated and humoral] - interferon-gamma or interferon-alpha deficiencies (150); Phagocytic function - Leukocyte adhesion defect, and myeloperoxidase deficiency (153); HIV/AIDS - severely immunocompromised (154); Generalized malignant neoplasm (156); Solid organ transplantation (157); Immunosuppressive therapy (158); Radiation therapy (159); Chemotherapy (168); Active treatment for hematologic malignancies (190); Iatrogenic Immunosuppression (216); Severe immunocompromise (246); Symptomatic HIV infection or AIDS (1072); Current leukemia, lymphoma, myeloma, other blood cancer or metastatic cancer (1073); Immunodeficiency other than a mild antibody, complement or phagocyte defect (1074); Immunocompromised individual (1022) | WHO Immunization in practice (2025), Table 1.22 and Table 5.1; WER 2013;88(27) |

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
Nothing below is fixed yet.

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

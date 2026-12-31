# The CDC test cases the engine disagrees with

Written by cicada_generator/tool/rulings_summary.py. Do not edit; change its sources and run it again.

cicada is an immunization forecasting engine that implements CDC's Clinical Decision Support for Immunization (CDSi) logic and supporting data. CDC publishes test cases with expected answers: healthy childhood and adult cases, and underlying-conditions cases. The engine differs from CDC's expected answer in 35 cases (1 healthy, 34 underlying-conditions). Each was looked at one by one and the engine was left differing on purpose. The test suite checks that each still differs in exactly the way written here.

"OpenEvidence" below is an outside evidence-review service the questions were put to, with ACIP and MMWR citations. "MMWR 69(9)" means volume 69, number 9. Section and finding numbers point to CDSI-OE-ADJUDICATED.md and CDC-REPORT.md in this repository.

| Outcome | Cases |
| --- | --- |
| The case expects a schedule that current ACIP recommendations and CDC's data do not have | 8 |
| The case expects a value CDC's data or CDSi's own rules do not give | 7 |
| The case expects an RSV season the data no longer carries | 4 |
| The case's name and its dates describe different patients | 2 |
| CDC took the observation the case tests out of use | 2 |
| The case expects an evaluation reason the data cannot produce | 1 |
| The case names a series type the selection rules do not select | 3 |
| The case counts doses that the forecast series does not | 6 |
| CDC's data has a defect; the engine follows the data and its answer is clinically wrong | 2 |
| Total | 35 |

## The case expects a schedule that current ACIP recommendations and CDC's data do not have (8)

The outside review found that the patient groups in the HPV and MenB cases are covered by the routine or shared-decision recommendation and have no separate risk schedule, that ACIP lowered the cholera age limit in 2022, and that the pneumococcal interval now runs from the last pneumococcal dose. CDC's current data agrees, and the engine follows the data.

CDC's reply to finding 5, verbatim: "Thank you for providing this analysis. We will compare it against our updated UC test case work that we are in the midst of releasing."

Not yet reported to CDC: 2016-UC-0165.

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0079 | Patient is 11 years of age, female, has a history of sexual abuse/assault, and has received two doses of the HPV risk female 2 dose series | dose 2016-UC-0079_dose2: not found in any evaluated series (expected Valid, seriesType=risk) | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): history of sexual abuse is a routine-age trigger, not a risk series (MMWR 65(49)); the indication ends at 11 and she is 12 at assessment (Table 5-4); CDC-REPORT.md §5 |
| 2016-UC-0087 | Patient is an adult male, MSM, and has received the second dose of the HPV risk adult male 3 dose series. | dose 2016-UC-0087_dose2: not found in any evaluated series (expected Valid, seriesType=risk) | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no HPV risk series is indicated by observation 036 any more (MMWR 65(49), 68(32)); CDC-REPORT.md §5 |
| 2016-UC-0088 | Patient is an adult male, MSM, and has received all three doses of the HPV risk adult male 3-dose series. | dose 2016-UC-0088_dose2: not found in any evaluated series (expected Valid, seriesType=risk); dose 2016-UC-0088_dose3: not found in any evaluated series (expected Valid, seriesType=risk) | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no HPV risk series is indicated by observation 036 any more (MMWR 65(49), 68(32)); CDC-REPORT.md §5 |
| 2020-UC-0003 | Patient is an adult seeking protection from MenB and has received dose #2 of the Risk 2 dose MenB-FH-bp at an interval of 4 months. | dose 2020-UC-0003_dose1: not found in any evaluated series (expected Valid, seriesType=risk); dose 2020-UC-0003_dose2: not found in any evaluated series (expected Not Valid, seriesType=risk); [Meningococcal B] doseNum: expected=2 actual=3 | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): MenB at 16–23 is shared clinical decision-making, a Standard series, not risk (MMWR 69(9), 73(49)); CDC-REPORT.md §5 |
| 2017-UC-0015 | Patient is 35 years of age and is traveling to a country that has active cholera transmission. | [Cholera] earliest: expected=2000/02/17 actual=1984/02/17; [Cholera] recommended: expected=2000/02/17 actual=1984/02/17 | CDSI-OE-ADJUDICATED.md §5 (2026-08-19): ACIP extended CVD 103-HgR to ages 2–17 in February 2022 (MMWR 71(2)); the 18-year row predates it; CDC-REPORT.md §5 |
| 2016-UC-0165 | Patient is an adult, has cochlear implants, has received PCV13 one year after the PPSV23 vaccine dose. | [Pneumococcal] earliest: expected=2021/08/01 actual=2022/08/01; [Pneumococcal] recommended: expected=2021/08/01 actual=2022/08/01 | CDSI-OE-ADJUDICATED.md §7 (2026-08-19): current ACIP anchors the next pneumococcal dose 5 years after the LAST pneumococcal dose (PCV13 2017-08-01), the PPSV23 anchoring is superseded (MMWR 72(3), 74(1)) |
| 2016-UC-0173 | Patient is 22 years of age with General malignant neoplasm and has received a dose of PPSV23 and a dose PCV13 at a year later. | [Pneumococcal] earliest: expected=2021/08/21 actual=2022/08/21; [Pneumococcal] recommended: expected=2021/08/21 actual=2022/08/21 | CDSI-OE-ADJUDICATED.md §7 (2026-08-19): pneumococcal 5-year anchor is the last pneumococcal dose (MMWR 72(3), 74(1)); CDC-REPORT.md §5 |
| 2016-UC-0178 | Patient is 26 years of age with nephrotic syndrome, and has received two doses of the PPSV vaccine and a dose of the PCV13 vaccine | [Pneumococcal] earliest: expected=2016/08/03 actual=2017/08/03; [Pneumococcal] recommended: expected=2016/08/03 actual=2017/08/03 | CDSI-OE-ADJUDICATED.md §7 (2026-08-19): pneumococcal 5-year anchor is the last pneumococcal dose (MMWR 72(3), 74(1)); CDC-REPORT.md §5 |

## The case expects a value CDC's data or CDSi's own rules do not give (7)

The case expects an interval the dose does not carry, a past-due date one day off CDSi's rule (the latest date minus one day), a date before the pregnancy it belongs to, or a dose counted in a risk series when the only condition sent is a contraindication.

CDC's reply to finding 5, verbatim: "Thank you for providing this analysis. We will compare it against our updated UC test case work that we are in the midst of releasing."

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0032 | MMR: Patient is a healthcare worker, born before 1957, has received one dose of the MMR vaccine. | [MMR] pastDue: expected=2021/05/27 actual=2015/05/28 | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): no latest recommended interval exists on that MMR dose in 4.65-508 or 4.64; CDC-REPORT.md §5 |
| 2016-UC-0110 | Patient is an infant with anatomical or functional asplenia and has receive the third dose of the Meningococcal ACWY vaccine. | [Meningococcal] earliest: expected=2016/02/04 actual=2016/02/14 | CDSI-OE-ADJUDICATED.md §8 (2026-08-24): the asplenic infant's 4th MenACWY dose anchors to 12 months of age, not dose 3 + 6 months (MMWR 69(9)); CDC-REPORT.md §5 |
| 2016-UC-0130 | Patient is pregnant, and at 27 weeks of gestation, and has not received the Pertussis vaccine (Tdap) | [DTaP] earliest: expected=2016/02/27 actual=2017/02/27; [DTaP] recommended: expected=2016/02/27 actual=2017/02/27; [DTaP] pastDue: expected=2017/05/01 actual=2017/04/30 | CDSI-OE-ADJUDICATED.md §1 and §2 (2026-08-19): no ACIP basis for a Tdap dated before conception, and past-due is FORECASTDT-3's minus-one-day convention; CDC-REPORT.md §5 |
| 2016-UC-0203 | Patient has had a severe allergic reaction after previous dose of Meningococcal B vaccine. | dose 2016-UC-0203_dose1: not found in any evaluated series (expected Valid, seriesType=risk) | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): 116 is a contraindication code and indicates no MenB series; Contraindicated with no forecast is right; CDC-REPORT.md §5 |
| 2022-UC-0017 | Patient is an adult with diabetes and has received a PCV15 vaccine. | [Pneumococcal] earliest: expected=2022/03/21 actual=2023/01/24 | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): the dose carries minInt 1 year in the data, not 8 weeks; CDC-REPORT.md §5 |
| 2025-UC-0010 | Patient is 58 years of age and has had a severe allergic reaction after a previous adminstered dose of recombinant zoster. | dose 2025-UC-0010_dose1: not found in any evaluated series (expected Valid, seriesType=risk) | CDSI-OE-ADJUDICATED.md §9 (2026-08-24): 172 is a contraindication code and indicates no Zoster risk series; CDC-REPORT.md §5 |
| 2025-UC-0015 | Patient is female, 38 years of age, and is undergoing radiation therapy and has been administered the second dose of the HPV vaccine. | [HPV] pastDue: expected=2025/06/30 actual=2025/06/29 | CDSI-OE-ADJUDICATED.md §2 (2026-08-19): ACIP defines no overdue date; past-due is CDSi FORECASTDT-3's minus-one-day convention, which CDC applies elsewhere; CDC-REPORT.md §5 |

## The case expects an RSV season the data no longer carries (4)

CDC's data holds one RSV season, the current one. These cases were written for the 2023-24 season.

CDC's reply to finding 5, verbatim: "Thank you for providing this analysis. We will compare it against our updated UC test case work that we are in the midst of releasing."

CDC's reply to finding 6, verbatim: "We agree. This has been updated in our internal version that we are currently in the midst of updating."

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2023-UC-0047 | Patient is a baby that is 8 months of age and has chronic lung disease and hasn't received a dose of the RSV Vaccine | [RSV] status: expected=not complete actual=aged out; [RSV] doseNum: expected=1 actual=; [RSV] earliest: expected=2023/10/01 actual=; [RSV] recommended: expected=2023/10/01 actual= | CDC-REPORT.md §5 (the shipped RSV data carries only the 2025-26 season; the row is a 2023-season row) and §6 (observation 017 is named only by the 50–74 years series) |
| 2023-UC-0048 | Patient is a newborn baby that was born five days ago with cystic fibrosis and hasn't received any doses of the RSV vaccine | [RSV] status: expected=not complete actual=aged out; [RSV] doseNum: expected=1 actual=; [RSV] earliest: expected=2023/11/03 actual=; [RSV] recommended: expected=2023/11/03 actual= | CDC-REPORT.md §5: the shipped RSV data carries only the 2025-26 season; two years on, the infant passes the 20-month maximum age before the season opens |
| 2023-UC-0050 | Patient is a baby that is 18 months of age that is American Indian or Alaskan native and has received a dose of the RSV vaccine. | [RSV] status: expected=not complete actual=aged out; [RSV] doseNum: expected=2 actual=; [RSV] earliest: expected=2023/12/12 actual=; [RSV] recommended: expected=2023/12/12 actual= | CDC-REPORT.md §5: the shipped RSV data carries only the 2025-26 season; two years on, the child passes the 20-month maximum age before the season opens |
| 2023-UC-0051 | Patient is an adult that is pregnant and is at, at least 32 weeks gestation, and has not been administered a dose of the RSV vaccine. | [RSV] status: expected=not complete actual=not recommended; [RSV] doseNum: expected=1 actual=; [RSV] earliest: expected=2023/10/11 actual=; [RSV] recommended: expected=2023/10/11 actual=; [RSV] pastDue: expected=2023/11/14 actual= | CDC-REPORT.md §5: the shipped RSV pregnancy series opens on the current season's start (2026-09-01 in data 4.66); the row expects the 2023 season. Since 2026-12-24 the maternal window (2023-10-11 through 2023-11-14) has no day in that season, so the series is not recommended, "window closed" (OpenEvidence 2026-12-24, oe_answers/engine-pregnancy-dating-recall-2026-12-24.md 1b and "RSV also needs its seasonal limit"). The row is compared with the pregnant series' own forecast (one forecast for each best patient series since 2026-12-30), which is Not Recommended and so carries no dates and no dose number (sections 7.4 and 7.5) |

## The case's name and its dates describe different patients (2)

For 2016-UC-0057 the name says 18 months and the dates give 5 months; CDC's expected date is her first birthday, when the high-risk rule begins, and the engine keeps a 5-month-old on the routine schedule. For 2016-UC-0060 the name says 36 months with asplenia; the dates give 2.5 months and the condition sent is a stem cell transplant. CDC's expected earliest date is dose 2 plus 8 weeks. Eight weeks is the interval of the high-risk series that asplenia opens at 12 months, and also the recommended (not the earliest) interval of the routine third dose; the case does not say which it used. For the patient in the dates no Hib series gives that earliest date: the transplant series and the routine series both give dose 2 plus 4 weeks. The engine gives the transplant series no date at all. No transplant date is recorded; the specification's default for a missing date would count both doses, and the outside review ruled on 2026-12-29 that a transplant with no date validates no dose and gets no firm due date. Here the engine follows the review over the specification, on purpose.

CDC's reply to finding 5, verbatim: "Thank you for providing this analysis. We will compare it against our updated UC test case work that we are in the midst of releasing."

Not yet reported to CDC: 2016-UC-0060.

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0057 | Patient is 18 months of age, has Persistent complement, properdin, or factor B deficiency and has received only one dose of the Hib vaccine before 12 months of age. | [Hib] earliest: expected=2015/08/10 actual=2015/02/07; [Hib] recommended: expected=2015/08/10 actual=2015/02/07 | CDSI-OE-ADJUDICATED.md §10 (2026-08-24): the high-risk Hib 2-dose rule applies only at 12–59 months (MMWR 63(RR-01)); a 5-month-old stays on the routine series; CDC-REPORT.md §5 |
| 2016-UC-0060 | Patient is 36 months of age, and has anatomical or functional asplenia and has received two dose of the Standard Hib vaccine before 12 months of age. | dose 2016-UC-0060_dose1: not found in any evaluated series (expected Valid, seriesType=standard); dose 2016-UC-0060_dose2: not found in any evaluated series (expected Valid, seriesType=standard); [Hib] doseNum: expected=3 actual=1; [Hib] earliest: expected=2013/09/02 actual=; [Hib] recommended: expected=2013/09/02 actual= | CDSI-DISPUTED-CASES.md 2016-UC-0060: the row is named "36 months of age ... asplenia" but its dates give a 2.5-month-old and its observation is 004, stem cell transplant, sent with no date (DEFPATIENT-012 requires one) and with no transplant date (171). 004 indicates "Hib risk 3-dose series" from 6 weeks of age (Table 5-4); its dose 1 counts from 171 (CALCDTINT-9). By the specification alone, Table 6-17 assumes 01/01/1900 for the missing date, both doses count and dose 3 is dose 2 + 4 weeks, 2013-08-05; CDC's date is dose 2 + 8 weeks, which no Hib series gives as the earliest date for the patient in the dates (worked out 2026-12-28). The engine departs from Table 6-17 here on purpose: OpenEvidence 2026-12-29 (oe_answers/undated-transplant-hib-2026-12-29.md), "Count none of the doses on record unless one can be shown to fall at least 6 months after the transplant", and with no dated transplant record "give no firm due date". So neither dose counts toward the transplant series, its forecast is for dose 1 and carries no dates, with reason transplant-date-needed; CDC-REPORT.md finding 16 |

## CDC took the observation the case tests out of use (2)

The observation is still defined in the data but no series uses it. We reported that to CDC as a defect, after the outside review found that the 2022 recommendation still stood. CDC replied that the removal was on purpose. So the data is as CDC means it, the cases are out of date, and our report was wrong.

CDC's reply to finding 1, verbatim: "Coded Observations 235 and 240 were intentionally removed from the supporting data due to a change in the recommendation language. They no longer apply. These test cases will be updated or removed. Therefore, the supporting data is correct in this case."

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2022-UC-0030 | Patient is a healthcare personnel worker who cares for patients infected with a more virulent orthopoxvirus and has been administered a dose of the Orthopoxirus (Jynneos) vaccine. | dose 2022-UC-0030_dose1: not found in any evaluated series (expected Valid, seriesType=risk); [Orthopoxvirus] no forecast produced | CDC reply to CDC-REPORT.md §1 (cdc_answers/cdsi-findings-1-9-reply.md): observations 235 and 240 were removed on purpose, the data is right and the case will be updated or removed; ACIP 2023 (MMWR 2025;74(22)) made HCP caring for mpox patients case by case |
| 2022-UC-0031 | Patient is a healthcare personnel worker who cares for patients infected with a more virulent orthopoxvirus and has been administered the second dose of the Orthopoxirus (Jynneos) vaccine. | dose 2022-UC-0031_dose1: not found in any evaluated series (expected Valid, seriesType=risk); dose 2022-UC-0031_dose2: not found in any evaluated series (expected Valid, seriesType=risk); [Orthopoxvirus] no forecast produced | CDC reply to CDC-REPORT.md §1 (cdc_answers/cdsi-findings-1-9-reply.md): observations 235 and 240 were removed on purpose, the data is right and the case will be updated or removed; ACIP 2023 (MMWR 2025;74(22)) made HCP caring for mpox patients case by case |

## The case expects an evaluation reason the data cannot produce (1)

Status, dose number and all three dates agree with CDC. Only the reason given for a dose that does not count differs.

CDC's reply to finding 4, verbatim: "Thank you for catching this, we will ensure that the necessary adjustment is made. Please note that we are working on version 5.0 of the Logic Spec, and this one will change to an inadvertent administration in the future based on the recent guidance from our clinical SMEs when a product is administered outside of the products allowable age range."

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2018-0022 | Hep B: Patient is 18 years - 5 days with first dose of Hep B (Hepislav) vaccine | dose 2018-0022_dose1: evalReason expected=Inadvertent Vaccine actual=Age: Too Young,Not a preferable or allowable vaccine | CDSI-OE-ADJUDICATED.md §12 (2026-08-25): "Age: Too Young" is the right reason (Heplisav-B is the correct product, 5 days short of 18) and HepB's data carries inadvertentVaccine empty on all 62 doses; CDC-REPORT.md §4 |

## The case names a series type the selection rules do not select (3)

Each dose in these cases is labelled standard or risk. Found on 2026-12-30, when the test suite began to compare the evaluation the engine reports for each dose; before that it accepted a match from any series. In three cases the dose status and the forecast agree with CDC and only the label differs: CDSi's Table 8-14, read with the equivalent series groups in CDC's data, selects the series of the other type. In 2016-UC-0133 CDC expects a fifth polio dose to be valid in the standard series, which is complete at four doses; only the adult risk series counts it. Written for CDC as finding 18; not yet sent, and not reviewed by the outside evidence review.

Finding 18 has no reply from CDC yet.

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0077 | Patient is a 9 years of age, female, has a history of sexual abuse/assault, and has received the first dose of the HPV vaccine. | dose 2016-UC-0077_dose1: not found in any evaluated series (expected Valid, seriesType=standard) | CDSI-DISPUTED-CASES.md 2016-UC-0077; CDC-REPORT.md §18 (2026-12-30, written for CDC, not yet sent): the row's Series_Type is standard; "HPV risk 2-dose series" is indicated by 169 and every standard HPV series names series group 2 as equivalent, so Table 8-14 rule 3 selects the risk series alone. Status (Valid) and forecast agree with the row |
| 2016-UC-0084 | Patient is 9 years of age, male, has a history of sexual abuse/assault, and has received the 2nd dose of the Risk Male 2 dose HPV vaccine at 4 weeks. | dose 2016-UC-0084_dose1: not found in any evaluated series (expected Valid, seriesType=standard) | CDSI-DISPUTED-CASES.md 2016-UC-0084; CDC-REPORT.md §18 (2026-12-30, written for CDC, not yet sent): as 2016-UC-0077, "HPV risk male 2-dose series". Status (Valid) and forecast agree with the row |
| 2016-UC-0133 | Patient is a laboratory worker who handles specimens that might contain Polio and has completed a Polio standard dose series and the additional risk dose. | dose 2016-UC-0133_dose5: evalStatus expected=Valid reason=null seriesType=standard | CDSI-DISPUTED-CASES.md 2016-UC-0133; CDC-REPORT.md §18 (2026-12-30, written for CDC, not yet sent): the row expects five valid doses, each standard. "Polio 4-dose series" is complete at dose 4 and evaluates dose 5 Extraneous (Table 6-31); only "Polio risk adult series" evaluates it Valid. Until 2026-12-30 the suite passed this on a standard series that is not a best patient series |

## The case counts doses that the forecast series does not (6)

Status and dates agree with CDC; only the number of the next dose differs. CDSi numbers it by the doses that count in the series being forecast (FORECASTDN-1). In all six cases CDC's row also numbers in doses that count only in another series of the same patient, for example four childhood polio doses before the adult booster series of a poliovirus laboratory worker. Until 2026-12-31 the engine matched by a step that no rule states; it was removed. Written for CDC as finding 21; not yet sent, and not reviewed by the outside evidence review.

Finding 21 has no reply from CDC yet.

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0093 | Patient is 6 months of age and is still traveling with parents from the U.S. for international travel and has received the Measles (MMR) risk 1-dose vaccine series. | [MMR] doseNum: expected=2 actual=1 | CDSI-DISPUTED-CASES.md 2016-UC-0093; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): the MMR dose at 6 months is valid only in the travel risk series, which is Complete; the standard 2-dose series has no satisfied target dose, so FORECASTDN-1 makes the next dose number 1. Dates and status agree with the row |
| 2016-UC-0094 | Patient is an adult with perinatal HIV infection who does not have evidence of severe immunosuppression and who was vaccinated with MMR before establishment of antiviral therapy | [MMR] doseNum: expected=3 actual=1 | CDSI-DISPUTED-CASES.md 2016-UC-0094; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): both MMR doses came before antiretroviral therapy, so neither satisfies a target dose of the 2-dose ART series and FORECASTDN-1 makes the next dose number 1. Dates and status agree with the row |
| 2016-UC-0058 | Patient is a child that has Persistent complement, properdin, or factor B deficiency and has received one dose of the Hib standard vaccine before 12 months of age, and one dose of the Hib risk child 2 dose series vaccine. | [Hib] doseNum: expected=3 actual=2 | CDSI-DISPUTED-CASES.md 2016-UC-0058; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): one of the two Hib doses counts in the risk child 2-dose series, so FORECASTDN-1 makes the next dose number 2; the row adds the dose that counts only in the routine series. Status and dates agree with the row |
| 2016-UC-0132 | Laboratory worker who handles specimens that might contain Polio and has completed a Polio standard series, but has not received any additional doses. | [IPOL] doseNum: expected=5 actual=1 | CDSI-DISPUTED-CASES.md 2016-UC-0132; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): none of the four childhood polio doses counts in the risk adult series, so FORECASTDN-1 makes the next dose number 1; the row numbers it after them. Status and dates agree with the row |
| 2016-UC-0166 | Patient is a two year old child with sickle cell disease, who has completed the PCV13 vaccine standard series but has not received a dose of the PPSV23 vaccine. | [Pneumococcal] doseNum: expected=5 actual=2 | CDSI-DISPUTED-CASES.md 2016-UC-0166; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): one of the four PCV13 doses counts in the risk 2-5 years series, so FORECASTDN-1 makes the next dose number 2; the row numbers it after all four. Status and dates agree with the row |
| 2016-UC-0167 | Patient is 6 years of age, has sickle cell disease, has completed the PCV13 standard vaccine series, and has received a dose of PPSV23 vaccine. | [Pneumococcal] doseNum: expected=6 actual=2 | CDSI-DISPUTED-CASES.md 2016-UC-0167; CDC-REPORT.md §21 (2026-12-31, written for CDC, not yet sent): one of the five pneumococcal doses counts in the risk 6-18 years series, so FORECASTDN-1 makes the next dose number 2; the row numbers it after all five. Status and dates agree with the row |

## CDC's data has a defect; the engine follows the data and its answer is clinically wrong (2)

The outside review found the engine's date wrong in both. For 2016-UC-0198 CDC's expected answer is the right one. For 2016-UC-0153 it put the right date earlier than CDC's as well. The engine is left following the published data on purpose, so that it stays an implementation of what CDC publishes; both defects are reported to CDC.

CDC's reply to finding 3, verbatim: "Thank you for reporting this, we will further investigate this issue. The interplay between age-based and risk-based in pneumo at the 2-year mark has a lot of edge cases. We need to make sure that we do not break anything else by lowering this value."

CDC's reply to finding 2, verbatim: "Currently, this is a known issue in MeningACWY. We believe that 1 of 2 things need to happen to resolve this. 1) Some risk series revamp overall in MenACWY and/or 2) Add a maximum age to start, but with the current logic spec, this will not have any impact. Maximum Age to Start is not used by risk series. We are planning to address this in a future release."

| Case | CDC's name for the case | Where the engine differs (expected = CDC) | Ruling and where it is written |
| --- | --- | --- | --- |
| 2016-UC-0153 | Child is 3 years old with cochlear implants, and has an incomplete schedule (only received 1 dose at 4 months) of the PCV series. | dose 2016-UC-0153_dose1: not found in any evaluated series (expected Valid, seriesType=standard); [Pneumococcal] doseNum: expected=2 actual=1; [Pneumococcal] earliest: expected=2013/07/03 actual=2015/01/08; [Pneumococcal] recommended: expected=2013/07/03 actual=2015/01/08 | CDSI-OE-ADJUDICATED.md §11 (re-ruled 2026-08-25): the 2-year floor on the 2–5 year risk series is a CDC supporting-data defect; the engine stays conformant to the data it ships, a documented non-conformance; CDC-REPORT.md §3 |
| 2016-UC-0198 | Patient is 39 years of age, a microbiologist who is frequently exposed to Neisseria meningitidis, and who plans to travel to countries where meningococcal disease is endemic. | [Meningococcal] earliest: expected=1979/07/13 actual=1977/07/13; [Meningococcal] recommended: expected=1979/07/13 actual=1978/02/13 | CDSI-OE-ADJUDICATED.md §6 (2026-08-19) ruled CDC's row clinically right, but the rule that made it pass appeared in no CDSi specification and was removed (8a8475e9, see cicada-spec-audit); the "Meningococcal ACWY risk 2-23 month" series stays open to an adult, CDC-REPORT.md §2. CDC replied that it is a known issue and that a maximum age to start would not fix it, since SELECTSCORE-2 applies that field to Standard series only. Fails deliberately until CDC's data or specification changes |

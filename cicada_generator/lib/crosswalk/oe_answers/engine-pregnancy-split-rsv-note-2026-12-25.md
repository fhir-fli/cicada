# OpenEvidence 2026-12-25: splitting pregnancies in chart data; the RSV confirm note (ruling)

Question: two parts (two dating sources more than 6 weeks apart, both recorded recently; sources within 7 days that disagree on whether RSV is due today). Asked as OE-ENGINE-QUESTION-2.txt, deleted once answered. Answer pasted by Grey 2026-12-25, verbatim below.

[Our note: OpenEvidence corrected our Question 2 arithmetic: 2026-10-10 less 2026-03-07 is 217 days, 31 weeks 0 days, not 31 weeks 1 day. The error was in the question text; the forecaster's window test uses whole days from week 0 (224 and 258).]

**Case A should be treated as one pregnancy with conflicting dates, and Case B should stay two (option c).** What separates them is how far along the later-dated pregnancy was when the due date was first entered, not the size of the gap. For Question 2, **drop the 7-day gate**: any real disagreement about the RSV window should show the note. Compare three states (before, inside, after), because an inside/outside test misses Case A.

No guideline defines rules for splitting pregnancies in chart data. The cutoffs below are design judgments to test on your own records.

**Question 1: what should separate the two cases**

**Why not (a).** Grouping dates within 6 weeks comes from claims algorithms that cluster start dates derived from Z3A codes.[1] It was not built for a due date typed in mid-pregnancy. The earlier 6-week advice should be narrowed: a gap over 6 weeks makes two pregnancies possible, not proven.

**Why not (b).** A 10- or 12-week threshold would merge many true losses followed by a quick conception.

- About 80% of pregnancy losses occur in the first trimester, and ovulation can return 8–13 days after a loss. The week 0 gap is therefore roughly the gestational age at the loss.[2][3]
- Because due dates rank first, a merged record would date the new pregnancy 6–12 weeks too far along. RSV could then open at a true 20–26 weeks, which is the unsafe direction.

**Recommended rule.** When week 0 dates are more than 6 weeks apart and no outcome is recorded, take the source with the earlier week 0:

1. **It is a gestational-age observation or Z3A code** recorded after the later pregnancy's conception (its week 0 + 14 days): one pregnancy, dates in conflict. These sources describe the patient on that day, so they are not leftovers.
2. **It is a due date first entered before that conception:** two pregnancies; flag the missing outcome.
3. **It is a due date first entered after conception but before 14 weeks 0 days** of the later pregnancy: two pregnancies, provisionally. This is the intake pattern in Case B.
4. **It is a due date first entered at 14 weeks 0 days or later:** one pregnancy, dates in conflict. This is Case A.

Three details matter:

- **Age at entry:** use the earliest possible week 0 for the Z3A code, so borderline cases fall to "confirm" rather than a silent split.
- **Entry date:** use the date that due date value was first recorded, not a last-edited or import timestamp. If only an import date exists, treat the sources as in conflict.
- **Re-evaluation:** rerun the rule when a new source arrives. A later independent observation that matches the set-aside due date should reverse a split.

**What each case should show**

| Case A | Case B |
| --- | --- |
| Up to 30 weeks 1 day | Up to 10 weeks 6 days |
| One pregnancy, dates in conflict | Two pregnancies, provisional |
| "Confirm gestational age"; show neither "due" nor "too late" | 2026-10-02 to 2026-10-30, from the Z3A code |
| Due date and Z3A.30 conflict; no missing-outcome flag | "Confirm the pregnancy due 2026-08-08 ended" |
| If not yet given this pregnancy, offer now | Opens 2026-08-28 by the code, but 2026-05-09 if the due date is right |

- **Case A, RSV:** on 2026-10-10 the due date gives 37 weeks 2 days (window closed 2026-10-07), while the code gives 30 weeks (opens 2026-10-24). Ranking the due date first would silently report a missed window, and splitting would silently schedule a dose that may fall at 39 weeks.
- **Case A, resolution:** if the due date is confirmed, plan infant RSV antibody, which is recommended when the mother was not vaccinated. If the code is confirmed, use 2026-10-24 to 2026-11-21.[4]
- **Case A, Tdap:** this need not wait for dating. ACOG prefers early in weeks 27–36 but says Tdap can be given at any time in pregnancy.[5]
- **Case B:** resolve the flag at that visit. If the split is wrong, Tdap would not come due until 20 days after the actual due date.

**Question 2: the RSV note should not depend on the 7-day threshold**

The two checks answer different questions. Seven days is close to ACOG's threshold for changing a due date from a first-trimester ultrasound (more than 7 days, or more than 5 days before 9 weeks).[6][7] It says whether the dating is wrong, not whether today is inside the window. The 32-week lower limit was set because of a numerical imbalance in preterm births in the trials, so even a 1-day disagreement at that edge matters.[8]

**One correction:** on 2026-10-10 the latest possible week 0 (2026-03-07) gives **31 weeks 0 days**, not 31 weeks 1 day. Check the code for an off-by-one error.

**Recommended trigger**

- **Show the note when no week 0 in a source's range gives the same state** (before, inside or after) as the top-ranked source.
- **Do not test only the latest week 0.** For example, Z3A.31 recorded on 2026-10-08 agrees exactly with this due date (31 weeks 6 days). On 2026-10-09 its latest week 0 would still give 31 weeks 1 day and trigger a false note.
- **Keep the latest-opening, earliest-closing rule** for when a Z3A code is the only dating source.
- **Keep the 7-day flag** as a separate, general dating alert.

**This case:** the note shows on 2026-10-10, because all of Z3A.31 (31 weeks 0 days to 31 weeks 6 days) is before the window. It clears on 2026-10-11, when the code's range first reaches 32 weeks 0 days.

**How the note should behave**

- **Wording:** "RSV due by due date; Z3A code suggests under 32 weeks. Confirm gestational age before giving."
- **Clearing it:** a clinician confirms the final due date, ideally one supported by an ultrasound before 22 weeks 0 days. Without that, ACOG considers the pregnancy suboptimally dated. After confirmation, a Z3A code within 7 days should not reopen the note.[6]
- **No new ultrasound just to settle this:** third-trimester dating is only accurate to ±21–30 days.[9]
- **At the opening edge:** if dating cannot be confirmed, offer the dates on which all sources agree, here **2026-10-17 to 2026-11-12**.
- **At the closing edge:** mark it for same-day confirmation, since waiting can forfeit the dose. Infant antibody is the fallback.
- **Season:** show it only when RSV vaccine is in season, September through January in most of the continental US.[4]

**Regression tests to add:** Case A on 2026-10-10 (before versus after, note shows), Case B, this case on 2026-10-10 and 2026-10-11, and the matching Z3A.31 example on 2026-10-09 (no note).

The date arithmetic behind the main results:

2026-10-10 − 2026-03-07 = 217 days
2026-10-10 − 2026-03-01 = 223 days
2026-03-01 + 224 = 2026-10-11
2026-03-07 + 224 = 2026-10-17
2026-02-27 + 258 = 2026-11-12
2026-10-10 − 2026-01-22 = 261 days
2026-10-05 − 2026-03-08 = 211 days
2026-05-01 − 2026-02-14 = 76 days
2025-11-01 + 189 = 2026-05-09
2026-02-20 + 189 = 2026-08-28

Would you like to explore how the forecaster should handle an RSV dose already given before 32 weeks 0 days or after 36 weeks 6 days?

Figure 2
Continued
Goldman JM, Mitchell KM, Hopkins RH. ACP Supports Updated Adult Vaccination Schedules From AAFP and ACOG. Annals of Internal Medicine. 2026;179(11):1625-1641. doi:10.7326/ANNALS-26-03113.

Fig. 1.
Summary of routinely recommended maternal vaccines.
American College of Obstetricians & Gynecologists' Immunization, Infectious Disease, and Public Health Preparedness Expert Work Group. Committee Statement No. 26: Maternal Immunizations. 2026.

Figure 2
Miscarriages and medical terminations of pregnancy as well as stillbirths and neonatal deaths for a hypothetical cohort of 1000 ongoing pregnancies at 6 weeks gestation based on the rates of early pregnancy loss in Belagavi, India
Dhaded SM, Somannavar MS, Jacob JP, et al. Early Pregnancy Loss in Belagavi, Karnataka, India 2014-2017: A Prospective Population-Based Observational Study in a Low-Resource Setting. Reproductive Health. 2018;15(Suppl 1):95. doi:10.1186/s12978-018-0525-4.

Figure 2
Risk of pregnancy loss in the United States (a) and by maternal age (b) for conception years 1990–2011: NSFG 1995, 2002, 2006–2010, 2011–2015 (observed and predicted from unadjusted log‐Binomial models). See Table for per year risk ratio estimates and confidence intervals.
Rossen LM, Ahrens KA, Branum AM. Trends in Risk of Pregnancy Loss Among US Women, 1990-2011. Paediatric and Perinatal Epidemiology. 2018;32(1):19-29. doi:10.1111/ppe.12417.

Figure 3
Kaplan-Meier Survival Plots of Polymerase Chain Reaction (PCR)–Confirmed Respiratory Syncytial Virus (RSV) Infection and Hospitalization

Restricted mean survival time (RMST) is measured as area under Kaplan-Meier curve; restricted mean time lost (RMTL), area over the Kaplan-Meier curve. RMST + RMTL = 173 days of follow-up from day 8 through day 180 of life. The RMST and RMLT for the maternal RSVpreF cohort were 171.515 and 1.485, respectively, for infection and 172.908 and 0.092, respectively, for hospitalization in the 2-way comparison with the nirsevimab cohort; for the nirsevimab cohort, they were 171.590 and 1.410, respectively, for infection and 172.760 and 0.240, respectively, for hospitalization. The RMST and RMLT for the maternal RSVpreF cohort were 171.591 and 1.409, respectively, for infection and 172.891 and 0.109, respectively, for hospitalization in the 3-way comparison with the no protection cohort; for nirsevimab, they were 171.403 and 1.597 for infection and 172.790 and 0.210 for hospitalization; and for no protection, they were 168.406 and 4.594 for infection and 172.198 and 0.082 for hospitalization.
Jacobson KB, Watson AJ, Liao LD, et al. Maternal Vaccination vs Nirsevimab Use and Respiratory Syncytial Virus Infection Among Full-Term Infants. JAMA Network Open. 2026;9(10):e2636760. doi:10.1001/jamanetworkopen.2026.36760.

### References

1. Validity of ICD‐10‐CM‐Based Algorithms for Identification of Pregnancy‐Related Outcomes and Date of Last Menstrual Period in a Claims Database. Diessner BJ, Jesser CA, Grimes NP, et al. Pharmacoepidemiology and Drug Safety. 2027;36(1):e70535. doi:10.1002/pds.70535.
2. Early Pregnancy Loss. Committee on Practice Bulletins—Gynecology. Obstetrics and Gynecology. 2018;132(5):e197-e207. doi:10.1097/AOG.0000000000002899.
3. U.S. Selected Practice Recommendations for Contraceptive Use, 2024. Curtis KM, Nguyen AT, Tepper NK, et al. MMWR. Recommendations and Reports : Morbidity and Mortality Weekly Report. Recommendations and Reports. 2024;73(3):1-77. doi:10.15585/mmwr.rr7303a1.
4. Use of the Pfizer Respiratory Syncytial Virus Vaccine During Pregnancy for the Prevention of Respiratory Syncytial Virus-Associated Lower Respiratory Tract Disease in Infants: Recommendations of the Advisory Committee on Immunization Practices - United States, 2023. Fleming-Dutra KE, Jones JM, Roper LE, et al. MMWR. Morbidity and Mortality Weekly Report. 2023;72(41):1115-1122. doi:10.15585/mmwr.mm7241e1.
5. Update on Immunization and Pregnancy: Tetanus, Diphtheria, and Pertussis Vaccination. Committee on Obstetric Practice. Obstetrics and Gynecology. 2017;130(3):e153-e157. doi:10.1097/AOG.0000000000002301.
6. Methods for Estimating the Due Date. Committee on Obstetric Practice. Obstetrics and Gynecology. 2017;129(5):e150-e154. doi:10.1097/AOG.0000000000002046.
7. Committee Opinion No 700: Methods for Estimating the Due Date. Obstetrics and Gynecology. 2017;129(5):e150-e154. doi:10.1097/AOG.0000000000002046.
8. Fall 2023 ACIP Update on Meningococcal, RSV, COVID-19, and Other Pediatric Vaccines. Yonts AB, Gaviria-Agudelo C, Kimberlin DW, O'Leary ST, Paulsen GC. Pediatrics. 2024;153(3):e2023064990. doi:10.1542/peds.2023-064990.
9. Ultrasound in Pregnancy. Committee on Practice Bulletins—Obstetrics and American Institute of Ultrasound in Medicine. Obstetrics and Gynecology. 2016;128(6):e241-e256. doi:10.1097/AOG.0000000000001815.
10. ACP Supports Updated Adult Vaccination Schedules From AAFP and ACOG. Goldman JM, Mitchell KM, Hopkins RH. Annals of Internal Medicine. 2026;179(11):1625-1641. doi:10.7326/ANNALS-26-03113.
11. Maternal Immunizations. American College of Obstetricians & Gynecologists' Immunization, Infectious Disease, and Public Health Preparedness Expert Work Group. Obstetrics and Gynecology. 2026;147(5):e123-e128. doi:10.1097/AOG.0000000000006230.
12. Early pregnancy loss in Belagavi, Karnataka, India 2014–2017: a prospective population-based observational study in a low-resource setting. Dhaded SM, Somannavar MS, Jacob JP, et al. Reproductive Health. 2018;15(Suppl 1):95. doi:10.1186/s12978-018-0525-4.
13. Trends in Risk of Pregnancy Loss Among US Women, 1990–2011. Rossen LM, Ahrens KA, Branum AM. Paediatric and Perinatal Epidemiology. 2018;32(1):19-29. doi:10.1111/ppe.12417.
14. Maternal Vaccination vs Nirsevimab Use and Respiratory Syncytial Virus Infection Among Full-Term Infants. Jacobson KB, Watson AJ, Liao LD, et al. JAMA Network Open. 2026;9(10):e2636760. doi:10.1001/jamanetworkopen.2026.36760.

# OpenEvidence 2026-12-24: dating a pregnancy for Tdap and RSV; recalled live doses (ruling)

Question: two parts (dating a pregnancy from chart codes for the Tdap and maternal RSV series,
which count from CDSi observation 170; whether a recalled live dose that is not counted delays
the next live vaccine). The question is in git history (OE-ENGINE-QUESTION.txt, commit 2c24f854,
deleted when this was recorded). Answer as pasted by Grey, figure captions left out. One
bracketed note is ours.

---

**Question 1: yes to gestational week 0**, with corrections to a, c, d, e and f. **Question 2: yes, a recalled, uncounted live dose should not move the forecast**, but it needs an active alert, not only a line in the undocumented list. ACIP states the RSV window in gestational weeks and days (32 weeks 0 days through 36 weeks 6 days), which settles the main point.[1]

CDSi intervals, rule numbers and LOINC/SNOMED meanings are taken as quoted or from general knowledge, so check them against the 4.66 files. The ICD-10-CM codes are valid in FY2027.

**QUESTION 1. Dating the pregnancy**

**b) Is onset gestational week 0? Yes.**

- **RSV decides it.** CDSi's 32 to 37 weeks (37 exclusive) matches ACIP's window exactly only from gestational week 0. Counted from conception, it would run from 34 weeks 0 days through 38 weeks 6 days, contradicting ACIP.
- **Tdap wording agrees.** ACIP says 27–36 weeks' gestation, preferably early in that period, although Tdap may be given at any time during pregnancy.[2]
- **Tdap's end date is an inference.** CDC reads a dash in a range as "through", so 27–36 weeks most naturally ends at 36 weeks 6 days. CDSi's 36-week value looks about a week short, which is worth reporting to CDC.[3]
- **Past-due display.** Keep CDSi's computed dates for conformance, but change the text shown:
  - **Tdap:** "recommended through 36 weeks 6 days; may still be given until delivery."
  - **RSV:** 36 weeks 6 days is the last eligible day. From 37 weeks 0 days show "window closed; plan infant RSV antibody", never "overdue".
- **SNOMED CT 248986005.** Subtract 14 days when it comes from a chart. Do not shift a date supplied directly as observation 170, such as in a CDSi test case.

**a) Z3A.08 to Z3A.42 date the pregnancy? Yes, but use both ends of the 6-day range.**

- **RSV end:** yes, use the earliest possible week 0 (record date minus N weeks minus 6 days).
- **RSV start:** use the latest possible week 0 (record date minus N weeks), so no dose is forecast before 32 weeks 0 days. The FDA set that limit to avoid potential preterm birth before 32 weeks.[1]
- **Example, Z3A.30:** RSV runs from day 14 through day 42 after the record. A single week 0 would run to day 48, which could be 37 weeks 5 days.
- **Tdap:** the single, latest week 0 is adequate.
- **Record date:** prefer the encounter date (admission date for inpatient stays), then the recorded date. A FHIR onset date may hold the start of the pregnancy, so use it only if it agrees with the others.
- **Accuracy:** in one validation study, Z3A-derived last menstrual period dates differed from the adjudicated date by a median of 4 days (IQR 2–10), and 65% were within 7 days.[4]

32 × 7 − 30 × 7 = 14
36 × 7 + 6 − (30 × 7 + 6) = 42
36 × 7 + 6 − 30 × 7 = 48
27 × 7 − 14 × 7 = 91

**c) No week 0 from non-specific codes? Yes. "Timing unknown" for all of them? No.** Some of these codes still set limits:

| Code | What it establishes | Tdap | RSV | References |
| --- | --- | --- | --- | --- |
| Third trimester (O09.893, Z34.93) | At least 28 weeks 0 days | **Due now** | Confirm gestational age | ICD-10-CM trimester definition |
| Second trimester | 14 weeks 0 days to 27 weeks 6 days | Due no later than 91 days after the code | Timing unknown | ICD-10-CM trimester definition |
| First trimester, Z3A.01 | Early pregnancy only | Timing unknown | Timing unknown | Z3A.01 is often recorded at weeks 5–9 [5] |
| Z3A.49 | Beyond 42 weeks | Due now if not given | Window closed | Code title |
| Z3A.00, Z34.90 | Pregnancy only | Timing unknown | Timing unknown | Z3A.00 appears at various weeks [5] |

**d) Ranking by type? Mostly yes.**

- **Split the due dates.** Rank a clinician's working due date, or one based on ultrasound or assisted reproduction, above one based only on last menstrual period (11779-6). ACOG uses assisted-reproduction dating when it applies and changes a menstrual due date when early ultrasound differs enough.[6]
- **Consider adding** LOINC 11781-2 (ultrasound composite due date) and 8665-2 (last menstrual period date, which is week 0 itself).
- **Within due dates, the most recently recorded wins.** ACOG reserves changes for rare circumstances and wants them documented, so a changed date is usually deliberate. Exception: keep a due date set by earlier reliable ultrasound over one from a later scan.[6][7]
- **Within gestational age observations, the most recent wins.** Exclude third-trimester ultrasound estimates, which are accurate only to ±21–30 days. Whole-week values carry the same 6-day uncertainty as Z3A.[6]
- **Within Z3A codes, combine them.** Use the overlap of their 6-day ranges. If they do not overlap, use the median week 0; median and first-code methods performed similarly.[4]

**e) Flag at more than 2 weeks and use the top source? No for RSV; acceptable for Tdap.**

- **Lower the threshold to more than 7 days**, after allowing for the Z3A range. ACOG redates at more than 7 days through 15 weeks 6 days and more than 10 days through 21 weeks 6 days. Two weeks is a large part of a 5-week RSV window.[6]
- **RSV:** if credible sources disagree on whether today is inside the window, show "confirm gestational age before giving".
- **Tdap:** proceed with the top-ranked source.

**f) Limiting a source to its own pregnancy? Yes, with five changes.**

- **End date:** use 42 weeks 6 days. Under the earlier rule, a Z3A.42 record expires the day it is written.
- **End records:** compare the delivery or loss date with week 0, not with the dating record's date. Close the pregnancy if the event falls 4 or more weeks after week 0 (a practical cutoff, not a guideline one). This handles Z3A and Z37.0 recorded on the same day, and due dates entered late.
- **Not end records:** history-of codes, threatened miscarriage, and loss of one twin.
- **Missing end record:** treat week 0 dates more than 6 weeks apart as two pregnancies and flag the missing outcome. Published algorithms group dates within 6 weeks.[4][5]
- **Earlier doses:** a Tdap dose before the earliest possible week 0 does not count for this pregnancy, but stays in the adult tetanus history. **Do not reset RSV this way.** ACIP recommended a one-time dose and had no data on repeat doses in later pregnancies.[1]

RSV also needs its seasonal limit: September through January in most of the continental US.[1]

**QUESTION 2. Recalled live dose that is not counted**

**Yes to the proposal.** An excluded dose should be absent from every step, including vaccine conflict evaluation and any conflict date used in forecasting. Merely marking it "not valid" could still trigger spacing.

ACIP does not address this exact case, and its guidance pulls both ways:

- **For the proposal:** apart from named exceptions, only written, dated records count, and vaccination should not be postponed for want of records.[8] [Our note: OpenEvidence's wording paraphrased here; unverified against CDC's page.]
- **For caution:** providers should ensure no live injectable or intranasal vaccine was given in the previous 28 days. If one was, the second dose does not count and must be repeated at least 4 weeks later.[9]

**The stated reason needs softening.** Evidence on recall is mixed:

- In US teens, recall-only reports had false-positive rates of 61.4% for MMR and 26.2% for varicella.[10]
- In younger children, agreement with records for MMR was 83% and 97%.[11][12]
- One cohort found accuracy did not change with time since vaccination. These studies did not specifically test recall within 28 days, so "recent recall is more reliable" is plausible but unproven.[13]

**Corrections to add**

1. **Show an alert beside the live vaccine recommendation** when the recalled date is, or could be, within 28 days: "Parent reports [vaccine] on [date]; not documented and not used for spacing. Verify before giving a live vaccine. If it was given, wait until [date + 28 days]."
2. **If a documented live dose already followed the recalled one within 28 days,** keep it valid and flag it for review.
3. **Recalled nasal influenza vaccine is different.** Influenza recall is accepted, so a recalled nasal (live) dose counts and must trigger the 4-week spacing. If the type is unknown, do not delay, but show the alert.[14]
4. **No alert** for live vaccines given the same day, or for oral rotavirus or oral typhoid vaccine.[9]

Closing offer from OpenEvidence (not asked): whether a maternal RSV dose given outside 32w0d–36w6d should count, or whether the infant still needs RSV antibody.

### References

1. Use of the Pfizer Respiratory Syncytial Virus Vaccine During Pregnancy for the Prevention of Respiratory Syncytial Virus-Associated Lower Respiratory Tract Disease in Infants: Recommendations of the Advisory Committee on Immunization Practices - United States, 2023. Fleming-Dutra KE, Jones JM, Roper LE, et al. MMWR. 2023;72(41):1115-1122. doi:10.15585/mmwr.mm7241e1.
2. Use of Tetanus Toxoid, Reduced Diphtheria Toxoid, and Acellular Pertussis Vaccines: Updated Recommendations of the Advisory Committee on Immunization Practices - United States, 2019. Havers FP, Moro PL, Hunter P, Hariri S, Bernstein H. MMWR. 2020;69(3):77-83. doi:10.15585/mmwr.mm6903a5.
3. Adult Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
4. Development and Validation of ICD-10-CM-based Algorithms for Date of Last Menstrual Period, Pregnancy Outcomes, and Infant Outcomes. Chomistek AK, Phiri K, Doherty MC, et al. Drug Safety. 2023;46(2):209-222. doi:10.1007/s40264-022-01261-5.
5. Identification of pregnancies and infants within a US commercial healthcare administrative claims database. Bertoia ML, Phiri K, Clifford CR, et al. Pharmacoepidemiology and Drug Safety. 2022;31(8):863-874. doi:10.1002/pds.5483.
6. Methods for Estimating the Due Date. Committee on Obstetric Practice. Obstetrics and Gynecology. 2017;129(5):e150-e154. doi:10.1097/AOG.0000000000002046.
7. Ultrasound in Pregnancy. Committee on Practice Bulletins—Obstetrics and American Institute of Ultrasound in Medicine. Obstetrics and Gynecology. 2016;128(6):e241-e256. doi:10.1097/AOG.0000000000001815.
8. Vaccine Administration: Before Giving Vaccine. CDC. Advisory Committee on Immunization Practices (2025).
9. Timing and Spacing of Immunobiologics. CDC. Advisory Committee on Immunization Practices (2024).
10. Validity of Parent-Reported Vaccination Status for Adolescents Aged 13-17 Years: National Immunization Survey-Teen, 2008. Dorell CG, Jain N, Yankey D. Public Health Reports. 2011;126 Suppl 2:60-9. doi:10.1177/00333549111260S208.
11. Errors and Correlates in Parental Recall of Child Immunizations: Effects on Vaccination Coverage Estimates. Suarez L, Simpson DM, Smith DR. Pediatrics. 1997;99(5):E3. doi:10.1542/peds.99.5.e3.
12. Measuring the Timeliness of Childhood Vaccinations: Using Cohort Data and Routine Health Records to Evaluate Quality of Immunisation Services. Walton S, Cortina-Borja M, Dezateux C, et al. Vaccine. 2017;35(51):7166-7173. doi:10.1016/j.vaccine.2017.10.085.
13. The Impact of Time Since Vaccination and Study Design on Validity in Parental Recall of Childhood Vaccination Status in the All Our Families Cohort. Rafferty E, Hetherington E, Tough S, et al. Vaccine. 2018;36(21):2953-2959. doi:10.1016/j.vaccine.2018.04.045.
14. Interim Clinical Considerations for the Use of Seasonal Influenza Vaccines in the United States. CDC. Advisory Committee on Immunization Practices (2026).
15. ACP Supports Updated Adult Vaccination Schedules From AAFP and ACOG. Goldman JM, Mitchell KM, Hopkins RH. Annals of Internal Medicine. 2026;179(11):1625-1641. doi:10.7326/ANNALS-26-03113.
16. Maternal Immunizations. ACOG Immunization, Infectious Disease, and Public Health Preparedness Expert Work Group. Obstetrics and Gynecology. 2026;147(5):e123-e128. doi:10.1097/AOG.0000000000006230.
17. The impact of maternal respiratory syncytial virus vaccination on infant and perinatal outcomes: a systematic review and meta-analysis of randomized controlled trials. Lopes JR, Martins Esteves I, Dias SO, et al. Journal of Perinatology. 2026;46(5):739-747. doi:10.1038/s41372-026-02675-0.
18. RSV Prefusion F Protein–Based Maternal Vaccine — Preterm Birth and Other Outcomes. Dieussaert I, Hyung Kim J, Luik S, et al. NEJM. 2024;390(11):1009-1021. doi:10.1056/NEJMoa2305478.

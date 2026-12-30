# OpenEvidence 2026-12-29: stem cell transplant recorded with no transplant date, do earlier Hib doses count?

Question as asked (pasted by Grey 2026-12-29):

```
Stem cell transplant recorded with no transplant date: do earlier Hib doses count?

CDC's immunization decision-support logic (CDSi) gives a recipient of a hematopoietic stem cell transplant a 3-dose Hib series: dose 1 from 6 months after the transplant (recommended 6 to 12 months after), then two more doses at least 4 weeks apart, "regardless of vaccination history". The first dose's interval is measured from the transplant date.

A chart often says only that the patient is a transplant recipient (a problem-list code) and gives no transplant date. CDSi's rule for a missing interval date is to assume 01/01/1900, so every Hib dose on record then counts toward the post-transplant series. Example: an infant aged 11 weeks, coded as a transplant recipient with no date, with Hib doses at 7 and 11 weeks. Both doses count as post-transplant doses 1 and 2, and the third is forecast 4 weeks later, at about 15 weeks of age, where the routine schedule recommends it at 6 months.

1. When the record says transplant recipient but gives no transplant date, should a forecasting system count the Hib doses already on record toward the post-transplant series, count none of them, or do something else?
2. If none count, what should it forecast: the 3-dose series starting now, the routine age-based schedule, or no dates with a note asking for the transplant date?
3. Does the answer change with age (an infant, where the transplant cannot be 6 months old, against an adult with doses decades back)?
4. Should the clinician see a note in every such case, and what should it say?

Give the reason and a source for each answer.
```

Answer, verbatim (figure captions omitted):

### Practice Guideline

The CDC recommends **revaccinating every hematopoietic stem cell transplant (HSCT) recipient with 3 Hib doses, 6–12 months after successful transplant, regardless of vaccination history**, with at least 4 weeks between doses.[1]

- **Earlier doses do not substitute.** Patients vaccinated more than 14 days before chemotherapy normally need no revaccination, but HSCT recipients are the stated exception.[1]
- **Routine infant schedule, for comparison:** a primary series of 3 doses (PRP-T) or 2 doses (PRP-OMP) from age 2 months, then a booster at 12–15 months.[1]

**Count none of the doses on record unless one can be shown to fall at least 6 months after the transplant.** Forecast the 3-dose series from the earliest date that is certain to be valid, and ask for the transplant date.

The ACIP and AAP texts cited here do not address an undated transplant. The rules below are inferences from them. The CDSi behavior is taken as described in the question, so these rules would be a local departure from CDSi, to be documented and raised with CDC.

**1. Should the recorded doses count?**

**No, not by default.** Transplant gradually removes immune memory from earlier vaccination, so doses given before it should be repeated.[2] The 1900 default makes every dose pass the "6 months after" test, so missing data becomes evidence of protection.

The two possible errors are unequal:

- **Counting wrongly** can close the series and leave a high-risk patient unprotected.
- **Not counting wrongly** costs extra doses. The AAP calls repeat vaccination safe and acceptable when a history is in question, and Hib reactions are uncommon and typically mild.[3][4]

ACIP also accepts only written, dated records as evidence of vaccination, with few exceptions.[5] By analogy, an undated transplant cannot validate a dose.

**Use the dates the chart does have.** The transplant happened between birth and the date a "transplant status" code was first recorded:

| Hib dose given | Count it? | Reason | References |
| --- | --- | --- | --- |
| Before age 6 months | Never | Cannot be 6 months after any transplant | [1], [2] |
| At least 6 months after the code was first recorded | Yes | Must be at least 6 months after transplant | [1], [2] |
| In between | No, mark "undetermined" | Re-evaluate when the date is entered | [1], [5] |

The second row holds only if the code means a completed transplant, not a planned one, and there has been no later transplant. Replacing 1900 with the birth date fixes the infant case but not the adult one.

**2. What should it forecast?**

**The 3-dose post-transplant series, with dose 1 dated by what is known:**

- **Code first recorded 6 or more months ago:** dose 1 is due now, then two more doses at least 4 weeks apart. ACIP says not to postpone vaccination because records are missing, and to treat the person as susceptible if they cannot be found in a reasonable time.[5]
- **Code recorded less than 6 months ago, or its date is unknown:** give no firm due date. Show "Transplant date needed; dose 1 is due now if the transplant was at least 6 months ago." The latest fallback is 6 months after the code's first recorded date (or after today, if that is unknown).
- **Any recent uncounted dose:** still keep at least 4 weeks before the next one.

**Do not default to the routine schedule.** It credits earlier doses, while CDC supports the 3-dose post-transplant schedule whether or not Hib was given before.[2] Use it only if the code is wrong or the transplant has not happened yet.

**3. Does age change the answer?**

**The counting rule stays the same; the certainty and the forecast date change.**

- **Infant aged 11 weeks:** neither dose can count.
  - **Earliest possible dose 1:** age 6 months, and only if transplanted at birth.
  - **Date certain to be valid:** about 8.5 months of age, if the code was recorded at 11 weeks.
  - **The 15-week forecast is wrong.** It could also mark the series complete before any valid post-transplant dose and drop the 12–15 month booster.
  - **The code is plausible at this age.** Median age at transplant for severe combined immunodeficiency was 111 days in 2010–2018.[6]
  - **If the code is wrong:** the routine third dose is at 6 months for PRP-T products; PedvaxHIB has no 6-month dose.[7]
- **Adult with doses decades ago:** the doses could be before or after transplant, so they are undetermined and do not count. If the transplant was clearly over 6 months ago, start now. An approximate year is enough.
- **No upper age limit in US guidance:** CDC says "regardless of vaccination history or age", and the AAP says all ages, though Hib vaccines are not licensed above age 5 years. A 2026 review tabulating European (ECIL) and IDSA schedules lists Hib as not routinely indicated from age 5.[2][4][8]

**4. Should the clinician see a note?**

**Yes, in every undated case, until a date is entered or three doses are proven valid.** The missing date changes the forecast, and only the clinician can supply it. ACIP advises actively seeking missing records from previous providers, registries and personal records.[5] That advice concerns vaccine records; applying it to the transplant date is an extension.

Make it a passive note, not an interruptive alert. Show it once per patient, because the same date also drives pneumococcal, DTaP/Tdap, polio, hepatitis B and MMR timing.

**Suggested general text:**

> **Transplant date missing: Hib forecast is provisional.** This patient is recorded as a stem cell transplant recipient, but no transplant date is on file. [Number] Hib dose(s) on record were not counted because they cannot be confirmed as given at least 6 months after transplant. Three doses are recommended starting 6–12 months after transplant, regardless of earlier vaccination.

>

> **Action:** Enter the transplant date (month and year, or best estimate; use the most recent transplant). If it was at least 6 months ago, dose 1 is due now. If the patient has not had a stem cell transplant, correct the problem list and the routine schedule will apply.

**For infants under 6 months, replace the "dose 1 is due now" sentence with:**

> No post-transplant Hib dose can be due before 6 months of age. Confirm timing with the transplant team.

Would you like to explore whether the same missing-date rule should apply to pneumococcal, DTaP, polio and MMR doses after stem cell transplant?

### References

1. Prevention and Control of Haemophilus Influenzae Type B Disease: Recommendations of the Advisory Committee on Immunization Practices (ACIP). Briere EC, Rubin L, Moro PL, et al. MMWR. Recommendations and Reports : Morbidity and Mortality Weekly Report. Recommendations and Reports. 2014;63(RR-01):1-14.
2. Altered Immunocompetence. CDC. Advisory Committee on Immunization Practices (2024).
3. Unknown or Uncertain Immunization Status. Committee on Infectious Diseases, American Academy of Pediatrics. Red Book: 2024–2027 Report of the Committee on Infectious Diseases. 2024.
4. Haemophilus influenzae Infections. Committee on Infectious Diseases, American Academy of Pediatrics. Red Book: 2024–2027 Report of the Committee on Infectious Diseases. 2024.
5. Timing and Spacing of Immunobiologics. CDC. Advisory Committee on Immunization Practices (2024).
6. Measuring the Effect of Newborn Screening on Survival After Haematopoietic Cell Transplantation for Severe Combined Immunodeficiency: A 36-Year Longitudinal Study From the Primary Immune Deficiency Treatment Consortium. Thakar MS, Logan BR, Puck JM, et al. Lancet (London, England). 2023;402(10396):129-140. doi:10.1016/S0140-6736(23)00731-6.
7. Child and Adolescent Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
8. Factors Affecting Immune Reconstitution Post‐Allogeneic HSCT in Children: The Case for an Individualized Approach to Vaccination. Buvelot H, Baleydier F, Pittet L, Blanchard-Rohner G. European Journal of Haematology. 2026;116(4):336-349. doi:10.1111/ejh.70085.
9. Recommended Adult Immunization Schedule, United States, 2024 *. Murthy N, Wodi AP, McNally VV, et al. Annals of Internal Medicine. 2024;177(2):221-237. doi:10.7326/M23-3269.
10. Recommended Adult Immunization Schedule, United States, 2023. Murthy N, Wodi AP, Cineas S, Ault KA, Advisory Committee on Immunization Practices. Annals of Internal Medicine. 2023;176(3):367-380. doi:10.7326/M23-0041.
11. Approach and Management of Abnormal T-Cell Receptor Excision Circles on Newborn Screening. Silva AHL, Rabbat J, Amin S. NeoReviews. 2026;27(10):e634-e644. doi:10.1542/neo.27-10-055.
12. Updated EBMT/ESID inborn errors working party guidelines for haematopoietic stem cell transplantation for inborn errors of immunity and metabolism. Albert MH, Lankester AC, Wynn R, et al. Bone Marrow Transplantation. 2026;61(7):791-804. doi:10.1038/s41409-026-02906-0.

## Notes on the answer (ours, not OpenEvidence's)

- The answer calls its rules "inferences" from ACIP and AAP texts that "do not address an undated transplant", and "a local departure from CDSi, to be documented and raised with CDC".
- Its closing offer (the same rule for pneumococcal, DTaP, polio and MMR) was not taken up. In CDSi 4.66 only one series measures an interval from observation 171, the transplant date: "Hib risk 3-dose series" (counted 2026-12-29 in the engine's generated antigen data: one use, in hib.dart).
- References 9 to 12 are cited only by the figures, which are omitted here.

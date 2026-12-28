# OpenEvidence 2026-12-27: does a condition apply on its end date; intervals from an end-only event

Question as asked (pasted by Grey 2026-12-27):

```
Context: an immunization forecasting engine implementing CDC's Clinical Decision Support for Immunization (CDSi) logic reads conditions from the medical record. A record can carry a date the condition began and a date it ended (resolved, or the pregnancy ended). CDSi gives each patient observation a single "observation date" ("the date which a clinician determined the patient observation occurred or will occur") and calls an observation active when it is "applicable to a patient at the time of an evaluation or forecast". It never says how long an observation stays applicable or how to treat an end date.

Question 1. When a record says a condition ended on a given date, does the condition still apply on that date itself?

Examples:
a) Moderate or severe acute illness, recorded as resolved on 1 March. Is vaccination on 1 March still deferred for the illness?
b) Pregnancy, recorded as ended (delivery) on 1 March. Is MMR or varicella vaccine contraindicated on 1 March?
c) Any other contraindication or precaution recorded with an end date.

Our proposal: the end date is the first day the condition no longer applies. So vaccination is not deferred for (a) on 1 March, and (b) postpartum MMR and varicella can be given on 1 March. Our reasons: CDC says to vaccinate as soon as the acute illness has improved, and Immunize.org says MMR can be given any time after delivery, before discharge. Is that right, or should the end date itself still count as affected?

Question 2. Some CDSi intervals are measured from the date of an event rather than from a previous dose: Hib doses after a hematopoietic stem cell transplant are timed from the transplant date, and measles, mumps and rubella doses from the date antiretroviral therapy began. If the record gives only an end date for that event (no start or onset date), what should the engine do?

Options:
a) Measure the interval from the end date. The interval then starts later than it really did, so the next dose comes later than it would with the true date.
b) Treat the event date as unknown, and forecast without that interval, with a note asking the clinician for the date.
c) Something else.

Our proposal: (a), because a later start never brings a dose earlier than recommended. Is that right?
```

Answer, verbatim (figure captions omitted):

**Question 1: yes, the end date should be the first day the condition no longer applies**, for acute illness and for pregnancy. It should not be a universal rule, because some conditions need a waiting period after they end and others never clear.

**Question 2: option (a) is not safe as a general rule.** It is a tolerable, labelled fallback for transplant. For antiretroviral therapy (ART) it is wrong, because an ART end date means treatment stopped, and it could **trigger MMR in a patient with untreated HIV**. The event date should be treated as unknown and requested, but the interval should not be silently dropped as in (b).

CDSi does not settle either point, so these are local policy decisions to document and, ideally, confirm with CDC's CDSi team.

**Question 1: the end date itself**

- **(a) Acute illness: do not defer on 1 March.** CDC says to vaccinate as soon as the illness has improved, and ACIP's MMR statement says to defer until recovery. "Resolved" meets both. Convalescence is not a contraindication or precaution.[1][2]
- **(b) Pregnancy: MMR and varicella are not contraindicated on 1 March.**
  - The adult schedule places postpartum MMR after pregnancy and before discharge. ACIP says to vaccinate rubella-susceptible women immediately after delivery. Counting the delivery date as pregnant could miss that window.[3][2]
  - Postpartum varicella follows the same logic: the first dose is given before discharge if there is no evidence of immunity.
  - Anti-Rho(D) globulin or blood products at delivery should not delay postpartum MMR in women without rubella immunity. Test for immunity at least 3 months later. This exception is written for MMR, not varicella.[2]
- **(c) Other conditions: the rule depends on the type.**

| Type | Examples | What the end date should do | References |
| --- | --- | --- | --- |
| Temporary state | Acute illness, pregnancy | Clears on the end date | [1], [2] |
| State with a waiting period | High-dose steroids for ≥14 days: live vaccines wait at least 1 month after stopping. Chemotherapy: live vaccines wait ≥3 months | Starts the waiting period; does not clear the condition | [4], [5] |
| One-time event | Transplant, antibody-containing blood product | Nothing; time from the event itself | [4], [6] |
| Permanent history | Anaphylaxis to a vaccine component; intussusception or SCID (rotavirus) | Does not clear; flag for clinician review | [1] |

**Safeguards for this rule**

- **Estimated due dates:** only a confirmed end of pregnancy should clear the contraindication. A due date stored as an end date would clear it in a patient who is still pregnant.
- **Medication end dates:** these usually mean the last day taken, so the patient is still exposed that day. For example, varicella vaccine carries a precaution for acyclovir, famciclovir or valacyclovir taken within the previous 24 hours.[1]
- **Data standard:** HL7 FHIR treats the end of a period as inclusive. "Clears on the end date" should therefore be an explicit clinical rule, not a default of the date library.
- **Partial dates:** if only the month is known, use the last day of that month as the end date.

**Question 2: only an end date for an anchoring event**

The argument that a later start never brings a dose too early holds only if the end date falls on or after the event and the event still means the same thing. It has three gaps:

1. **ART reverses meaning.** ACIP defines effective ART as at least 6 months on ART plus CD4 criteria met for at least 6 months. HIV guidelines say not to give MMR when HIV is uncontrolled, including when the patient is not on ART. Counting 6 months from the stop date would forecast a live vaccine when it should be withheld.[2][7]
2. **Valid doses can be rejected.** Suppose the transplant was on 10 January and the recorded end date is 10 March. A Hib dose on 15 July is more than 6 months after transplant, but the engine would call it too early and ask for a repeat.
3. **Delay has a cost.** Transplant recipients are at increased risk of Hib disease, and CDC starts the 3-dose Hib series 6 months after transplant. If the "end" is a problem-list closure years later, the delay could be years.[4]

Option (b) has the opposite flaw: without the interval, Hib could be forecast as due now, less than 6 months after transplant.

**Recommended approach (c)**

**Transplant (Hib)**

- Keep the transplant on record as a past event. An end date must not make it inactive, or the revaccination recommendation could disappear.
- Treat the end date as the **latest possible transplant date**, not the actual one.
- **If end date + 6 months has passed:** the minimum interval is certainly met, so forecast Hib as due.
- **If it has not passed:** show "transplant date needed", with end date + 6 months as a provisional latest date.
- Do not invalidate a past dose using the end date alone. Mark it "cannot evaluate" until the true date is known.
- If there was more than one transplant, time from the most recent.

**ART (MMR)**

- Never measure from the end date, and do not forecast MMR from this rule.
- Ask for the ART start date, whether the patient is currently on ART, and recent CD4 results.
- Even with a known start date, a recorded end date means the "on ART for at least 6 months" condition is not currently met, unless ART was restarted or the entry reflects only a regimen change.
- Severe immunosuppression (CD4 <200 cells/mm³ or <15%) remains a contraindication to MMR.[8]

**Suggested specification wording**

- "A temporary condition applies from its start date up to, but not including, its confirmed end date. Any post-condition waiting period begins on the end date."
- "An end date is never substituted for a missing event date. It may be used only as the latest possible date of a one-time event, and any resulting forecast is labelled provisional."

### References

1. General Best Practices for Immunization. Advisory Committee on Immunization Practices (2024).
2. Prevention of Measles, Rubella, Congenital Rubella Syndrome, and Mumps, 2013: Summary Recommendations of the Advisory Committee on Immunization Practices (ACIP). Huong Q. McLean, Amy Parker Fiebelkorn, Jonathan L. Temte, Gregory S. Wallace. Advisory Committee on Immunization Practices.
3. Adult Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
4. Altered Immunocompetence. CDC. Advisory Committee on Immunization Practices (2024).
5. Survivorship. National Comprehensive Cancer Network. Updated 2026-07-22.
6. Timing and Spacing of Immunobiologics. CDC. Advisory Committee on Immunization Practices (2024).
7. Guidelines for the Prevention and Treatment of Opportunistic Infections in Adults and Adolescents With HIV. Constance Benson, John Brooks, Shireesha Dhanireddy, et al. Office of AIDS Research Advisory Council (2026).
8. Guidelines for the Prevention and Treatment of Opportunistic Infections in Children With and Exposed to HIV. Gustavo Avira-Arill, Mariam Aziz, Debika Bhattacharya, et al. Office of AIDS Research Advisory Council (2026).

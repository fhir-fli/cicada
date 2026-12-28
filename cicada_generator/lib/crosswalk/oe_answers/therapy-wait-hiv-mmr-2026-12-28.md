# OpenEvidence 2026-12-28: waits after immunosuppressive and radiation therapy; MMR for a child with HIV off ART

Question as asked (pasted by Grey 2026-12-28):

```
An immunization forecasting engine implementing CDC's Clinical Decision Support for Immunization (CDSi) logic must decide how long two contraindications to live vaccines last after the therapy ends. CDC's CDSi data gives no waiting period for either:

- "Immunosuppressive therapy": "Do not vaccinate if the patient is undergoing immunosuppressive therapy. Immunosuppressive medications include those given to prevent solid organ transplant rejection, human immune mediators like interleukins and colony-stimulating factors, immune modulators like levamisol and BCG bladder-tumor therapy, and medicines like tumor necrosis factor alpha inhibitors and anti-B cell antibodies." It applies to MMR, varicella, yellow fever, dengue, live influenza (LAIV) and oral typhoid.
- "Radiation therapy": "Do not vaccinate if the patient is undergoing radiation therapy." Same vaccines.

For chemotherapy, the same data does give one: "including 14 days before the start of therapy and 3 months after the completion of therapy." For radiation therapy, CDC's data gives the same window only in its guidance for Hib vaccine in children aged 12 months to 5 years: "Do not vaccinate if the patient is undergoing radiation therapy, including 14 days before the start of therapy and 3 months after the completion of therapy." Its contraindication text for live vaccines gives none.

The engine knows the therapy's start and end dates from the record. It may also know the medication (for example RxNorm for rituximab, prednisone, tacrolimus), but often only a general code such as "immunosuppressive therapy".

Question 1: after the recorded end date, how long should each contraindication keep blocking live vaccines?

Our proposal:
a) Immunosuppressive therapy: 3 months after it ends. For anti-B-cell antibodies (rituximab, ocrelizumab, ofatumumab, obinutuzumab and similar) when the medication is known, 6 months. For high-dose corticosteroids alone (at least 20 mg/day prednisone or equivalent, or 2 mg/kg/day for a child under 10 kg, for 14 days or more), 1 month. When the medication is unknown, 3 months.
b) Radiation therapy: from 14 days before it starts to 3 months after it ends, as CDC's Hib guidance and chemotherapy say.
c) A therapy with no end date counts as ongoing.

Is that right? If not, give the period for each, and say whether any of these should also start before the therapy begins (as chemotherapy's 14 days do).

Question 2. A child with perinatal HIV infection has antiretroviral therapy (ART) recorded, but it has ended, or it has no start date. No CD4 result is in the record, and no severe immunosuppression is recorded. CDC's CDSi data has an MMR series for children vaccinated before ART was established, timed 6 months from the ART start date. Following your earlier advice, the engine no longer uses that series when ART is not known to be under way, and shows a note asking for the ART start date, current ART status and recent CD4 results.

If the child has never had MMR, CDC's routine schedule still forecasts MMR as due now. You said earlier that HIV guidelines advise against MMR when HIV is uncontrolled, including when the patient is not on ART.

Options:
a) Keep forecasting MMR from the routine schedule, with the note asking the clinician to confirm the CD4 count and ART status before giving it.
b) Withhold MMR (show it as not recommended until confirmed) whenever HIV infection is recorded and ART is not known to be under way.
c) Something else.

Our proposal: (a), because CDSi already withholds MMR when severe immunosuppression is recorded, and MMR is recommended for people with HIV without severe immunosuppression. Is that right?
```

Answer, verbatim (figure captions omitted):

Two things decide this: how long each drug class actually suppresses immunity after the last dose, and whether MMR guidance in HIV requires documented CD4 results and ART before a first dose. Let me check the ACIP, IDSA and HIV guideline wording on both, and the earlier advice you mention.

**Question 1: mostly right.** Your 3-month, 6-month, 1-month and radiation periods all match CDC's General Best Practices, which gives the numbers CDSi omits.[1] Three changes are needed: a window before therapy starts, longer handling for a few drugs, and a fix for infusions with no end date.

**Question 2: not (a).** Choose (c): show MMR as needed but on hold until a CD4 result is confirmed. The trigger should be the missing CD4 result, not ART status alone.

I worked from the CDSi text you quoted and did not check the CDSi files themselves.

## Question 1: how long to block

| Therapy | Block after it ends | Verdict on your proposal | References |
| --- | --- | --- | --- |
| Immunosuppressive therapy, drug unknown | 3 months | Right as a default. From 3 to 6 months, add a note: "If this was an anti-B-cell drug, wait at least 6 months." | [1] |
| TNF inhibitors, interleukins, colony-stimulating factors | 3 months | Right | [1] |
| Anti-B-cell antibodies | 6 months minimum | Right, but don't clear silently at 6 months (see below) | [1] |
| High-dose corticosteroids alone, 14 days or more | 1 month | Right, including your dose definition | [1], [2] |
| High-dose corticosteroids, under 14 days | None after stopping | Add | [2] |
| Transplant anti-rejection drugs | 2 months per CDC | 3 months is a safe simplification. Use 2 only if the record confirms a transplant and that all anti-rejection therapy has stopped. | [1] |
| Leflunomide, teriflunomide | At least 6 months | 3 is too short. The teriflunomide label says to avoid some vaccines for at least 6 months; leflunomide becomes the same active compound. | [3], [4] |
| Alemtuzumab, cladribine | No automatic expiry; clinician confirms recovery | Add. The cladribine label requires normal white cell counts. After alemtuzumab, full T-cell recovery may take more than 12 months. | [5], [6] |
| Radiation therapy | 3 months | Right. CDC groups radiation with chemotherapy and says at least 3 months. | [1] |

**Anti-B-cell drugs.** Add ublituximab, inebilizumab and blinatumomab to your list. CDC says at least 6 months and notes that some experts recommend longer.[1] Labels for ocrelizumab, ofatumumab, obinutuzumab, ublituximab and inebilizumab instead say to wait until B cells recover.[7][8][9][10][11] After ofatumumab, median recovery is 24.6 weeks, so many patients will not have recovered at 6 months.[8] At that point, change the block to a "confirm B-cell recovery" caution.

**Shorter intervals exist.** The American College of Rheumatology allows shorter holds, such as one dosing interval for TNF inhibitors.[12] CDC's 3 months is the better default for an engine built on CDC logic.

### Should the block start before therapy?

Yes, for both contraindications. CDC's own text is inconsistent: one section says live vaccines should be given 2 or more weeks before these therapies, and another says to wait 4 weeks after a live vaccine before starting.[1] The AAP Red Book and CDC Yellow Book both say at least 4 weeks.[2][13]

- **Days 1–14 before the start:** block. This matches CDSi's chemotherapy window. CDC also treats patients vaccinated in this window, or during therapy, as unimmunized. They should be revaccinated at least 3 months after therapy if immunity has recovered.[1]
- **Days 15–28 before the start:** show a caution, not a block. This tiering is my judgment, to reconcile the two figures.
- **B-cell-depleting drugs and cladribine:** block for 28 days, because most of their labels say at least 4 weeks (cladribine 4 to 6). The blinatumomab label says 2 weeks.[7][8][10][11][5][14]

### Your rule (c): no end date means ongoing

This is right for daily medicines. These points are implementation judgment:

- **Infusions:** a single rituximab dose may never have an end date, so it would block forever. Count from the last recorded infusion unless repeat dosing is planned.
- **Several therapies:** use the latest expiry. Stopping prednisone does not clear a patient still taking tacrolimus.
- **Route and dose:** topical, inhaled and low-dose steroids should not trigger the block. Apply the same route check to topical tacrolimus.[1]
- **Stem cell transplant:** keep it as a separate rule. MMR and varicella wait 24 months, and only if the patient is immunocompetent.[13]

## Question 2: HIV, ART not known to be under way, no CD4 result

### A correction to the premise

I can't see the earlier advice you mention in this conversation. As quoted, it is too broad. The "do not give MMR if not on ART" rule comes from the **adult and adolescent** HIV guideline.[15] The pediatric guidance I found does not require ART before a first MMR dose; it relies on CD4.[16][17]

### Why (a) falls short

Your reasoning treats "no severe immunosuppression recorded" as "no severe immunosuppression." CDC defines its absence by documented values:[1]

- **Age 5 and under:** CD4 percentage must be at least 15% for at least 6 months.
- **Over 5:** CD4 percentage at least 15% and count at least 200 for at least 6 months.

If only a count or only a percentage is available, CDC allows either to be used, with age-specific counts for younger children.[1] I found no rule for having neither, so withholding is an inference, though a well-supported one.

The risk is also higher in this child. In a trial of planned ART interruption, children's CD4 counts fell rapidly in the first 12 weeks.[18] Severe and fatal measles has been reported after vaccination in HIV-infected children, including pneumonitis in a severely immunosuppressed patient.[19]

### Why (b) isn't quite right either

It would withhold MMR from a child who is off ART but has adequate, current CD4 results, and who qualifies under pediatric guidance.[16] It would also miss a child on ART with no CD4 result, who has the same data gap.

### Recommended logic

| Record shows | MMR status | References |
| --- | --- | --- |
| CD4 below threshold, or severe immunosuppression recorded | Contraindicated | [16] |
| No CD4 result, or only results from before ART stopped | **Needed, on hold: confirm CD4** | [1], [18] |
| CD4 meets threshold for 6 months, with a result since ART stopped | Due now (child) | [16] |
| Adolescent known to be off ART or with virologic failure | Withhold, whatever the CD4 | [15] |

The guidelines do not say how recent the CD4 must be. Requiring a result after ART stopped, and within about 6 months, is a reasonable setting but a judgment call.

If the engine can only show "due" or "not recommended," use "not recommended until confirmed" for the no-CD4 row.

### What the note should say

> MMR is needed but on hold. HIV infection is recorded with no current CD4 result, and ART is not confirmed. Check CD4 percentage and count now, and confirm ART status and dates. Give MMR promptly if CD4 criteria are met. If exposed to measles, seek urgent advice about immune globulin.

- **The hold must not become permanent.** Measles can be severe or fatal in people with HIV, so this should appear as an urgent task.[17]
- **Exposure:** ACIP says some experts include people with HIV who lack recent confirmation of immune status among those who should get intravenous immune globulin after exposure.[19]
- **Doses given before effective ART:** for perinatal HIV, these don't count. Two more doses are needed once ART is established, unless there is other evidence of immunity.[19]
- **Never substitute MMRV** in anyone with HIV.[1]
- **Varicella** also depends on CD4 (at least 15% in children), so apply the same hold.[1]

### References

1. Altered Immunocompetence. CDC. Advisory Committee on Immunization Practices (2024).
2. Immunization and Other Considerations in Immunocompromised Children. Committee on Infectious Diseases, American Academy of Pediatrics. Red Book: 2024–2027 Report of the Committee on Infectious Diseases. 2024.
3. Aubagio. Food and Drug Administration. Updated date: 2026-02-20.
4. Arava. Food and Drug Administration. Updated date: 2025-06-04.
5. Mavenclad. Food and Drug Administration. Updated date: 2026-05-27.
6. Campath. Food and Drug Administration. Updated date: 2025-11-05.
7. OCREVUS. Food and Drug Administration. Updated date: 2026-11-13.
8. KESIMPTA. Food and Drug Administration. Updated date: 2026-04-01.
9. Gazyva. Food and Drug Administration. Updated date: 2026-12-11.
10. BRIUMVI. Food and Drug Administration. Updated date: 2026-02-19.
11. UPLIZNA. Food and Drug Administration. Updated date: 2026-09-21.
12. 2022 American College of Rheumatology Guideline for Vaccinations in Patients With Rheumatic and Musculoskeletal Diseases. Bass AR, Chakravarty E, Akl EA, et al. Arthritis & Rheumatology (Hoboken, N.J.). 2023;75(3):333-348. doi:10.1002/art.42386.
13. Immunocompromised Travelers. Camille N. Kotton, Andrew T. Kroger, and David O. Freedman. CDC Yellow Book.
14. BLINCYTO. Food and Drug Administration. Updated date: 2026-04-14.
15. Guidelines for the Prevention and Treatment of Opportunistic Infections in Adults and Adolescents With HIV. Constance Benson, John Brooks, Shireesha Dhanireddy, et al. Office of AIDS Research Advisory Council (2026).
16. Guidelines for the Prevention and Treatment of Opportunistic Infections in Children With and Exposed to HIV. Gustavo Avira-Arill, Mariam Aziz, Debika Bhattacharya, et al. Office of AIDS Research Advisory Council (2026).
17. Measles. Committee on Infectious Diseases, American Academy of Pediatrics. Red Book: 2024–2027 Report of the Committee on Infectious Diseases. 2024.
18. The Immunological and Virological Consequences of Planned Treatment Interruptions in Children With HIV Infection. Klein N, Sefe D, Mosconi I, et al. PloS One. 2013;8(10):e76582. doi:10.1371/journal.pone.0076582.
19. Prevention of Measles, Rubella, Congenital Rubella Syndrome, and Mumps, 2013: Summary Recommendations of the Advisory Committee on Immunization Practices (ACIP). Huong Q. McLean, Amy Parker Fiebelkorn, Jonathan L. Temte, Gregory S. Wallace. Advisory Committee on Immunization Practices.

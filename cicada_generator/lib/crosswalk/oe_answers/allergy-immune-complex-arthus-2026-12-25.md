# OpenEvidence 2026-12-25 (second answer): Arthus precaution, immune-complex reactions after a dose, seven SNOMED vasculitis codes

Question: OE-ALLERGY-IMMUNE-COMPLEX-QUESTION.txt (3 questions; deleted once answered). Follows
allergy-agep-vasculitis-2026-12-25.md; question 2 revises that answer for records tied to a vaccine dose.
Answer pasted by Grey, verbatim below (figure captions dropped).

---

**Show a precaution warning for question 1, but do not hold the forecast. Warn on dose-linked immune-complex reactions for question 2. For question 3, set five of the seven concepts to verify and two to not met.** Question 2 revises the earlier "not met, ignored" ruling for records tied to a vaccine dose. It also needs a rabies-specific message, because the Imovax Rabies label restricts further doses after an immune complex-like reaction.[1]

**1. Arthus-type reaction after a tetanus- or diphtheria-toxoid dose**

**Yes, show the warning.** ACIP lists this precaution for DTaP, Tdap, DT and Td, and the July 2025 schedule addenda still carry it.[2][3][4] It is not a "severe allergic reaction", so that contraindication stays not met. Use a separate precaution message rather than verify, because the finding itself is actionable.

**Do not hold the forecast by default.** Show the dose with the warning and a calculated "defer until" date, and suppress automated reminders until then.

- **A precaution allows judgment.** Vaccination is generally deferred, but may be given if benefit outweighs risk.[2]
- **A hold can do harm.** It could stop a young child's DTaP series for 10 years with no one weighing the risk.
- **The date can be wrong.** It depends on a complete dose history and a correct Arthus diagnosis.
- **The warning must still be firm.** ACIP's 2018 text says these patients should not receive a tetanus toxoid–containing vaccine more often than every 10 years, even for wound prophylaxis. An optional site-level hold is defensible if it shows its reason and can be overridden.[5]

**Build details**

- **Trigger:** a previous dose containing either tetanus or diphtheria toxoid. The example wording mentions only tetanus, so add diphtheria.
- **Clock:** 10 years from the **last tetanus toxoid–containing dose**, not from the reaction. If 10 years have passed, show the history without a deferral. If the date is unknown, warn without a date.
- **Applies to:** DTaP, Tdap, DT, Td and combination vaccines containing them. ACIP's table lists no Arthus precaution for MenACWY or PCV.[2]
- **Conjugate vaccines as the trigger** (toxoid used as carrier protein): the table does not say whether these count. Verify is a reasonable policy choice.
- **Component-only records:** treat "tetanus toxoid" or "diphtheria toxoid" with an Arthus reaction as a trigger. Exclude tetanus immune globulin and antitoxin.

Suggested text: "Arthus-type reaction after a previous tetanus- or diphtheria-toxoid vaccine: ACIP precaution. Defer until [date], 10 years after the last tetanus-toxoid dose, including for wound care. Confirm the reaction: Arthus usually starts 4–12 hours after the dose, with severe pain, swelling and induration, sometimes hemorrhage or necrosis. Assess the need for tetanus immune globulin separately."

**2. Immune-complex vasculitis or serum sickness**

**After a vaccine dose: not met, with a warning.** This is a safety judgment, not an ACIP rule.

- **For warning:** a systemic immune-complex reaction could recur on re-exposure, and coded records rarely state organ involvement. Warn on all of them, not only those with documented organ disease.
- **Against treating it as a contraindication:** a systematic review found the literature does not establish a causal link between vaccination and vasculitis. The allergy practice parameter says some non-anaphylactic reactions need evaluation, but only a few contraindicate further doses.[6][7]
- **Scope:** warn only for the implicated vaccine and others sharing its antigen.
- **Consistency:** use the same message for Kawasaki disease, giant cell arteritis or Takayasu arteritis recorded after a dose, and for Arthus reactions after non-toxoid vaccines.

Suggested text: "Not a contraindication. Immune-complex reaction or vasculitis recorded after a previous dose of [vaccine]: clinical review before the next dose. Confirm diagnosis, timing, organ involvement and other causes; consider whether the dose is still needed (antibody titer where useful)."

**Rabies exception.** The Imovax label says people with "immune complex-like" reactions should receive no further doses unless they are exposed to rabies, or are truly likely to be unavoidably or inapparently exposed and have unsatisfactory titers.[1] Similar reactions are reported with the chick-embryo vaccine (PCECV).[8]

Suggested text: "Immune complex-like reaction after rabies vaccine: avoid further pre-exposure or booster doses unless exposure risk is high and titer is unsatisfactory. **Do not withhold post-exposure prophylaxis on this basis**; seek specialist or health department advice."

**Component only, no vaccine dose (for example neomycin): not met, no message.** The usual source is a therapeutic drug, while vaccines contain only trace amounts. CDC guidance reserves concern for anaphylactic reactions to neomycin and says delayed-type reactions are not a contraindication.[9] It does not address immune-complex reactions to neomycin, so this is an extrapolation. Two exceptions apply:

- The component is a toxoid (see question 1), or the record's text links the reaction to a vaccine.
- Another recorded reaction, such as anaphylaxis or an unspecified reaction, would itself be met or verify. The more serious verdict wins.

**3. The seven SNOMED CT concepts**

SNOMED's grouping is defensible by mechanism: the Chapel Hill nomenclature classes anti-GBM disease as immune-complex small-vessel vasculitis.[10] Mechanism alone does not capture severity, so assign these explicitly.

| Concept | Verdict | Reason | References |
| --- | --- | --- | --- |
| Goodpasture syndrome (anti-GBM) | **Verify** | Life-threatening kidney and lung disease caused by autoantibodies | [10], [11] |
| RA with systemic vasculitis | **Verify** | Can involve nerves, heart and other organs; serious prognosis | [12], [13] |
| RA with necrotizing vasculitis | **Verify** | Necrotizing arteritis is a criterion for systemic rheumatoid vasculitis | [12] |
| RA with aortitis | **Verify** | Large-vessel, organ-threatening disease |  |
| RA with arteritis | **Verify** | Vessels larger than in skin-limited small-vessel disease; extent unstated | [14] |
| RA with isolated nailfold vasculitis | **Not met** | Often occurs without systemic signs; does not reflect necrotizing systemic vasculitis | [15] |
| RA with nailfold and finger-pulp infarcts | **Not met** | Same benign lesion type (Bywaters lesions), which includes the finger pulp | [15], [16] |

- **Verify does not mean allergy.** None of the seven is a severe allergic reaction. Verify is used because the entry is either a serious event or a diagnosis misfiled as a reaction.
- **The two not-met concepts** still get the question 2 warning if recorded after a vaccine dose. Digital gangrene, ulcers or neuropathy in the same record should move them to verify.
- **Revaccination is not ruled out.** In one report, three patients with glomerular disease after COVID-19 vaccination had no relapse after further vaccination. That is very limited evidence.[17]
- **Check immunosuppression separately.** These patients often take drugs that matter more for live vaccines than the allergy entry does. Route that to the immunosuppression logic.

**Rule order:** explicit concept assignments first, then SNOMED hierarchy, then the dose-linked warning on top of any not-met verdict. Recheck descendants at each SNOMED release.

Would you like to explore how the forecaster should handle Guillain-Barré syndrome within 6 weeks of a tetanus-toxoid or influenza vaccine dose?

### References

1. Imovax Rabies. Food and Drug Administration (DailyMed).
2. General Best Practices for Immunization. Advisory Committee on Immunization Practices (2024).
3. Adult Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
4. Child and Adolescent Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
5. Prevention of Pertussis, Tetanus, and Diphtheria With Vaccines in the United States: Recommendations of the ACIP. Liang JL, Tiwari T, Moro P, et al. MMWR Recomm Rep. 2018;67(2):1-44. doi:10.15585/mmwr.rr6702a1.
6. Vasculitis as an Adverse Event Following Immunization - Systematic Literature Review. Bonetto C, Trotta F, Felicetti P, et al. Vaccine. 2016;34(51):6641-6651. doi:10.1016/j.vaccine.2015.09.026.
7. Adverse Reactions to Vaccines Practice Parameter 2012 Update. Kelso JM, Greenhawt MJ, Li JT, et al. J Allergy Clin Immunol. 2012;130(1):25-43. doi:10.1016/j.jaci.2012.04.003.
8. Rabies. Committee on Infectious Diseases, American Academy of Pediatrics. Red Book: 2024–2027. 2024.
9. Preventing and Managing Adverse Reactions. CDC. Advisory Committee on Immunization Practices (2024).
10. 2012 Revised International Chapel Hill Consensus Conference Nomenclature of Vasculitides. Jennette JC, Falk RJ, Bacon PA, et al. Arthritis Rheum. 2013;65(1):1-11. doi:10.1002/art.37715.
11. Goodpasture Syndrome and Anti-Glomerular Basement Membrane Disease. Reggiani F, L'Imperio V, Calatroni M, Pagni F, Sinico RA. Clin Exp Rheumatol. 2023;41(4):964-974. doi:10.55563/clinexprheumatol/tep3k5.
12. Rheumatoid vasculitis presenting in the absence of rheumatoid arthritis: a case-based review. Cromie DAJ, Stewart SK, Wright GD, Healy EG. Rheumatol Int. 2025;45(8):168. doi:10.1007/s00296-025-05926-z.
13. Rheumatoid vasculitis—down but not out. Watts RA. Nat Rev Rheumatol. 2014;10(5):261-2. doi:10.1038/nrrheum.2014.31.
14. Nomenclature of Cutaneous Vasculitis. Sunderkötter CH, Zelger B, Chen KR, et al. Arthritis Rheumatol. 2018;70(2):171-184. doi:10.1002/art.40375.
15. Skin Signs of Rheumatoid Arthritis and its Therapy-Induced Cutaneous Side Effects. Xue Y, Cohen JM, Wright NA, Merola JF. Am J Clin Dermatol. 2016;17(2):147-62. doi:10.1007/s40257-015-0167-z.
16. Skin Manifestations of Rheumatoid Arthritis, Juvenile Idiopathic Arthritis, and Spondyloarthritides. Chua-Aguilera CJ, Möller B, Yawalkar N. Clin Rev Allergy Immunol. 2017;53(3):371-393. doi:10.1007/s12016-017-8632-5.
17. Subsequent COVID-19 Prophylaxis in COVID-19 Associated Glomerulopathies. Boyle T, O'Lone E, Phua E, et al. Vaccines. 2023;11(7):1152. doi:10.3390/vaccines11071152.
18. Recommended Adult Immunization Schedule, United States, 2024. Murthy N, Wodi AP, McNally VV, et al. Ann Intern Med. 2024;177(2):221-237. doi:10.7326/M23-3269.
19. Recommended Adult Immunization Schedule, United States, 2023. Murthy N, Wodi AP, Cineas S, Ault KA, ACIP. Ann Intern Med. 2023;176(3):367-380. doi:10.7326/M23-0041.
20. Rheumatoid Vasculitis: A Diminishing Yet Devastating Menace. Kishore S, Maher L, Majithia V. Curr Rheumatol Rep. 2017;19(7):39. doi:10.1007/s11926-017-0667-3.

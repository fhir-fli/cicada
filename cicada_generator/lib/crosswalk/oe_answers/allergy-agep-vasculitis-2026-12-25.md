# OpenEvidence 2026-12-25: AGEP and vasculitis on the allergy verify path

Question: OE-ALLERGY-DELAYED-QUESTION.txt (2 questions; deleted once answered).
Asked because the 2026-12-13 build put AGEP (702617007) and vasculitis
(31996006), with subtypes, on the SJS/TEN/DRESS verify path with no ruling.
Answer pasted by Grey, verbatim below.

---

**1. AGEP: verify. 2. Vasculitis: verify by default, but not met for IgA vasculitis, hypersensitivity vasculitis and other subtypes that are immune-complex by definition.** ACIP defines the contraindication as a "severe allergic reaction (e.g., anaphylaxis)" to a prior dose or component, and that wording does not address AGEP or vasculitis.[1][2] Both verdicts are therefore clinical judgments extending the earlier ruling, not CDC statements.

**1. AGEP (702617007 and subtypes): verify**

- **Why not "not met":** AGEP is a T-cell-mediated, delayed reaction (type IVc), but it is classified as a severe cutaneous adverse reaction. SJS, TEN and DRESS are also delayed-type, so mechanism alone cannot separate AGEP from them. The delayed-type exclusion is meant for contact dermatitis and local reactions.[3][4][5]
- **Why not "met":** It is not anaphylaxis. It usually resolves within a few weeks, and its outcomes are generally more benign than those of SJS/TEN. A review of AGEP reported after vaccination found no proven causation and did not consider it a reason to avoid vaccination.[4][3]
- **Scope:** Apply this to both component and previous-dose records, whatever the recorded severity or criticality.
- **Related gap:** Generalized bullous fixed drug eruption is grouped with the same severe reactions and should also go to verify. Ordinary localized fixed drug eruption stays not met.[6][3]

**2. Vasculitis (31996006 and subtypes): split by subtype**

The unspecified code does not establish an immune-complex mechanism. [Drug-induced vasculitis](https://www.openevidence.com/rare-disease/drug-induced-vasculitis) also includes ANCA-associated disease, which can cause pulmonary-renal or cerebral involvement and for which rechallenge is considered unethical.[7] A bare "vasculitis" entry could be either.

| Recorded reaction | Verdict | Reason | References |
| --- | --- | --- | --- |
| Vasculitis, unspecified (31996006) | **Verify** | Mechanism and organ involvement unknown | [7], [8] |
| ANCA-associated vasculitis, including drug-induced | **Verify** | Not classic immune-complex disease; can be organ-threatening | [7] |
| IgA vasculitis (Henoch-Schönlein purpura) | **Not met** | Immune-complex mediated | [9], [10] |
| Hypersensitivity vasculitis (cutaneous IgM/IgG immune-complex vasculitis) | **Not met** | Skin-limited, immune-complex mediated | [11] |
| Serum sickness-related, cryoglobulinemic or urticarial vasculitis | **Not met** | Immune-complex mediated |  |
| Kawasaki disease, giant cell arteritis, Takayasu arteritis | **Not met** | Primary vasculitic diseases, not allergic reactions |  |
| Leukocytoclastic vasculitis, no further detail | **Not met** | Histologic pattern usually reflecting immune-complex small-vessel disease | [11] |
| Any other or unmapped subtype | **Verify** | Safe default |  |

- **Previous-dose records:** Use the same verdicts. Larger, higher-quality studies mostly found no causal association between vaccination and vasculitis. In children, common vaccines did not significantly increase IgA vasculitis risk (OR 1.6, 95% CI 0.8–3.0), although that interval does not exclude a modest increase.[12][13]
- **Limit of "not met":** It means only that the record is not this contraindication. Vasculitis with renal or other organ involvement after a vaccine dose still merits clinical review before another dose.

**Implementation**

1. **Code order:** Set 31996006 and its descendants to verify, then list the not-met subtypes as explicit exceptions. Check each exception's descendants so that an ANCA-associated concept does not inherit not met.
2. **Multiple reactions:** Use the most serious verdict: met, then verify, then not met. For example, AGEP plus anaphylaxis is met, and IgA vasculitis plus unspecified vasculitis is verify.
3. **Warning text:** For example: "Recorded reaction [reaction] to [component or vaccine] is not typical of anaphylaxis but may be serious. Confirm the diagnosis, the culprit, timing and organ involvement before vaccinating; consider allergy or specialist input."

**Net change to the current build:** AGEP stays at verify. Vasculitis stays at verify except for the not-met subtypes above.

Would you like to explore whether serum sickness after a previous vaccine dose should stay not met or go to verify?

### References

1. General Best Practices for Immunization. Advisory Committee on Immunization Practices (2024).
2. Adult Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
3. Severe cutaneous adverse reactions. Hung SI, Mockenhaupt M, Blumenthal KG, et al. Nature Reviews. Disease Primers. 2024;10(1):30. doi:10.1038/s41572-024-00514-0.
4. Acute Generalized Exanthematous Pustulosis: Clinical Features, Differential Diagnosis, and Management. Parisi R, Shah H, Navarini AA, et al. American Journal of Clinical Dermatology. 2023;24(4):557-575. doi:10.1007/s40257-023-00779-3.
5. Comprehensive Review of Acute Generalized Exanthematous Pustulosis (AGEP) in Children: An EAACI Task Force Report. Mori F, Sousa-Pinto B, Topal OY, et al. Pediatric Allergy and Immunology : Official Publication of the European Society of Pediatric Allergy and Immunology. 2026;37(12):e70598. doi:10.1111/pai.70598.
6. Severe Cutaneous Adverse Reactions Following Vaccination: A Systematic Review and Meta-Analysis. Ma KS, Shen CH, Chiang MH, Blumenthal KG, Chen ST. The Journal of Allergy and Clinical Immunology. In Practice. 2025;13(5):1057-1067. doi:10.1016/j.jaip.2025.02.006.
7. Drug- And Vaccine Induced ANCA-associated Vasculitis: An Overview. Tervaert JWC. Autoimmunity Reviews. 2025;:103924. doi:10.1016/j.autrev.2025.103924.
8. Drug Allergy: An Updated Practice Parameter. Roland Solensky, MD, David A. Khan, MD, I. Leonard Bernstein, MD, et al. American Academy of Allergy, Asthma, and Immunology.
9. A Spotlight on Drug-Induced Vasculitis. Yaseen K, Nevares A, Tamaki H. Current Rheumatology Reports. 2022;24(11):323-336. doi:10.1007/s11926-022-01088-0.
10. A Review of IgA Vasculitis (Henoch-Schönlein Purpura) Past, Present, and Future. Parums DV. Medical Science Monitor : International Medical Journal of Experimental and Clinical Research. 2024;30:e943912. doi:10.12659/MSM.943912.
11. Onset of leukocytoclastic vasculitis following covid-19 vaccination: case based comprehensive review. Miskovic R, Radovic S, Arandjelovic S, et al. Rheumatology International. 2024;44(11):2621-2635. doi:10.1007/s00296-024-05718-x.
12. Vasculitis as an Adverse Event Following Immunization - Systematic Literature Review. Bonetto C, Trotta F, Felicetti P, et al. Vaccine. 2016;34(51):6641-6651. doi:10.1016/j.vaccine.2015.09.026.
13. Vaccination and Risk of Childhood IgA Vasculitis. Piram M, Gonzalez Chiappe S, Madhi F, Ulinski T, Mahr A. Pediatrics. 2018;142(5):e20180841. doi:10.1542/peds.2018-0841.

# OpenEvidence 2026-12-26: allergy reaction roots and the audit's list and substance findings

Questions: OE-ALLERGY-ROOTS-1.txt and OE-ALLERGY-ROOTS-2.txt (deleted once answered; last
committed copy in git, PR #97). Answer pasted by Grey, verbatim below (figure captions omitted;
bracketed notes are ours).

**Both proposals are confirmed, except for the changes below.** The main ones are that arrest rhythms should count, physical and chronic urticarias should not count as skin signs, and injection site urticaria and the dialysis and contrast reactions should go to the clinician. These are clinical rulings on the terms as written. Concepts marked † are on neither list, so check whether the SNOMED release places them under these groups.

**Open 1: reaction groups**

| Concept | Move to | Why | References |
| --- | --- | --- | --- |
| Asystole; pulseless electrical activity† | **In**, under cardiac arrest | Both are cardiac arrest. In a UK audit of 40 perioperative anaphylaxis arrests, the first rhythm was PEA in 85% and asystole in 5%. | [1] |
| Ventricular fibrillation | Out, but **unrecognised**, never "non-allergic" | VF is usually a primary cardiac event, but VF or pulseless VT was the first rhythm in 10% of those arrests. | [1] |
| Skeeter syndrome; papular urticaria† | **Unrecognised** | These are local reactions to insect bites, not signs of a systemic reaction to a vaccine component. |  |
| Itching of left eye, itching of right eye | **Unrecognised** | The 2022 Brighton criteria require bilateral, new-onset eye signs. "Itching of eye" and "both eyes" stay in. | [2] |
| Chronic, dermatographic, cholinergic, solar, pressure, heat, aquagenic and acquired cold urticaria†; vibratory angioedema† | **Unrecognised** | The trigger is physical or unknown, not the recorded substance. Chronic urticaria and dermatographism are recognised mimics of vaccine anaphylaxis. | [3] |
| Congenital stridor† | **Non-allergic** | It is a structural airway problem. |  |

**Close the severity loophole.** An unrecognised reaction on a record marked severe is met, so septic shock marked severe would still count. Excluded terms that name another cause belong in **"non-allergic"**, not unrecognised:

- septic, cardiogenic, hypovolemic, hemorrhagic, toxic, burn, traumatic and neurogenic shock
- arrest due to trauma, drowning or pacemaker failure
- orthostatic, dialysis, surgical and Parkinson's hypotension, and pure autonomic failure
- menopausal flushing
- hereditary, acquired C1-inhibitor and ACE-inhibitor angioedema, which are bradykinin-mediated[4][5]

**Apply each exclusion across all groups.** SNOMED concepts can have several parents, so an excluded concept could re-enter through another group (for example, ACE-inhibitor angioedema through angioedema of tongue).

**Everything else in Open 1 is confirmed**, with these notes:

- **Basis:** The structure matches the World Allergy Organization (WAO) criteria: skin or mucosal signs plus a second system, or acute hypotension, bronchospasm or laryngeal involvement alone after a known or highly probable allergen.[6]
- **Gastrointestinal signs:** WAO requires these to be severe. The NIAID criteria accept persistent crampy pain or vomiting. The proposed list is broader than both, which is acceptable because a skin sign is also required.[6][2]
- **Drug-induced hypotension in, drug-induced flushing out:** This asymmetry is reasonable, because missing hypotension is the costlier error. [OpenEvidence's judgment, quoted verbatim.]
- **Vasovagal syncope** must stay out, as it is a common mimic.[3]
- **Hypotonic-hyporesponsive episode†** must not sit under shock or collapse. ACIP lists it as wrongly perceived as a contraindication to DTaP.[7]
- **Arthus reactions** are correctly cleared as an immediate allergy, but they must still trigger the separate tetanus and diphtheria toxoid precaution (defer until at least 10 years after the last tetanus toxoid dose).[7]

**Open 2: lists and substances**

1. **Latex contact urticaria and protein contact dermatitis: confirm.** Immunologic contact urticaria is IgE-mediated and can progress to anaphylaxis. Protein contact dermatitis is mainly or partly type I, and latex is a common cause. They should count as **skin signs only**. ACIP advises avoiding latex-containing packaging for severe anaphylactic latex allergy, and allows it for contact allergy. Either one alone should therefore raise at most a latex-sensitivity precaution (such as MenB-4C).[8][9][10][7]
2. **Injection-site terms: confirm the list removals, with one change.** Injection site urticaria should become **unrecognised**, not a skin sign.
   - The 2022 Brighton criteria exclude hives at the injection site, and the mRNA COVID-19 precaution specifies urticaria beyond the injection site. ACIP does list local urticaria among allergic reactions, so it should be verified rather than cleared.[2][11][10]
   - As a skin sign, a local hive plus a vasovagal faint would wrongly meet the contraindication.
   - The other three stay in "not an immediate allergy". Itching at the site is typical of delayed aluminium nodules, and aluminium sensitization does not contraindicate vaccination.[12]
3. **Allergic diarrhea, headache and migraine: confirm.**
4. **Egg: confirm, except cheese pudding, which stays in.** It is conventionally set with egg, like quiche. The effect is small: ACIP allows any influenza vaccine whatever the severity of egg allergy, so this matters mainly for yellow fever vaccine.[13]
5. **Argininosuccinic acid: confirm out.** It is a urea-cycle metabolite, not arginine.
6. **Aluminium hydroxide: confirm.** Immediate allergy to it is very rare, and most aluminium reactions are delayed and local. If the engine can request verification without a match, use that for anaphylaxis to a combination antacid.
7. **Lauromacrogol 400: confirm in.** A PEG-allergic patient had a positive skin prick test to a polidocanol product. The evidence is case-level, and PEG-allergic patients generally tolerate mRNA vaccines, so allergist review is a sensible next step after a match.[14][15]
8. **Antibiotic combinations: confirm in.** This differs from item 6 because neomycin is an established sensitizer. Most neomycin reactions are contact dermatitis, which the reaction lists already clear. ACIP advises allergist evaluation after neomycin anaphylaxis. In products that also contain bacitracin, bacitracin may be the actual cause.[10]
9. **Newborn findings and live birth surviving more than one year: confirm out.** None of them dates the end of the current pregnancy. Any resulting error leaves the pregnancy open, which withholds live vaccines rather than giving them.
10. **Retired links: confirm, except these, which become unrecognised:**
    - **Non-allergic hypersensitivity caused by radiocontrast media, by dialysis membrane, or during dialysis:** the names do not state severity, and many contrast reactions are only hives or nausea.
    - **First use syndrome of dialysis:** it covers both severe anaphylactoid reactions and mild chest or back pain.
    - **Allergic inhalant dermatitis and atopic dermatitis aggravated by type 1 immune reaction:** these are eczema, not acute skin signs. Protein contact dermatitis differs because its criteria include an urticarial or vesicular eruption within minutes of contact.[9]
    - **Injection site urticaria:** as in item 2.

Supraglottic edema, anaphylactic urticaria and all the non-allergic anaphylaxis terms stay severe on their own, since non-IgE anaphylaxis can be clinically identical to IgE-mediated anaphylaxis.[5] The five second-system terms also stay. Everything else reached only through a retired link is out.

### References

1. Cardiopulmonary Resuscitation in Special Circumstances. Soar J, Becker LB, Berg KM, et al. Lancet. 2021;398(10307):1257-1268. doi:10.1016/S0140-6736(21)01257-5.
2. Anaphylaxis: A 2023 Practice Parameter Update. Golden DBK, Wang J, Waserman S, et al. Ann Allergy Asthma Immunol. 2024;132(2):124-176. doi:10.1016/j.anai.2023.09.015.
3. Rapid progress in our understanding of COVID-19 vaccine allergy: A cause for optimism, not hesitancy. Banerji A, Norton AE, Blumenthal KG, Stone CA, Phillips E. J Allergy Clin Immunol. 2022;150(1):12-16. doi:10.1016/j.jaci.2022.03.023.
4. Chronic Urticaria Guidelines: 2026-2027 AAAAI/ACAAI Joint Task Force on Practice Parameters. Chu DK, Bernstein JA, et al. Ann Allergy Asthma Immunol. 2026;S1081-1206(26)01392-X. doi:10.1016/j.anai.2026.11.022.
5. Wilderness Medical Society Clinical Practice Guidelines on Anaphylaxis. Gaudio FG, Johnson DE, DiLorenzo K, et al. Wilderness Environ Med. 2022;33(1):75-91. doi:10.1016/j.wem.2021.11.009.
6. World Allergy Organization Anaphylaxis Guidance 2020. Cardona V, Ansotegui IJ, Ebisawa M, et al. World Allergy Organ J. 2020;13(10):100472. doi:10.1016/j.waojou.2020.100472.
7. General Best Practices for Immunization. Advisory Committee on Immunization Practices (2024).
8. Contact Urticaria and Related Conditions: Clinical Review. Bizjak M, Aerts O, Pesqué D, et al. Contact Dermatitis. 2025;93(2):87-107. doi:10.1111/cod.14794.
9. Contact Dermatitis: Classifications and Management. Li Y, Li L. Clin Rev Allergy Immunol. 2021;61(3):245-281. doi:10.1007/s12016-021-08875-0.
10. Preventing and Managing Adverse Reactions. CDC. Advisory Committee on Immunization Practices (2024).
11. Adult Immunization Schedule by Age (Addendum updated July 2, 2025). Advisory Committee on Immunization Practices.
12. Aluminium Sensitization After Vaccination: Report of Three Adult Cases. de Broqueville M, Raison-Peyron N, Libon F, et al. Contact Dermatitis. 2026;95(6):603-605. doi:10.1111/cod.70242.
13. Prevention and Control of Seasonal Influenza With Vaccines: Recommendations of the ACIP - United States, 2025-26 Influenza Season. Grohskopf LA, Blanton LH, Ferdinands JM, et al. MMWR. 2025;74(32):500-507. doi:10.15585/mmwr.mm7432a2.
14. Immediate-type hypersensitivity to polyethylene glycols: a review. Wenande E, Garvey LH. Clin Exp Allergy. 2016;46(7):907-22. doi:10.1111/cea.12760.
15. Drug Allergy: A 2022 Practice Parameter Update. Khan DA, Banerji A, Blumenthal KG, et al. J Allergy Clin Immunol. 2022;150(6):1333-1393. doi:10.1016/j.jaci.2022.08.028.
16. Recommended Adult Immunization Schedule, United States, 2024. Murthy N, Wodi AP, McNally VV, et al. Ann Intern Med. 2024;177(2):221-237. doi:10.7326/M23-3269.
17. Long-term prognosis of vaccine-induced contact allergy to aluminium: Third patch-test with additional test preparations. Lidholm AG, Inerot A, Gillstedt M, Bergfors E, Trollfors B. Contact Dermatitis. 2023;89(5):359-367. doi:10.1111/cod.14386.

## How it was applied (2026-12-26)

- Asystole, electromechanical dissociation and EMD with successful resuscitation: root_only keeps
  under Cardiac arrest. UMLS 2025AB has no SNOMED fully specified name "Pulseless electrical
  activity"; electromechanical dissociation is SNOMED's concept for it.
- Ventricular fibrillation: in no list. Skeeter syndrome, itching of left and right eye: keeps
  removed. Papular urticaria is a synonym of 55608001 Prurigo simplex: taken out of "not an
  immediate allergy" (protective_exclude), so it is unrecognised.
- Chronic, physical, dermatographic, cholinergic, solar, pressure, heat, aquagenic and cold
  urticaria; physical and vibratory angioedema: allergic_exclude (unrecognised). Traumatic and
  reflex urticaria (and contact urticaria artefacta under traumatic) added 2026-12-27 on Grey's go:
  physical triggers, so the same reason applies; SNOMED does not file them under physical urticaria.
- Named-cause shock, arrest and hypotension, menopausal (also climacteric and postmenopausal)
  flushing, bradykinin angioedema, congenital laryngeal stridor: non_allergic roots. The
  non-allergic list follows every SNOMED link, so these roots also brought in 93 subtypes, all
  read, none allergic; five were not named in the ruling: postural orthostatic tachycardia
  syndrome (and its norepinephrine-transporter form), BASCULE syndrome, cardiac arrest from
  electrocution, recalcitrant erythematous desquamating disorder.
- allergic_exclude is subtracted from all three allergic groups, put-backs included. Checked after
  the build: no excluded or newly non-allergic code is in an allergic group. 22 stomach and
  vomiting codes sit in both the second-system group and non-allergic, as before this ruling; the
  verdict checks a severe allergic pattern first, so they change nothing.
- Hypotonic-hyporesponsive episode (890091002): in no group.
- protective_exclude: latex contact urticaria, protein contact dermatitis, injection-site urticaria,
  allergic inhalant and type-1 atopic dermatitis, and Micropapular wheal (a subtype of the wheal
  skin root, which was also in "not an immediate allergy") out of override, with the three
  allergic contact urticaria subtypes; injection-site urticaria, pruritus, hypersensitivity and
  eruption out of alum not counted (injection site erythema, a subtype of eruption, kept by
  `_keep`); allergic diarrhea,
  headache and migraine out of non-allergic.
- Dialysis and contrast reactions and first use syndrome: out of the put-backs; the dialysis ones
  sit under Iatrogenic non-allergic anaphylaxis and are in allergic_exclude.
- Egg dishes (not cheese pudding), argininosuccinic acid, alum combinations (SNOMED by display
  " and "; RxNorm MIN and brand names naming more than one ingredient): closure_exclude and
  single_ingredient.
- Newborn findings: SNOMED_END_EXCLUDE in build_pregnancy_rules.py.
- Not built: a verify note for anaphylaxis to a combination antacid (item 6, offered as optional),
  and an allergist-review note after a lauromacrogol match (item 7, a suggestion).

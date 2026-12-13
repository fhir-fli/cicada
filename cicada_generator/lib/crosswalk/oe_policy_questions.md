## Allergy records that name only the substance, and CDC's vaccine-component allergy conditions

CDC's immunization decision-support logic (CDSi) has patient conditions for allergy to a vaccine component. Their titles differ in severity:

- "Severe allergic reaction to" gelatin, arginine, chicken protein, gentamicin, neomycin, streptomycin, polymyxin B, protamine sulfate, diphtheria toxoid, tetanus toxoid, rice protein.
- "Allergic reaction to" egg protein, latex, polysorbate 80.
- "Hypersensitivity to" yeast, the preservative 2-phenoxyethanol, alum.
- "Known allergy to" polyethylene glycol (PEG).

CDC codes most of these with SNOMED CT disorder codes such as "allergy to neomycin" or "anaphylaxis caused by gelatin". An electronic health record (for example Epic) usually records an allergy as a FHIR AllergyIntolerance whose code is the substance itself (SNOMED CT substance, RxNorm ingredient or UNII), for example SNOMED CT 111088007 Latex or RxNorm 7299 Neomycin. The record may also carry criticality (low, high, unable-to-assess), type (allergy or intolerance), a reaction manifestation (for example anaphylaxis, hives) and a reaction severity (mild, moderate, severe).

For the purpose of the ACIP contraindications and precautions these conditions drive, answer for each group:

1. For the "Severe allergic reaction to" conditions: does an allergy record naming only the substance meet the condition by itself? If not, which of these is enough: criticality high; reaction severity severe; a manifestation of anaphylaxis; any of them? Should a record with type "intolerance" ever count?
2. For the "Allergic reaction to", "Hypersensitivity to" and "Known allergy to" conditions: does an allergy record naming only the substance meet the condition by itself, whatever its criticality and severity?
3. Egg: ACIP says people with egg allergy can receive any influenza vaccine appropriate for their age and health. Does an egg allergy record still matter for any vaccine (for example yellow fever), and should it need a severe reaction to count there?
4. Gentamicin, neomycin, streptomycin and polymyxin B are trace antibiotics in some vaccines. Does an allergy record for the antibiotic class (aminoglycosides) count for neomycin, gentamicin and streptomycin, or only the named drug?

Give the reason and a source for each answer.

## CDC's own codes for its "severe allergic reaction" conditions carry no severity

You advised that an allergy record naming only a substance should not meet CDC's "Severe allergic reaction to" conditions unless it records anaphylaxis (or an equivalent manifestation), a reaction severity of severe, or high criticality, with a delayed-type or non-allergic manifestation overriding these. You also advised that a substance-only record does meet the "Allergic reaction to", "Hypersensitivity to" and "Known allergy to" conditions, except a record typed intolerance with a clearly non-allergic manifestation.

CDC's published CDSi value sets code the severe conditions with concepts that state no severity:

- Severe allergic reaction to neomycin: SNOMED CT 294468006 Allergy to neomycin; 292927007 Neomycin adverse reaction.
- Gentamicin: 294469003 Allergy to gentamicin; 419522004 Gentamycin sensitivity; 420094007 Gentamicin adverse reaction.
- Streptomycin: 294466005 Allergy to streptomycin; 292925004 Streptomycin adverse reaction.
- Polymyxin B: 294530006 Allergy to polymyxin B; 292992006 Polymyxin B adverse reaction.
- Gelatin: 294847001 Allergy to gelatin; 293309006 Gelatin adverse reaction.
- Protamine sulfate: 294278007 Allergy to protamine; 64520006 Protamine sulfate (the substance itself).
- "Severe allergic reaction after previous dose of" a vaccine: for example 293117006 Adverse reaction to poliomyelitis vaccine, 293110008 Adverse reaction to hepatitis B vaccine, and the vaccine's CVX codes.

So under CDC's own logic, a record coded "Allergy to neomycin", or even "Neomycin adverse reaction", with no severity, already meets "Severe allergic reaction to neomycin".

1. Should a decision-support system follow CDC's value sets here, so that a substance-only record counts just as CDC's "Allergy to X" code does? Or should it apply your severity rule to every record, including records coded exactly as CDC lists them, which changes the result of CDC's own logic? If the answer differs between the component conditions and the "after previous dose of" vaccine conditions, say so.
2. If the severity rule applies: which reaction manifestations count as a severe allergic reaction? Name them as SNOMED CT clinical findings (for example anaphylaxis, anaphylactic shock, angioedema, laryngeal edema, bronchospasm, hypotension, generalized urticaria?). Should generalized urticaria or angioedema alone count?
3. Which manifestations mark a reaction as delayed-type or non-allergic, so that they override criticality high or severity severe (for example contact dermatitis)?
4. For the non-severe conditions: which manifestations are "clearly non-allergic", so that an intolerance record listing only those does not count (for example nausea, vomiting, diarrhea, headache, myalgia)? What if an intolerance record has no manifestation at all?

Give the reason and a source for each answer.

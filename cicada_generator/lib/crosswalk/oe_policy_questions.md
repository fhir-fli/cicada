## Allergy records with no type and only non-allergic reactions

Thank you for the two answers on allergy records that name only the substance. One case falls between them.

For the "Allergic reaction to", "Hypersensitivity to" and "Known allergy to" conditions (egg protein, latex, polysorbate 80, yeast, 2-phenoxyethanol, alum, polyethylene glycol), you said:

- type intolerance with only clearly non-allergic manifestations (for example diarrhea after a PEG laxative) does not count;
- type allergy with only non-allergic manifestations is "possible, verify", because the recorder asserted allergy and manifestation fields are often incomplete.

In FHIR, AllergyIntolerance.type is optional, and many records leave it empty. Take a record with no type, naming polyethylene glycol, whose only recorded manifestation is diarrhea (or nausea, headache, fever).

1. Should it be treated like type allergy ("possible, verify"), like type intolerance (does not count), or as meeting the condition on the substance alone?
2. Does the answer differ for the conditions that drive a contraindication (yeast for hepatitis B, egg for yellow fever, PEG and polysorbate 80 for COVID-19 vaccines) and those that drive a precaution (latex)?

Give the reason and a source for each answer.

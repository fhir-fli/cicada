## Diabetes edge codes, and six codes that may belong to another condition (ICD-10-CM)

CDC's immunization decision-support logic (CDSi) has patient conditions that change vaccine recommendations. A clinic system has only the ICD-10-CM code on the problem list. For each code below, does a patient carrying that code meet the named condition for the purpose of the ACIP recommendations that use it? Answer yes or no for every code, with the reason and a source.

Condition "Diabetes":
- E10.A0, E10.A1, E10.A2 Presymptomatic type 1 diabetes (autoantibodies, with or without dysglycemia). Tentative no; doubt: there is no clinical diabetes yet, but the disease process is established and progresses.
- E11.A Type 2 diabetes mellitus without complications in remission. Tentative yes; doubt: ACIP does not address remission.
- O24.410, O24.414, O24.415, O24.419, O24.420, O24.424, O24.425, O24.429, O24.430, O24.434, O24.435, O24.439 Gestational diabetes in pregnancy, childbirth or the puerperium. Tentative no; doubt: gestational diabetes is not pre-existing diabetes mellitus and ACIP does not address it. Today these codes count as diabetes, because the SNOMED CT concept for gestational diabetes sits under diabetes mellitus.

Condition "Chronic lung disease":
- E84.0 Cystic fibrosis with pulmonary manifestations; E84.9 Cystic fibrosis, unspecified. Tentative yes; reason: cystic fibrosis is a chronic lung disease, and ACIP's RSV list names it. CDSi has a separate "Cystic fibrosis" condition, but only its infant RSV logic uses it; its pneumococcal logic checks "Chronic lung disease".

Condition "Immunocompromised":
- D81.89 Other combined immunodeficiencies; D81.9 Combined immunodeficiency, unspecified. Tentative yes; reason: combined immunodeficiency is a primary immunodeficiency that contraindicates live vaccines. Today these codes reach no condition at all.

Condition "Breastfeeding":
- O92.03 Retracted nipple associated with lactation; O92.13 Cracked nipple associated with lactation. Tentative yes; reason: both codes state current lactation.

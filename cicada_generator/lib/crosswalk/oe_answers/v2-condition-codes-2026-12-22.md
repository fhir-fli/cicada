# OpenEvidence 2026-12-22: HL7 v2 condition codes -> CDSi observations (ruling)

Question: the 63 codes of CDC's five IIS value sets (PHIN VADS 2.16.840.1.114222.4.11.3288,
3289, 3293, 7245, 3290) by OBX-3 question code, rules R1-R4, and series status (59783-1).
Answer pasted by Grey 2026-12-22. "Display" below means: not an observation; shown to the
clinician beside the forecast (FHIR: the outcome parameter; v2: to be designed in PR 2).

Checked locally after the answer: CDSi 4.66 has no observation for thimerosal, Arthus,
thrombocytopenia/purpura, GBS, collapse, convulsion, fever 40.5 C, crying, rash or rabies
post-exposure (zero title/text hits over 286 observations; reviewer 2026-12-22). 101 is used only by
yellow fever; 030 only by typhoid; 080 by all 31 vaccines; 007 by HPV, influenza, MMR,
orthopoxvirus, pertussis, RSV and varicella.

## Rules
- R1 yes. Pair a date entry (30944-3, 30946-8) with its condition by OBX-4 sub-ID within the same
  order group.
- R2 changed. A combination CVX gives the "after previous dose" observation for every component
  antigen. A placeholder dose (CVX 998) still carries vaccine-independent observations (B8 -> 028),
  and anaphylaxis on it falls back to 080 + verify (as A4). Cross-vaccine rules apply: a severe
  allergic reaction after any diphtheria-toxoid vaccine is a PCV contraindication. In 4.66 that is
  observation 117 "Severe allergic reaction to diphtheria toxoid" (pneumococcal contraindication),
  so anaphylaxis after a diphtheria-containing dose also asserts 117.
- R3 changed. Start = OBX-14 observation date if present, else message date. Temporary-by-definition
  conditions (VXC23, VXC24, pregnancy) need a default expiry or a re-verify flag.
- R4 partly. 42 weeks from a report date can run ~9 months past delivery and withhold MMR and
  varicella. Treat as "pregnant, gestational age unknown" and prompt re-verification.
  OPEN CONFLICT with OpenEvidence 2026-12-19 (pregnancy ends no later than 42 weeks after its date,
  for FHIR records too): goes in the next batched question.

## A. 30945-0 contraindication/precaution
- A1 VXC17 -> 111, A2 VXC18 -> 110, A5 VXC21 -> 028, A6 VXC22 -> 079, A13 402306009 -> 112,
  A21 27624003 -> none: yes.
- A3 VXC19 thimerosal: NO. No thimerosal observation exists, so 080 as "possible, verify", displayed.
- A4 VXC20: yes, plus R2 fixes; 080 is verify, not a hard block across all antigens. LAIV (CVX 111,
  149) groups with egg-based IIV (192), not generic 085.
- A7 VXC23 -> 030: yes, with an expiry (R3). Also display ACIP's acute-illness precaution, which
  applies to every vaccine (030 is used only by typhoid).
- A8 VXC24: NO. None (at most 030 as verify); display the acute-illness precaution.
- A9 VXC25 Arthus: no observation exists -> display, with "defer until 10 years after the last
  tetanus-toxoid dose".
- A10 VXC26 -> 076 as "possible, verify".
- A11 VXC27 -> 003 only; never infer HIV- or SCID-specific observations.
- A12 VXC30 -> none: yes.
- A14 91930004 -> 101: yes; 101 must not block influenza (true in 4.66: only yellow fever uses it).
- A15-A19 gelatin, latex, neomycin, polymyxin B, streptomycin: yes with the severity rule (latex too).
- A20 77386006 -> 007: yes, subject to R4.
- A22, A23 purpura / thrombocytopenia: no observation exists -> display as an MMR precaution.

## B. 31044-1 reaction
- B1 anaphylaxis: yes, with R2 and the LAIV point.
- B2-B5 (collapse, convulsions, fever >40.5 C, crying): none, because ACIP no longer treats them
  as pertussis precautions; display without deferral is reasonable.
- B6 GBS within 6 weeks: no observation exists -> display, only when the attached dose is
  tetanus-toxoid-containing or influenza.
- B7 rash: none. B8 VXC15 -> 028, whatever the attached vaccine.
- B9 disorder of brain: yes; with no reaction date, 079 as "possible, verify".

## C. 59784-9 disease with presumed immunity
- C1 varicella -> 024; C2 -> 019: yes. C3 hep B disease -> 019 and C4 hep A disease -> 018 as
  "possible, verify". C5 measles/mumps/rubella none (lab-confirmed disease would count). C6, C7,
  C8 none: yes.

## D. 75505-8 serology: D1-D6 yes (equivocal results are not immune).
## E. 59785-6: E1 VXC7 none for forecasting, but an urgent clinician alert. E2 none.
## F. 59783-1: F1 yes (confirm against the current LL940-8).

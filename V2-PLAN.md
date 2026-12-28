# HL7 version 2 for cicada: plan (draft for Grey, 2026-12-22)

**Why.** AIRA (the American Immunization Registry Association) measures forecasters only over
HL7 version 2. Its test tool, AART, does not test FHIR (AIRA technical analyst, email 2026-12-22).
Cicada's real uses stay FHIR. Version 2 is for AIRA's test, and later perhaps a registry link
from fhirant.

**Decided by Grey 2026-12-22.**
- We build the adapter ourselves. No open tool converts FHIR to a version 2 forecast reply. The
  converters checked were CDC PRIME (github.com/CDCgov/prime-fhir-converter, ships ORU R01 only),
  Microsoft FHIR-Converter (FHIR to version 2 is a preview) and AIRA's VaccineForecastConnector
  (no FHIR connector).
- The adapter may keep each patient's doses **in memory only**, from the dose message until the
  forecast query. They are never written to disk and are gone on restart.
- **Vaccines only, inside the cicada repo, not published** (Grey 2026-12-22). Inbound is the
  dose message (VXU) and the segments it uses, generated from HL7's tables, plus the forecast
  query. Outbound is the three replies, written by hand. The generator is built so the other 12
  HL7 message maps can be added, and the code moved into the fhir_r4 family, if fhirant ever needs
  them.
- **Any code system is accepted in a condition entry (OBX-5)**, not only CDC's value sets. Of
  CDSi 4.66's 286 observations, 152 have a SNOMED code and 32 a CDCPHINVS code; 131 have
  neither (travel, occupation, exposure, immunoglobulin, several allergies). Over FHIR those are
  reached through our ConceptMap (ICD-10-CM, SNOMED subtypes, CVX, CDSi codes), and the adapter
  feeds OBX codes through the same map. A sender that keeps strictly to CDC's value sets cannot
  express those 131. AIRA's contextual-conditions work (InteropHub topic 141) is on this gap.

## Sources (read for this plan)

- CDC, *HL7 Version 2.5.1 Implementation Guide: Immunization Messaging, Release 1.5*, 2018
  update (410 pages). Ch. 5 VXU Z22, ch. 6 ACK Z23, ch. 10 RSP Z33 (no match), ch. 11 QBP Z44,
  ch. 12 RSP Z42 (Table 12-1: ORC required, one per RXA). Appendix B, "Complete Example Of
  Evaluation And Forecasting" (pp. 29-32); Appendix B says the schedule (59779-9) "is a required
  element in a message that is carrying evaluation or recommendation information". Condition
  codes in OBX-3: 30945-0 contraindication/precaution, 31044-1 reaction, 59784-9 disease with
  presumed immunity, 75505-8 serological evidence of immunity, 59785-6 indications to immunize.
  The OBX-5 value sets are SNOMED and CDCPHINVS. What counts as an exact match is local
  (footnote 9; Table 11-2 footnote 36). Z44's query (QPD, Table 11-7) has **no assessment date**.
  The patient identifier is QPD-3, which the guide maps to PID-3.
- HL7, *HL7 Version 2 to FHIR* 1.0.0 (hl7.fhir.uv.v2mappings, 2025-10-07, CC0, FHIR 4.0.1).
  263 ConceptMaps: 13 message, 75 segment, 105 datatype, 70 vocabulary. There are 13 message
  maps: ADT A01, A02, A05, A06, A09, A11, A17; MDM T02; OML O21; ORM O01; ORU R01; SIU S12;
  VXU V04. Across the package there are 4,550 target rows:
  - 3,881 have no condition.
  - 512 carry a machine condition: 43 in FHIRPath, 469 in ANTLR only. Most of the work is
    translating ANTLR.
  - 210 carry narrative text. 157 rows are narrative only, with 53 distinct texts; 53 rows have
    both kinds, with 17 more texts.
  - There is no map for table 0396 (coding-system names such as CDCPHINVS, SCT, LN, CVX). The
    CWE.3 row says "the vocabulary table will give the actual uri".
  - The VXU map sends every OBX to Observation. Its "future time TBD" note covers only OBX that
    belong on Immunization elements (funding, eligibility, education material).
- AIRA VaccineForecastConnector, `IISConnector.java`. It sends a VXU, then a QBP Z44, wrapped in
  CDC's SOAP call `submitSingleMessage` (namespace urn:cdc:iisb:2011), and reads the RSP.
  - Evaluation: 30956-7/38890-0, 59781-5, 30982-3, 30973-2.
  - Forecast: 30956-7/30979-9, 30973-2, 30981-5, 30980-7, 59778-1, 59777-3 and 59783-1. Series
    status is accepted as LA13422-3, LA13423-1, LA13421-5 or LA13424-9 (no code for Immune or
    Contraindicated). 59779-9 is marked "expected but not read".
  - Its VXU sends **no OBX** (no conditions), and when a case has no doses it adds a typhoid
    dose (CVX 91).
- `connectivityTest` in urn:cdc:iisb:2011 appears in AIRA's smm-tester connectors
  (github.com/immregistries/smm-tester). CDC's WSDL itself is still to be read in PR 4.
- CDSi 4.66 lists 32 CDCPHINVS entries, 6 distinct codes: VXC17, VXC18, VXC20, VXC21, VXC22 and
  VXC27. The ConceptMap already grades them; VXC20 is 'relatedto' on all 27 targets, so it
  asserts nothing, the same as today over FHIR.
- The engine already sends LOINC series-status codes for every status, from answer list LL940-8:
  LA27183-5 Immune and LA4216-3 Contraindicated among them.

## What gets built

**1. `cicada_v2/lib/v2/` (inside the cicada repo, not published).**
- Message text is read and written with `hl7v2_parser` (pub.dev 0.1.1, no dependencies).
- A generator reads HL7's mapping spreadsheets (the CSV files in HL7/v2-to-fhir, tag 1.0.0,
  copied verbatim into `cicada_v2/third_party/`) and writes the VXU message map and every
  segment, datatype and vocabulary map it reaches as constant Dart data; a hand-written
  interpreter applies them. Changed from the ConceptMaps on 2026-12-23: HL7's own converter
  drops the message map's Segment Map and References columns and the datatype-map column when
  it writes the ConceptMaps, so the message-to-segment links exist only in the spreadsheets.
  The published ConceptMaps are the independent check (`tool/check_against_conceptmaps.dart`).
  Adding a message type later is one more root.
- Conditions: the ANTLR cell is the one evaluated, by a parser for the loose dialect the
  spreadsheets actually use (10 named rules, each tested; 8 typo cells corrected in a listed
  errata file). Every FHIRPath cell has an ANTLR twin; the tests check each pair agrees, and the
  one that does not (ORC-33: FHIRPath tests OBR-2, ANTLR OBR-53) is recorded. The VXU chain
  holds 312 rows with a condition: 256 ANTLR, 19 FHIRPath, 76 narrative (139 distinct ANTLR
  cells). Every narrative text becomes a named option, with a default taken from its own text,
  in a review file; none is dropped or decided silently.
- Hand-written: table 0396, from version 2 coding-system names to FHIR system URLs (HL7 Table
  0396, checked against HL7 Terminology).
- Version note: the maps target FHIR 4.0.1, and our fhir_r4 is R4B (4.3.0). Any element that
  differs is listed, never guessed.
- Outbound, hand-written: ACK, and for immunizations RSP Z42 and RSP Z33. VXU outbound waits
  until a registry asks.

**2. `cicada_v2` adapter (same package, beside `cicada/bin/server.dart`).**
- SOAP endpoint: `submitSingleMessage` and `connectivityTest`, per CDC's WSDL.
- VXU Z22: translated by the generated code into Patient, Immunization and Observation. Then the
  hand-written CDC rule maps OBX 30945-0, 31044-1 and 59785-6 to Condition, and 59784-9 and
  75505-8 to Observation, for the existing ConceptMap to read (as built, 59784-9 is a Condition
  and 31044-1 under a vaccine an AllergyIntolerance; see step 3). The result is held in memory,
  keyed by the patient identifier (ID, assigning authority, type), and the adapter replies with
  ACK Z23.
- QBP Z44: look up by QPD-3. An exact match is the same identifier (our local rule).
- **Assessment date (our local rule, since Z44 carries none):** the date in the query's MSH-7.
  AART runs on the day it sends, so that is today; our own tests set MSH-7 to each case's date.
- A hit builds the same FHIR Parameters cicada takes today, runs `forecastFromParameters`, and
  writes RSP Z42. A miss writes RSP Z33.
- RSP Z42 follows Table 12-1 and Appendix B:
  - Each past dose: its ORC, RXA and RXR as the VXU carried them, then OBX 30956-7, 59779-9
    (VXC16 ACIP), 59780-7, 30973-2, 59781-5 and 30982-3 (59782-3 left out: CDSi counts boosters, the guide's count is primary doses only), one set per vaccine group (per
    antigen where a group's antigens disagree).
  - The forecast: one ORC (ORC-3 9999, IZ-45) and one RXA with CVX 998, then one OBX set per
    recommendation, grouped by OBX-4 (Appendix B, "Sending Multiple Recommendations"; changed
    2026-12-25 from one ORC/RXA per recommendation): 30956-7, 59779-9, 59780-7, 30973-2,
    30981-5, 30980-7, 59778-1, 59777-3, 59783-1 (LOINC LL940-8, all seven statuses) and
    30982-3.
- The engine is not changed.

OpenEvidence ruled on the 63 condition codes 2026-12-22: `cicada_generator/lib/crosswalk/oe_answers/v2-condition-codes-2026-12-22.md`. OpenEvidence ruled on the pregnancy-date conflict (R4), the 10 open mapping choices and the 75 HL7 narrative options 2026-12-24: `cicada_generator/lib/crosswalk/oe_answers/v2-mapping-2026-12-24.md`, with a follow-up the same day (`v2-followup-2026-12-24.md`). A second follow-up the same day ruled on dating a pregnancy for Tdap and RSV and on recalled live doses (`engine-pregnancy-dating-recall-2026-12-24.md`). The converter's part is applied (1c); the forecaster's part (undated pregnancy, recalled doses, partial-dose exceptions, same-day partial doses) is step 1d.

## How it is proved

1. **Same answers both ways.** Every CDC case is sent through version 2 (VXU then QBP, MSH-7 set
   to the case's assessment date) and through FHIR, and every forecast and evaluation must be
   identical. This goes in CI. The condition cases also carry codes the guide's value sets don't
   have: 128 CDSi observation codes, 19 ICD-10-CM, 27 allergies, 14 procedures and 4 service
   requests. Those travel in OBX as local codes (version 2 local coding systems start with
   "99", HL7 Table 0396), so all 1,425 cases are tested. The count of cases needing a local code
   is reported, because a real sender would use SNOMED or CDCPHINVS.
2. **AIRA's own reader.** AIRA's `IISConnector` is pointed at the adapter. The pass condition is
   zero parse issues, and every value it reads must equal our FHIR answer for the same history.
   Its limits stay visible: no conditions sent, the typhoid dose it adds to the 137 cases with
   no doses, and no status code for Immune or Contraindicated.
3. **HL7's tables.** Every generated translator has a test built from that map's own rows, each
   test is seen failing once, and each option is tested on and off.
4. **CDC's example.** The Appendix B message is read leniently. Its four known defects are
   recorded as findings, not patched in our parser: RXA-3 20091051132511 (day 51), OBX-14
   200900531 (9 digits), a missing OBX set ID 12, and OBX-4 sub-IDs that clash. Every other
   field must survive a round trip.
5. Then the request to AIRA (Madison Reeber) for AART set-up and sample messages.

## Order, one PR each

1a. Generator, the VXU chain's maps as data, the condition parser, table 0396, and the
   check against HL7's ConceptMaps.
1b. The interpreter: VXU text to a FHIR Bundle, with the narrative options review file.
   Built 2026-12-24 (cicada_v2/lib/src/interpreter/). Proofs: the CDC guide's Appendix B VXU
   (test/fixtures/cdc_ig_1_5) converts to 29 resources and its assertions are in
   test/interpreter_test.dart; Microsoft FHIR-Converter's four VXU samples are compared both ways
   (tool/run_msconv_comparison.sh), 401 differences, each with a class and reason in
   review/msconv_differences.tsv. HL7 map defects reported, not corrected:
   review/source_defects.tsv; corrected ones in lib/src/maps/errata.dart. Narrative options:
   review/narrative_options.tsv (76 cells, 75 options). FHIR 4.0.1 against R4B:
   review/r4b_differences.tsv (158 differences, 3 in types the chain writes, none affecting what
   is written). OpenEvidence's ruling on the open choices and all 75 narrative options:
   cicada_generator/lib/crosswalk/oe_answers/v2-mapping-2026-12-24.md.
1c. The converter's part of that ruling, built 2026-12-24: NIP001 and NIP002 PHIN VADS systems
   and the VIS bar code system; RXA-20 PA subpotent; ServiceRequest status from RXA-20 and none
   for historical doses; Provenance.recorded without seconds; a cellular phone's mobile over a
   field default; local codes scoped to the sender; a VIS bar code in its PHIN VADS system; OBX-3 LOINC inferred from the CDC list; no
   merging of doses or of clinicians without an identifier; SFT as a per-sender setting;
   Encounter only with status and class; no SSN; ORC-4 by version; PRT-2 D; UDI carriers;
   assigning authority as system or organization; zero reported; TQ.3 durations. Tests:
   test/oe_rulings_test.dart. Microsoft comparison now 410 differences.
1d. The forecaster's part (cicada engine): undated pregnancy held up to 42 weeks with a prompt,
   Tdap and maternal RSV "indicated, timing unknown", recalled doses counted only for influenza,
   COVID-19, PPSV23 and adult polio, partial doses not counted except rotavirus and LAIV, same-day partial
   doses combined only under OpenEvidence's five tests. Built 2026-12-24 (engine-oe-ruling
   branch): pregnancy to 42 weeks 6 days with end codes measured from week 0; observation 170
   dated from due dates, gestational age, Z3A and trimester codes (utils/pregnancy_dating.dart);
   recalled doses (utils/recalled_dose.dart); partial doses (utils/partial_dose.dart); clinician
   notes as outcome issues (clinical-check codes). Tests: pregnancy_dating_test,
   recalled_dose_test, partial_dose_test.
2. Outbound ACK, RSP Z42, RSP Z33. Built 2026-12-25 (cicada_v2/lib/src/outbound/): ACK Z23
   (one ERR per error; ACK^V04^ACK or ACK^Q11^ACK), RSP Z33 (no match AA/NF, query error
   AE/AE with ERR), RSP Z42 written from the forecaster's FHIR response. Clinician notes: a
   dose's notes with that dose, pregnancy-dating notes with the Tdap and RSV sets (OBX 30982-3
   ST), the rest in the one ERR as information. Tests: test/outbound_test.dart, from the
   guide's tables, conformance statements and Appendix B examples (where an example disagrees
   with a field definition, the definition). The thirteen choices the guide leaves local, or
   where its examples and tables disagree, went to OpenEvidence; its ruling of 2026-12-25 is
   `cicada_generator/lib/crosswalk/oe_answers/v2-reply-2026-12-25.md`, applied the same day
   (Grey "yes"):
   - Notes are OBX 30982-3 CE (note code, sentence, 99CIC) in the dose's or the
     recommendation's set; an allergy-to-verify note goes with each recommendation that lists
     the record and whose antigens have the note's CDSi observation as a contraindication (the
     engine now gives the issue the observation code and a FHIRPath to the record). ERR keeps only what has no set,
     and a message problem (MSH-11) takes it first.
   - A dose dated before birth: 59781-5 N with its note. Recalled-from-memory, refused and
     not-given doses: no 59781-5. A dose deleted by the VXU (RXA-21 D) is not echoed; RXA-21 is
     cleared on the others.
   - Extraneous: N, reason "Extra dose, not needed; do not repeat", no 30973-2.
   - Split groups: the number of doses is not compared; antigens in CDSi's order, each named in
     its reasons.
   - The next dose number is left out when every series answering the recommendation (its
     `series`, or the engine's series-detail extensions) is at or past its recurring dose; with
     no series named it is sent. A Z42 refuses an error-severity ERR (MSA is AA).
   - MSH-11 missing: reply P and ERR 101 (W) at MSH-11; not D, P or T: reply P and 202 (E)
     (`processingIdProblem`).
   - Tdap note: 27 weeks 0 days through 36 weeks 6 days, as early as possible; RSV note: 32
     weeks 0 days through 36 weeks 6 days, September through January.
   Not taken (Grey 2026-12-25): leaving out the group's next dose number when its antigens
   differ (CDSi's FORECASTDN-2 number is sent, the one the FHIR reply carries); leaving out the
   validity of a dose dated after the assessment date (the engine evaluates and counts it);
   trimming Not Recommended sets (0 of 48 forecasts for a 4-month-old, a 40-year-old and a
   70-year-old were Not Recommended; the engine sets it only for a closed season, a closed
   pregnancy window, the dose history or an age below the series' start). OpenEvidence's CE.2
   limit of 199 characters is not the guide's: Table 4-2 gives CE.2 1..999.

   Local coding systems (HL7 Table 0396 "99zzz"):

   | Name | Meaning | Code list |
   |---|---|---|
   | 99IMD | HL7 US ImmDS dose status reasons | http://hl7.org/fhir/us/immds/CodeSystem/StatusReason (hl7.fhir.us.immds 1.0.0) |
   | 99CIC | The forecaster's own codes | http://fhirfli.dev/fhir/ig/cicada/CodeSystem: forecast reasons, clinical-check and data-integrity notes, EvalStatus extraneous (cicada_ig) |
3. Read CDC's WSDL; SOAP, the memory store, VXU and QBP handling; proofs 1 and 4. Built
   2026-12-27 (cicada_v2/lib/src/adapter/, bin/server.dart):
   - SOAP 1.2 per CDC's WSDL (third_party/cdc-iis-2011/cdc.wsdl, copied from NIST's
     hit-iz-tool): connectivityTest echoes; submitSingleMessage hands hl7Message to the
     service. Faults carry the WSDL's elements; their Code values are AIRA's own server's
     (smm-tester FaultDetail.java), and HTTP status follows SOAP 1.2 Part 2 Table 20. More than
     one MSH in a call is MessageTooLargeFault, as AIRA's server answers. username, password
     and facilityID are read and not checked (no accounts).
   - The store is in memory only, keyed by PID-3 (ID, authority, type). A dose is found again by
     ORC-3, or without one by CVX, date, RXA-20 and amount (local rule): RXA-21 D deletes it
     (Appendix B, Deletions), A, U or empty replaces it, so a resent dose never doubles. A VXU
     listing two held identifiers merges them. OBX-11 other than F asserts nothing (IZ-22). A
     must-understand SOAP header is answered env:MustUnderstand; a message the parser chokes on
     is a fault, never a stopped server. VXU: AA, AE 101 (no PID-3), AE 207 (converter error);
     QBP Z44: Z42, Z33 NF, Z33 AE 103 (any other profile); anything else AR 200.
   - CDC's patient-level OBX become the records the forecaster reads (adapter/cdc_records.dart,
     OpenEvidence 2026-12-22 R1-R4 and tables A-F): 30945-0 and 59785-6 a Condition coded with
     the answer, dated by 30946-8, OBX-14 or MSH-7 and ended by 30944-3 in the same sub-ID;
     31044-1 under a vaccine an AllergyIntolerance to that CVX, under CVX 998 a Condition;
     59784-9 a Condition (the plan said Observation, but an Observation's code would have to be
     the disease); 75505-8 an Observation coded with the result; VXC15 a Condition under any
     RXA (B8). Local rule: under CVX 998 one
     30945-0 and one 31044-1 in the same sub-ID are one AllergyIntolerance (substance and
     reaction).
   - Proof 1 (test/cdc_cases_both_ways_test.dart): all 1,425 cases give the same forecast both
     ways, and each Z42 is the one the FHIR forecast gives for the same query (stamp and
     control id aside). 147 need a local code system (99CDSI, set per sender with
     `V2ToFhir(localCodingSystems:)`, OpenEvidence N55), 39 the local rule above, and 4 carry a
     planned splenectomy (ServiceRequest) that version 2 cannot send, so both sides are compared
     without it. The comparison found three engine defects, fixed with tests seen failing on
     main: vaccine-level contraindications read today's date instead of the assessment date
     (Table 7-6; 2016-UC-0029, 0130, 0131, 0202 differed); CDC's VXC codes under their PHIN VADS
     address (HL7 Terminology NamingSystem CDCLocal) matched nothing; Chikungunya had no
     vaccine group CVX (CDC's table: 317), so its recommendation named no vaccine and its Z42
     set had no 30956-7. Comparing the Z42 itself found a fourth: five clinician sentences named
     a dose by its record id, which in a Z42 is an id the sender never sent; they now name the
     vaccine (the id stays in the issue's expression).
   - Proof 4 (test/cdc_z42_example_test.dart, fixture cdc_ig_1_5/rsp_z42_example.hl7): every
     field survives the reader. A checker of the guide's rules (test/support/z42_checks.dart:
     IZ-20, IZ-31, IZ-45, IZ-47, RXA-9's code system, Appendix B note 2, date and code form)
     finds the four defects named above and four more kinds: codes with a space (" Z44", "CVX "
     eight times, "A ", "NA "), RXA-9's code system printed NIP0001 (three times), nine-digit
     OBX-14 under three more dates, and the forecast's ORC-3 197023 where IZ-45 requires 9999.
     25 findings in all. Our own Z42 passes the same checker for all 1,425 cases.
3b. Built 2026-12-27 (Grey "yes"): the rest of the 2026-12-22 ruling, in the forecaster, so FHIR
   callers sending CDC's codes get the same. Map rows (observation_map_policy.json): VXC15 -> 028,
   VXC23 -> 030 (met on its own date only, then "possible, verify" to re-check: R3's re-verify
   flag, since no source gives a length), 402306009 -> 112; "possible, verify" rows (ConceptMap
   equivalence 'inexact', forecast as not met, listed as record-to-verify on each recommendation
   they bear on): VXC20 and VXC19 -> 080, VXC26 -> 076, 66071002 -> 019, 40468003 -> 018, with
   their SNOMED subtypes. Reaction codes on a vaccine record (allergy_rules): VXC9-VXC15 and
   81308009 are non-allergic, exact (before, each made the vaccine an allergy to verify); VXC15 ->
   028; 81308009 after a pertussis-containing dose -> 079 verify, or met when its own date
   (reaction.onset, from the reaction OBX's OBX-14, never the message date) is within 7 days after
   a pertussis-containing dose. Only on a record naming a vaccine; a Procedure or Observation coded
   with a CVX is a dose, never a reaction. VXC23 keeps a stated end (abatement, 30944-3); with no
   onset its recorded date dates it; with no date at all it is listed to confirm, never met, and
   VXC23/VXC24 give the acute-illness note asking whether it is current; VXC7 with no date is
   alerted, saying so. R2: every diphtheria-containing CVX reaches 117 (policy cross_vaccine).
   Notes (policy record_notes): acute illness (VXC23, VXC24) on its date, for every vaccine;
   VXC25 takes the Arthus note and clock; thrombocytopenia (161461006, 302215000 and its 152 live
   SNOMED subtypes, ICD-10-CM D69.3-D69.6) as an MMR precaution while a measles series owes a
   dose; VXC7 an urgent rabies alert within its 10 days; GBS (VXC13) after a tetanus or influenza
   dose, per vaccine type. Not built: B2-B5's optional "display without deferral", ICD-10-CM
   codes for hepatitis A or B disease. Three reviews 2026-12-27 found eleven defects, all fixed before
   merge (a time-zone slip that lapsed VXC23 on its own date east of UTC among them).
4. Proof 2 with AIRA's connector, then the AIRA request. Built 2026-12-28
   (`cicada_v2/tool/run_aira_proof.sh`: AIRA's IISConnector at ff8008ba, driven by
   `tool/aira_proof/` in Java, against `bin/server.dart`; `tool/aira_compare.dart` checks each
   case against the FHIR forecast for the VXU actually sent, assessed on its QBP's MSH-7).
   The connector stamps today's date and keeps the real birth date, so each case's dates are
   moved by the days from its assessment date to today (a whole-month age changes in 154
   cases; the comparison forecasts the dates as sent, so it is unaffected). First run: every reply read as one
   segment and nothing was read, because the SOAP reply wrote each carriage return as "&#13;"
   and the reader is not an XML parser; the reply text is now a CDATA section with raw carriage
   returns, as AIRA's reference CDC server (smm-tester `cdc/Processor.java`) writes it (an XML
   parser then hands its caller line feeds). Result: 1,425 cases, 0 reader issues, 0 PROBLEM
   or NOT_READ lines other than the known limit below, one query each, every forecast and
   evaluation equal to FHIR. Known limits, listed per case in
   `review/aira_proof_differences.tsv`: 3,202 series names (59780-7) in evaluation sets the
   reader has no branch for (1,123 cases); 46 dose numbers of recurring doses the reply leaves
   out on purpose (influenza dose 2, COVID-19 2 years+ doses); 158 series statuses AIRA has no
   code for (157 Immune, 1 Not Recommended; no Contraindicated, since the connector sends no
   conditions). The connector sends no conditions (337 condition cases arrive as doses only)
   and adds a typhoid dose (CVX 91) to the 137 cases with none. The review found the Z42 left
   out every dose with no evaluation and no note (233 doses in 191 cases: those typhoid doses,
   rabies, Japanese encephalitis and others), against Table 11-3's "complete immunization
   history"; every dose is now echoed (0 missing on the rerun). The comparator also checks each
   forecast set's status code on the wire, since the reader drops codes it does not know. It
   writes the FHIR answer with the reply's own grouping rules and does not compare reasons, so
   it shows AIRA reads what the reply means; proof 1 checks the encoding line by line.

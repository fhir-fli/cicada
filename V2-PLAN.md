# HL7 version 2 for cicada: plan (draft for Grey, 2026-12-22)

**Why.** AIRA (the American Immunization Registry Association) measures forecasters only over
HL7 version 2. Its test tool, AART, does not test FHIR (AIRA technical analyst, email 2026-12-22).
Cicada's real uses stay FHIR. Version 2 is for AIRA's test, and later perhaps a registry link
from fhirant.

**Decided by Grey 2026-12-22.**
- We build the adapter ourselves. No open tool converts FHIR to a version 2 forecast reply. The
  converters checked were CDC PRIME (ships ORU R01 only), Microsoft FHIR-Converter (FHIR to
  version 2 is a preview) and AIRA's VaccineForecastConnector (no FHIR connector).
- The adapter may keep each patient's doses **in memory only**, from the dose message until the
  forecast query. They are never written to disk and are gone on restart.
- Inbound version 2 to FHIR is generated from HL7's tables for every message type they cover,
  not only immunizations. Outbound is written by hand, only for what we send.

## Sources (read for this plan)

- CDC, *HL7 Version 2.5.1 Implementation Guide: Immunization Messaging, Release 1.5*, 2018
  update (410 pages). Ch. 5 VXU Z22, ch. 6 ACK Z23, ch. 10 RSP Z33 (no match), ch. 11 QBP Z44,
  ch. 12 RSP Z42. Appendix B, "Complete Example Of Evaluation And Forecasting" (pp. 29-31).
  Condition codes in OBX-3: 30945-0 contraindication/precaution, 31044-1 reaction, 59784-9
  disease with presumed immunity, 75505-8 serological evidence of immunity, 59785-6
  indications to immunize. Ch. 2, footnote 7: what counts as an "exact" match is local.
- HL7, *HL7 Version 2 to FHIR* 1.0.0 (hl7.fhir.uv.v2mappings, 2025-10-07, CC0, FHIR 4.0.1).
  263 ConceptMaps: 13 message, 75 segment, 105 datatype, 70 vocabulary. There are 13 message
  maps: ADT A01, A02, A05, A06, A09, A11, A17; MDM T02; OML O21; ORM O01; ORU R01; SIU S12;
  VXU V04. Across the package there are 4,550 target rows. 3,881 have no condition, 459 have a
  machine-readable condition only (FHIRPath or ANTLR), 53 have both, and 157 have a
  narrative condition only. The VXU map leaves immunization OBX handling "to a future time
  TBD", so CDC's OBX codes are mapped by hand.
- AIRA VaccineForecastConnector, `IISConnector.java`. It sends a VXU, then a QBP Z44, wrapped in
  CDC's SOAP call `submitSingleMessage` (namespace urn:cdc:iisb:2011), and reads the RSP.
  Forecast OBX it reads: 30956-7/38890-0 vaccine group, 59779-9 schedule, 30973-2 dose number,
  30981-5 earliest, 30980-7 due, 59778-1 overdue, 59777-3 latest, 59783-1 series status,
  59781-5 dose validity. Series status codes it accepts include LOINC LA13422-3,
  LA13423-1, LA13421-5 and LA13424-9.
- CDSi 4.66 already lists CDCPHINVS VXC codes (32 entries) and SNOMED codes for its
  observations. A VXU OBX value therefore reaches a CDSi observation through the existing
  ConceptMap with no new crosswalk.

## What gets built

**1. `fhir_r4_v2` (new package in fhir_r4/packages; R5/R6 later the same way).**
- Message text is read and written with `hl7v2_parser` (pub.dev 0.1.1, no dependencies).
- A generator reads the 263 ConceptMaps and writes Dart translators for every message, segment,
  datatype and vocabulary map. The pattern is the one fhir_generator already uses.
- Conditions: FHIRPath ones run on our fhir_path engine; ANTLR ones that have no FHIRPath twin
  are translated by the generator. Each of the 157 narrative-only conditions becomes a named
  option with a default taken from its own text (for example, "Only if the system wants to know
  about the encounter" becomes an option that is off by default). They are listed in a review file,
  and none is decided silently.
- Version note: the maps target FHIR 4.0.1, and our fhir_r4 is R4B (4.3.0). Any element that
  differs is listed, never guessed.
- Outbound, hand-written: ACK, and for immunizations RSP Z42 and RSP Z33. VXU outbound waits
  until a registry asks.

**2. `cicada_v2` (new package in the cicada repo, beside `cicada/bin/server.dart`).**
- SOAP endpoint per CDC's WSDL (namespace urn:cdc:iisb:2011): `submitSingleMessage`, plus `connectivityTest` (both seen in AIRA's smm-tester connectors).
- VXU Z22: translated by `fhir_r4_v2` into Patient, Immunization, Condition and Observation.
  CDC's five OBX condition codes become Conditions (contraindications and indications) or
  Observations (immunity), which the existing ConceptMap reads. The result is held in memory,
  keyed by PID-3 (ID, assigning authority, type), and the adapter replies with ACK Z23.
- QBP Z44: look up by PID-3. An exact match is the same identifier (our local rule). A hit
  builds the same FHIR Parameters cicada takes today, runs `forecastFromParameters`, and writes
  RSP Z42. A miss writes RSP Z33.
- RSP Z42 follows Appendix B. Each past dose gets RXA, then OBX 30956-7, 59779-9 (VXC16 ACIP),
  30973-2, 59782-3 and 59781-5. Each forecast gets RXA with CVX 998, then OBX 30956-7, 30973-2,
  30981-5, 30980-7, 59778-1, 59777-3 and 59783-1 (LOINC LA codes).
- The engine is not changed.

## How it is proved

1. **Same answers both ways.** All 1,425 CDC cases run through version 2 (VXU then QBP) and
   through FHIR, and every forecast and evaluation must be identical. This goes in CI.
2. **AIRA's own reader.** AIRA's `IISConnector` is pointed at the adapter for the same cases,
   with zero parse issues and its values equal to CDC's expected values.
3. **HL7's tables.** Every generated translator has a test built from that map's own rows,
   each test is seen failing once, and the 157 options are each tested on and off.
4. **CDC's example.** The Appendix B message is parsed and rewritten field for field.
5. Then the request to AIRA (Madison Reeber) for AART set-up and sample messages.

## Order, one PR each

1. `fhir_r4_v2`: generator plus the VXU chain (message, its segments, datatypes, vocabulary)
   and its tests.
2. `fhir_r4_v2`: the other 12 message maps.
3. `fhir_r4_v2`: outbound ACK, RSP Z42, RSP Z33.
4. `cicada_v2`: SOAP, the memory store, VXU and QBP handling, and proofs 1 and 4.
5. Proof 2 with AIRA's connector, then the AIRA request.

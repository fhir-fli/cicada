/// HL7 table 0396 coding-system names to FHIR code system URLs.
///
/// HL7 Version 2 to FHIR leaves this step to the implementer: its
/// CWE[CodeableConcept] map says of CWE.3 "This is only an indirect mapping in
/// that the vocabulary table will give the actual uri", and HL7 Terminology's
/// table 0396 (CodeSystem v2-0396 5.0.0, in hl7.terminology 7.5.0) names the
/// systems without URLs. Each entry below is a table 0396 code (also in the
/// CDC immunization guide's selection of table 0396, release 1.5 of
/// 2014-10-01, User-defined Table 0396,
/// unless noted) and the URL HL7 Terminology 7.5.0 marks preferred in the
/// NamingSystem named beside it. A name not listed here has no known URL and
/// gets none: the coding keeps its code and the name is reported, never a
/// guessed system.
library;

import 'package:cicada_v2/src/generated/v2_table_systems.dart';

const Map<String, String> table0396 = {
  'CVX': 'http://hl7.org/fhir/sid/cvx', // NamingSystem CVX
  // NamingSystem MVX. http://terminology.hl7.org/CodeSystem/MVX is kept
  // there for backwards compatibility only.
  'MVX': 'http://hl7.org/fhir/sid/mvx',
  'LN': 'http://loinc.org', // v3-loinc
  'SCT': 'http://snomed.info/sct', // v3-snomed-CT
  // icd10: the one NamingSystem that records its table 0396 name (I10).
  'I10': 'http://hl7.org/fhir/sid/icd-10',
  // icd10CM. I10C is in table 0396 but not in the CDC guide's selection.
  'I10C': 'http://hl7.org/fhir/sid/icd-10-cm',
  'I9C': 'http://hl7.org/fhir/sid/icd-9-cm', // ICD-9CM-diagnosiscodes
  'I9CDX': 'http://hl7.org/fhir/sid/icd-9-cm', // not in the CDC selection
  'NDC': 'http://hl7.org/fhir/sid/ndc', // v3-ndc
  'C4': 'http://www.ama-assn.org/go/cpt', // CPT
  'RXNORM': 'http://www.nlm.nih.gov/research/umls/rxnorm', // v3-rxNorm
  'NCIT': 'http://ncicb.nci.nih.gov/xml/owl/EVS/Thesaurus.owl',
  'NPI': 'http://hl7.org/fhir/sid/us-npi', // npi
  'UCUM': 'http://unitsofmeasure.org', // v3-ucum; not in the CDC selection
  'CDCREC': 'urn:oid:2.16.840.1.113883.6.238', // CDCREC; not in the selection
  // NamingSystem CDCLocal, OID 2.16.840.1.114222.4.5.274, the CDC PHIN
  // local coding system the guide's VXC codes come from. Its preferred URI
  // is this PHIN VADS address; cicada's observation map writes the same
  // system as urn:oid:2.16.840.1.114222.4.5.274.
  'CDCPHINVS':
      'https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274',
};

final _hl7Table = RegExp(r'^HL7(\d{4})$');

/// The FHIR system URL for a table 0396 name, or null when none is known.
///
/// Table 0396 code HL7nnnn (HL7 Terminology 7.5.0, CodeSystem v2-0396) names
/// v2 table nnnn. Its address is the one HL7 Terminology publishes for that
/// table ([v2TableSystems]); it is not always v2-nnnn (HL70292 is CVX).
String? systemForCodingSystem(String name) {
  final t = _hl7Table.firstMatch(name);
  if (t != null) return v2TableSystems[t[1]];
  return table0396[name];
}

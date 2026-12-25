/// Corrections applied when reading HL7 Version 2 to FHIR 1.0.0's mapping
/// files.
///
/// HL7's files are copied unedited into `third_party/hl7-v2-to-fhir/`. Each
/// entry here names the file and cell it corrects and why, so the source stays
/// verbatim and every departure from it is visible in one place.
library;

/// Computable ANTLR cells that no reading of the grammar or of
/// `dialectRules` accepts. Key: the cell as HL7 wrote it; value: the cell we
/// read instead. Each is a typing slip whose meaning its neighbours fix.
/// The [conditionErrata] keys that parse as written and are corrected for
/// their meaning, not their syntax (each entry's comment gives the reason).
const Set<String> conditionErrataOfMeaning = {
  'IF OBX-5 LST.count LESS THAN OR EQUALS 1 AND OBX-2 IS "NA"',
};

const Map<String, String> conditionErrata = {
  // OBX[Observation] and OBX[Observation-Component], OBX-5: the parenthesis
  // opened before OBX-2 is never closed.
  'IF (OBX-2 EQUALS "SN"  AND OBX-5.1  EQUALS "<>"':
      'IF (OBX-2 EQUALS "SN"  AND OBX-5.1  EQUALS "<>")',
  // PID[Patient], PID-12 to address[2].district: "IS VALUED NOT EQUAL" joins
  // two tests with no AND. The row beside it maps PID-12 to address[1] when
  // PID-11.9 IS NOT VALUED, so this one is the county differing from PID-12.
  'IF PID-11 LST.COUNT EQUALS 1 AND PID-11.9 IS VALUED NOT EQUAL PID-12':
      'IF PID-11 LST.COUNT EQUALS 1 AND PID-11.9 VALUED '
      'AND PID-11.9 NOT EQUALS PID-12',
  // PL[Location], a PL.10 row (file line 45): VALUE for VALUED.
  'IF PL.1 VALUE AND PL.2 NOT VALUED AND PL.3 NOT VALUED':
      'IF PL.1 VALUED AND PL.2 NOT VALUED AND PL.3 NOT VALUED',
  // PL[Location], two PL.10 rows (file lines 46 and 52): "PL3.NOT" for
  // "PL.3 NOT", as every sibling row writes it.
  'IF PL.11 VALUED AND IF PL.8 VALUED AND PL.1 NOT VALUED AND PL.2 NOT VALUED '
          'AND PL3.NOT VALUED':
      'IF PL.11 VALUED AND IF PL.8 VALUED AND PL.1 NOT VALUED AND PL.2 NOT '
      'VALUED AND PL.3 NOT VALUED',
  'IF PL.8 VALUED AND PL.1 NOT VALUED AND PL.2 NOT VALUED AND PL3.NOT VALUED':
      'IF PL.8 VALUED AND PL.1 NOT VALUED AND PL.2 NOT VALUED AND PL.3 NOT '
      'VALUED',
  // PRT maps, PRT-2: the last list value lacks its opening quote. X is a
  // code of table 0206 Segment Action Code (A, D, S, U, X; HL7 Terminology
  // 7.5.0, CodeSystem v2-0206 3.0.0).
  'IF PRT-2 IS IN ("A", "S", "U", X")': 'IF PRT-2 IS IN ("A", "S", "U", "X")',
  // VXU_V04 message map, PV1 to Coverage[1]: VALUE for VALUED.
  'IF PV1-20 VALUE': 'IF PV1-20 VALUED',
  // VXU_V04 message map, ORDER.OBSERVATION.OBX to OBX[Observation]: AND for
  // OR. As written, an OBX with one value of any type but NA maps to
  // nothing (the other row needs more than one value). The
  // PERSON_OBSERVATION row of the same map writes OR, as do all 14 other
  // single-value OBX rows across HL7's message maps (counted 2026-12-24 over
  // mappings/messages; this is the only AND). Unchanged on HL7's master
  // branch (read 2026-12-24).
  'IF OBX-5 LST.count LESS THAN OR EQUALS 1 AND OBX-2 IS "NA"':
      'IF OBX-5 LST.count LESS THAN OR EQUALS 1 OR OBX-2 IS "NA"',
  // XCN[PractitionerRole], XCN.17: the AND is missing. XCN[Practitioner],
  // XCN[Patient] and XCN[Annotation-Author] write the same row as
  // "IF XCN.19 DOES NOT EXIST AND IF XCN.20 DOES NOT EXIST".
  'IF XCN.19 NOT VALUED XCN.20 NOT VALUED':
      'IF XCN.19 NOT VALUED AND XCN.20 NOT VALUED',
};

/// Computable FHIRPath cells that disagree with the Computable ANTLR cell on
/// the same row. The ANTLR cell is the one evaluated (every FHIRPath cell in
/// the maps has an ANTLR twin); these are recorded, not used.
const Map<String, String> fhirPathDisagreements = {
  // ORC[ServiceRequest], ORC-33 (three rows): ANTLR "IF OBR-53 NOT VALUED"
  // (OBR-53 Alternate Placer Order Number, the field ORC-33 duplicates);
  // FHIRPath tests OBR-2, copied from the ORC-2 rows above it.
  'OBR.element("2").empty()': 'IF OBR-53 NOT VALUED',
};

/// Vocabulary maps whose FHIR display sits one column left of the Display
/// column, and the 0-based column it is read from. PatientClass[EncounterClass]
/// (HL7 master 2026-12-24 too) puts all 16 displays ("pre-admission",
/// "inpatient encounter") in the unnamed column after the FHIR Code and
/// leaves Display empty in every row; the other vocabulary maps with that
/// column use it for nothing, for notes, or (DiagnosisType) for displays that
/// repeat the Display column. The generator stops if Display
/// holds anything in such a file.
const Map<String, int> vocabDisplayColumnErrata = {
  'PatientClass[EncounterClass]': 7,
};

/// A cell of a mapping file read differently from how HL7 wrote it.
class CellErratum {
  const CellErratum(
    this.file,
    this.from,
    this.to, {
    this.row,
    this.rowHas,
    this.column,
  });

  /// The map's name, as in the file name ("PV2[Encounter]").
  final String file;

  /// The row's identifier (second column), when the same text is right on
  /// another row of the map.
  final String? row;

  /// Another cell the row must hold, when [row] alone names several rows.
  final String? rowHas;

  /// The cell's column (0-based), when [from] is text other cells of the
  /// row hold too (an empty condition).
  final int? column;

  /// The whole cell as HL7 wrote it (after CSV unquoting).
  final String from;

  /// The cell we read instead.
  final String to;
}

/// Typing slips in data cells. The generator replaces every cell of [file]
/// (on row [CellErratum.row] when given) equal to [CellErratum.from] and
/// stops if an entry matches no cell.
const List<CellErratum> cellErrata = [
  // ORC[ServiceRequest], ORC-4 as EIP: the three rows writing the filler
  // group number (identifier[3], type FGN) name the whole of ORC-4, so the
  // placer's identifier (EIP.1, the first leaf) is written as the filler's.
  // Their condition, "IF ORC-4.2 VALUED", names the component they mean:
  // EIP.2, Filler Assigned Identifier. Still "ORC-4" on HL7 master
  // 2026-12-24.
  CellErratum(
    'ORC[ServiceRequest]',
    'ORC-4',
    'ORC-4.2',
    rowHas: 'identifier[3].value',
    column: 1,
  ),
  CellErratum(
    'ORC[ServiceRequest]',
    'ORC-4',
    'ORC-4.2',
    rowHas: 'identifier[3].type.coding.code',
    column: 1,
  ),
  CellErratum(
    'ORC[ServiceRequest]',
    'ORC-4',
    'ORC-4.2',
    rowHas: 'identifier[3].type.coding.system',
    column: 1,
  ),
  // TQ[ServiceRequest], TQ.3: three rows write "occurenceTiming", one r
  // short of ServiceRequest.occurrenceTiming, which TQ.2, TQ.4, TQ.5 and
  // TQ.12 in the same file spell right. Still misspelt on HL7 master
  // 2026-12-24.
  CellErratum(
    'TQ[ServiceRequest]',
    'occurenceTiming.repeat.boundsDuration.value',
    'occurrenceTiming.repeat.boundsDuration.value',
  ),
  CellErratum(
    'TQ[ServiceRequest]',
    'occurenceTiming.repeat.boundsDuration.unit',
    'occurrenceTiming.repeat.boundsDuration.unit',
  ),
  CellErratum(
    'TQ[ServiceRequest]',
    'occurenceTiming.repeat.boundsDuration.system',
    'occurrenceTiming.repeat.boundsDuration.system',
  ),
  // PV1[Encounter], PV1-42 Pending Location: the assignment "reserved" sits
  // on the location row and the status row has none in its assignment
  // column (only "reserved" in its Comments column), so the status row
  // writes the PL itself into Encounter.location.status. PV1-3, PV1-6 and
  // PV1-11 put their status assignment on the status row. Moved there; still
  // as HL7 wrote it on master 2026-12-24.
  // PV1[Encounter], PV1-11 Temporary Location: the classification coding's
  // system is `" http://hl7.org/fhir/ValueSet/subject-location"`, with a
  // leading space (R4 uri allows no whitespace, StructureDefinition-uri.json
  // 4.0.1) and a ValueSet address. The extension it codes,
  // subject-locationClassification, binds the value set
  // http://hl7.org/fhir/ValueSet/subject-locationClassification, whose code
  // system http://hl7.org/fhir/subject-locationClassification holds
  // "temporary" (read 2026-12-24 from hl7.fhir.uv.extensions.r4 5.4.1).
  // Still on HL7 master 2026-12-24.
  CellErratum(
    'PV1[Encounter]',
    '" http://hl7.org/fhir/ValueSet/subject-location"',
    '"http://hl7.org/fhir/subject-locationClassification"',
  ),
  // The same cell twice in PV1[Basic-EncounterHistory] (PV1-11, PV1-43).
  CellErratum(
    'PV1[Basic-EncounterHistory]',
    '" http://hl7.org/fhir/ValueSet/subject-location"',
    '"http://hl7.org/fhir/subject-locationClassification"',
  ),
  CellErratum(
    'PV1[Encounter]',
    '"reserved"',
    '',
    row: 'PV1-42',
    rowHas: 'location[4].location(Location)',
    column: 16,
  ),
  CellErratum(
    'PV1[Encounter]',
    '',
    '"reserved"',
    row: 'PV1-42',
    rowHas: 'location[4].status',
    column: 16,
  ),
  // OBX[Observation-Component], OBX-23 and OBX-24: the rows writing the
  // performing organization straight to performer[2] have no condition, so
  // with OBX-25 valued they build a second Organization beside the one the
  // "IF OBX-25 VALUED" rows hang on the PractitionerRole. OBX[Observation]
  // has "IF OBX-25 NOT VALUED" on the same rows. Still empty on HL7 master
  // 2026-12-24.
  CellErratum(
    'OBX[Observation-Component]',
    '',
    'IF OBX-25 NOT VALUED',
    row: 'OBX-23',
    rowHas: 'performer[2](Organization)',
    column: 6,
  ),
  CellErratum(
    'OBX[Observation-Component]',
    '',
    'IF OBX-25 NOT VALUED',
    row: 'OBX-24',
    rowHas: 'performer[2](Organization.address)',
    column: 6,
  ),
  // OBX[Observation-Component], OBX-25: Coding has no `value`; the code
  // "MDIR" goes to `code`, as OBX[Observation] writes it. Still `value` on
  // HL7 master 2026-12-24.
  CellErratum(
    'OBX[Observation-Component]',
    'performer[2](PractitionerRole.code.coding.value)',
    'performer[2](PractitionerRole.code.coding.code)',
  ),
  // PV1[Encounter], PV1-8: the row that builds the referring doctor's
  // Practitioner carries, as its assignment, the system URI that belongs to
  // the type.coding.system row below it, so the Practitioner is never built.
  // PV1-7, PV1-9 and PV1-17 have no assignment on that row. Still there on
  // HL7 master 2026-12-24.
  CellErratum(
    'PV1[Encounter]',
    '"http://terminology.hl7.org/CodeSystem/v3-ParticipationType"',
    '',
    row: 'PV1-8',
    rowHas: 'participant[2].individual(Practitioner)',
  ),
  // PV2[Encounter], PV2-9 assignment. The R5 cross-version extension is
  // http://hl7.org/fhir/5.0/StructureDefinition/extension-Encounter.plannedEndDate
  // (its url in hl7.fhir.uv.xver-r5.r4#0.1.0, read 2026-12-23); the cell
  // carries a stray "v\". HL7's own converter dropped only the backslash.
  CellErratum(
    'PV2[Encounter]',
    r'"http://hl7.org/fhir/v\5.0/StructureDefinition/extension-Encounter.plannedEndDate"',
    '"http://hl7.org/fhir/5.0/StructureDefinition/extension-Encounter.plannedEndDate"',
  ),
  // FN[HumanName], FN.5: the partner's surname is written to
  // family.extension[3], the instance FN.4's partner prefix already uses, so
  // one would overwrite the other in the same extension. Two extensions
  // (humanname-partner-prefix, humanname-partner-name) need two instances;
  // the number only names the instance. Still [3] on HL7 master 2026-12-24.
  CellErratum(
    'FN[HumanName]',
    'family.extension[3].url',
    'family.extension[4].url',
    row: 'FN.5',
  ),
  CellErratum(
    'FN[HumanName]',
    'family.extension[3].valueString',
    'family.extension[4].valueString',
    row: 'FN.5',
  ),
  // PL[Location], PL.7 Building: `[5].partOf.reference(Location[5])` makes
  // the building's Location part of itself, which has no meaning. The
  // map's own comment row gives the next level: "From most granular to
  // least, the default sequence would be Bed to Room to Floor to Point of
  // Core [sic] to Building to Facility", and the facility is Location[6]
  // (PL.4). Still on HL7 master 2026-12-24. Point of care's own row,
  // `[4].partOf.reference(Location[6])`, skips the building; it is a
  // coherent row and stays as written (review/source_defects.tsv).
  CellErratum(
    'PL[Location]',
    '[5].partOf.reference(Location[5])',
    '[5].partOf.reference(Location[6])',
  ),
  // Extension and Coding have no `uri` element; each of these rows assigns
  // a URL (an extension's canonical, or http://snomed.info/sct for a
  // coding), which is what `url` and `system` hold. XAD[Address] XAD.7
  // `extension[2].uri` assigns nothing and is not corrected: no url is
  // given for it to hold. Still `uri` on HL7 master 2026-12-24.
  CellErratum('OBX[Observation]', 'extension[1].uri', 'extension[1].url'),
  CellErratum('OBX[Observation]', 'extension[2].uri', 'extension[2].url'),
  CellErratum(
    'OBX[Observation-Component]',
    'extension[1].uri',
    'extension[1].url',
  ),
  CellErratum(
    'OBX[Observation-Component]',
    'extension[2].uri',
    'extension[2].url',
  ),
  CellErratum(
    'PR1[Procedure]',
    'performer[1].function.coding.uri',
    'performer[1].function.coding.system',
  ),
  CellErratum(
    'PR1[Procedure]',
    'performer[2].function.coding.uri',
    'performer[2].function.coding.system',
  ),
  CellErratum(
    'PV1[Basic-EncounterHistory]',
    'extension[2].uri',
    'extension[2].url',
  ),
  // ORC[ServiceRequest], ORC-9: the choice element is valueDateTime (JSON
  // names are case sensitive). Still `valuedateTime` on HL7 master
  // 2026-12-24.
  CellErratum(
    'ORC[ServiceRequest]',
    'extension[2].extension[1].valuedateTime',
    'extension[2].extension[1].valueDateTime',
  ),
  // ORC[ServiceRequest] and ORC[MedicationAdministration], ORC-1: a Coding's
  // system is a code system, and this cell gives the ValueSet address of
  // table 0119. HL7 Terminology 7.5.0 publishes CodeSystem v2-0119 at
  // http://terminology.hl7.org/CodeSystem/v2-0119 (CodeSystem-v2-0119.json,
  // read 2026-12-24). Still the ValueSet address on HL7 master 2026-12-24.
  CellErratum(
    'ORC[ServiceRequest]',
    '"http://terminology.hl7.org/ValueSet/v2-0119"',
    '"http://terminology.hl7.org/CodeSystem/v2-0119"',
  ),
  CellErratum(
    'ORC[MedicationAdministration]',
    '"http://terminology.hl7.org/ValueSet/v2-0119"',
    '"http://terminology.hl7.org/CodeSystem/v2-0119"',
  ),
  // DLN[Identifier], DLN.1 attribute: Identifier.type.coding has `system`.
  CellErratum('DLN[Identifier]', 'type.coding.sytem', 'type.coding.system'),
  // RepeatPattern (table 0335): two codes are wrapped in literal quotes in
  // both code columns. The CodeSystem v2-0335 codes have none (HL7's
  // ConceptMap table-hl70335-to-v2-0335 writes them bare).
  CellErratum('RepeatPattern', '"U <spec>"', 'U <spec>'),
  CellErratum(
    'RepeatPattern',
    '"Meal Related Timings"',
    'Meal Related Timings',
  ),
  // OBX[Observation] and OBX[Observation-Component], OBX-33: the first
  // reference target's parenthesis is never closed. The row below it in
  // both maps writes the same path for identifier[2] with both closed.
  CellErratum(
    'OBX[Observation]',
    'extension[1].valueReference(Group.member.entity(Specimen.identifier[1])',
    'extension[1].valueReference(Group.member.entity(Specimen.identifier[1]))',
  ),
  CellErratum(
    'OBX[Observation-Component]',
    'extension[1].valueReference(Group.member.entity(Specimen.identifier[1])',
    'extension[1].valueReference(Group.member.entity(Specimen.identifier[1]))',
  ),
  // CNE[CodeableConcept], CNE.13: the index is never closed. CWE.13 in
  // CWE[CodeableConcept] is coding[3].version.
  CellErratum('CNE[CodeableConcept]', 'coding[3.version', 'coding[3].version'),
  // XCN[PractitionerRole], XCN.9: "Practioner" for Practitioner, the type
  // every other row of the map writes.
  CellErratum(
    'XCN[PractitionerRole]',
    'practitioner(Practioner.identifier[1].assigner(Organization))',
    'practitioner(Practitioner.identifier[1].assigner(Organization))',
  ),
  CellErratum(
    'XCN[PractitionerRole]',
    'practitioner(Practioner.identifier[1].system)',
    'practitioner(Practitioner.identifier[1].system)',
  ),
  // VXU_V04 message map, ORDER.PRT: a stray apostrophe after the code. The
  // codes are OP and AP of table 0443 (CodeSystem v2-0443 in
  // hl7.terminology#7.5.0), as the condition on the same rows tests.
  CellErratum(
    'VXU_V04',
    'Immunization[1].performer.function.coding.code="OP\'"',
    'Immunization[1].performer.function.coding.code="OP"',
  ),
  CellErratum(
    'VXU_V04',
    'Immunization[1].performer.function.coding.code="AP\'"',
    'Immunization[1].performer.function.coding.code="AP"',
  ),
  // VXU_V04 message map, ORDER.ORC References: "Immunzation", and no
  // instance on the resource the row creates (Immunization[1]).
  CellErratum(
    'VXU_V04',
    'Immunzation.patient.reference=Patient[1].id',
    'Immunization[1].patient.reference=Patient[1].id',
  ),
  // VXU_V04 message map, NK1 and PV1 References: "Patient[PID]". The guide
  // defines no such instance name; the only Patient is the one PID creates,
  // Patient[1], which every other References cell of the map names.
  CellErratum(
    'VXU_V04',
    'RelatedPerson.patient.reference=Patient[PID].id',
    'RelatedPerson.patient.reference=Patient[1].id',
  ),
  CellErratum(
    'VXU_V04',
    'Encounter.subject.reference=Patient[PID].id',
    'Encounter.subject.reference=Patient[1].id',
  ),
  // VXU_V04 message map, ORDER.OBSERVATION.PRT: the cells were copied from
  // PERSON_OBSERVATION.PRT. In the ORDER group the observation is
  // Observation[2] (the OBX rows above create it) and the rows create
  // Device[2] and PractitionerRole[4] (their Primary Target column).
  CellErratum(
    'VXU_V04',
    'Observation[1].device.reference=Device.id',
    'Observation[2].device.reference=Device[2].id',
    row: 'VXU_V04.ORDER.OBSERVATION.PRT',
  ),
  CellErratum(
    'VXU_V04',
    'Observation[2].performer.reference=PractitionerRole[1].id',
    'Observation[2].performer.reference=PractitionerRole[4].id',
  ),
  // PID[Patient], PID-19 identifier[4].system: a trailing full stop. The
  // US social security number system is http://hl7.org/fhir/sid/us-ssn
  // (FHIR R4 identifier registry, identifier-registry.html).
  CellErratum(
    'PID[Patient]',
    '"http://hl7.org/fhir/sid/us-ssn."',
    '"http://hl7.org/fhir/sid/us-ssn"',
  ),
  // Extension and code system addresses written as web page links. Each
  // replacement is the canonical url of the published resource:
  // StructureDefinition data-absent-reason and humanname-assembly-order in
  // hl7.fhir.r4.core#4.0.1, extension-Device.version.installDate in
  // hl7.fhir.uv.xver-r5.r4#0.1.0, CodeSystem v3-RoleCode in
  // hl7.terminology#7.5.0 (all read 2026-12-24).
  CellErratum(
    'XCN[Practitioner]',
    '"http://hl7.org/fhir/R4/extension-humanname-assembly-order.html"',
    '"http://hl7.org/fhir/StructureDefinition/humanname-assembly-order"',
  ),
  CellErratum(
    'XCN[PractitionerRole]',
    '"http://hl7.org/fhir/R4/extension-humanname-assembly-order.html"',
    '"http://hl7.org/fhir/StructureDefinition/humanname-assembly-order"',
  ),
  CellErratum(
    'MSH[MessageHeader]',
    '"http://hl7.org/fhir/R4/extension-data-absent-reason.html"',
    '"http://hl7.org/fhir/StructureDefinition/data-absent-reason"',
  ),
  CellErratum(
    'HD[MessageHeader.source-endpoint]',
    '"http://hl7.org/fhir/R4/extension-data-absent-reason.html"',
    '"http://hl7.org/fhir/StructureDefinition/data-absent-reason"',
  ),
  CellErratum(
    'SFT[Device]',
    '"https://hl7.org/fhir/5.0/StructureDefinition/extension-Device.version.installDate"',
    '"http://hl7.org/fhir/5.0/StructureDefinition/extension-Device.version.installDate"',
  ),
  CellErratum(
    'CX[RelatedPerson-Mother]',
    '"https://hl7.org/fhir/R4/v3/RoleCode/cs.html#v3-RoleCode-_PersonalRelationshipRoleType"',
    '"http://terminology.hl7.org/CodeSystem/v3-RoleCode"',
  ),
];

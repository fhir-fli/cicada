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

/// A cell of a mapping file read differently from how HL7 wrote it.
class CellErratum {
  const CellErratum(this.file, this.from, this.to);

  /// The map's name, as in the file name ("PV2[Encounter]").
  final String file;

  /// The whole cell as HL7 wrote it (after CSV unquoting).
  final String from;

  /// The cell we read instead.
  final String to;
}

/// Typing slips in data cells. The generator replaces every cell of [file]
/// equal to [CellErratum.from] and stops if an entry matches no cell.
const List<CellErratum> cellErrata = [
  // PV2[Encounter], PV2-9 assignment. The R5 cross-version extension is
  // http://hl7.org/fhir/5.0/StructureDefinition/extension-Encounter.plannedEndDate
  // (its url in hl7.fhir.uv.xver-r5.r4#0.1.0, read 2026-12-23); the cell
  // carries a stray "v\". HL7's own converter dropped only the backslash.
  CellErratum(
    'PV2[Encounter]',
    r'"http://hl7.org/fhir/v\5.0/StructureDefinition/extension-Encounter.plannedEndDate"',
    '"http://hl7.org/fhir/5.0/StructureDefinition/extension-Encounter.plannedEndDate"',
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
];

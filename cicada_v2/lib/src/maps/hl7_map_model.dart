/// The rows of HL7 Version 2 to FHIR 1.0.0 mapping spreadsheets, held verbatim.
///
/// Column meanings are the guide's (Mapping Guidelines page, "Message
/// Spreadsheet", "Segment Spreadsheet", "Data Type Spreadsheet" and "Code
/// System Spreadsheet"). Every value is the cell text with surrounding white
/// space removed; an empty cell is `null`. Nothing is interpreted here:
/// conditions, assignments and paths are read by the translator.
library;

/// The three condition columns every map kind carries ("Condition (IF True)").
class MapCondition {
  const MapCondition({this.antlr, this.fhirPath, this.narrative});

  /// Computable ANTLR column.
  final String? antlr;

  /// Computable FHIRPath column.
  final String? fhirPath;

  /// Narrative column.
  final String? narrative;

  bool get isEmpty => antlr == null && fhirPath == null && narrative == null;
}

/// One row of a message map (`HL7 Message - FHIR R4: <structure>`).
class MessageMapRow {
  const MessageMapRow({
    required this.sortOrder,
    required this.identifier,
    this.syntax,
    this.name,
    this.min,
    this.max,
    this.condition = const MapCondition(),
    this.primaryTarget,
    this.segmentMap,
    this.references,
    this.comments,
  });

  final String? sortOrder;

  /// `[MessageStructure].[Group…].[Segment]`; a leading `/` closes a group.
  final String identifier;

  /// The message structure table's first column, with `[ ] { }` brackets.
  final String? syntax;
  final String? name;
  final String? min;
  final String? max;
  final MapCondition condition;
  final String? primaryTarget;

  /// The segment map to use, for example `PID[Patient]`.
  final String? segmentMap;
  final String? references;
  final String? comments;
}

/// One row of a segment or data type map.
class FieldMapRow {
  const FieldMapRow({
    required this.sortOrder,
    this.identifier,
    this.name,
    this.v2Type,
    this.v2Min,
    this.v2Max,
    this.condition = const MapCondition(),
    this.attribute,
    this.proposedExtension,
    this.fhirType,
    this.fhirMin,
    this.fhirMax,
    this.dataTypeMap,
    this.vocabularyMap,
    this.assignment,
    this.comments,
  });

  final String? sortOrder;

  /// `PID-3`, `CX.1`, or on a sort order 0 row the segment name or nothing.
  final String? identifier;
  final String? name;
  final String? v2Type;
  final String? v2Min;
  final String? v2Max;
  final MapCondition condition;

  /// FHIR Attribute, relative to the map's target.
  final String? attribute;

  /// The guide's second attribute column, a proposed extension.
  final String? proposedExtension;
  final String? fhirType;
  final String? fhirMin;
  final String? fhirMax;

  /// Data Type Mapping, for example `CX[Identifier]`.
  final String? dataTypeMap;

  /// Vocabulary Mapping, for example `AdministrativeSex`.
  final String? vocabularyMap;

  /// Assignment: `"string"`, a v2 or FHIR element, or `/instructions/`.
  final String? assignment;
  final String? comments;
}

/// One row of a code system (vocabulary) map.
class VocabMapRow {
  const VocabMapRow({
    this.v2Code,
    this.v2Text,
    this.v2System,
    this.condition = const MapCondition(),
    this.fhirCode,
    this.fhirDisplay,
    this.fhirSystem,
    this.comments,
  });

  final String? v2Code;
  final String? v2Text;
  final String? v2System;
  final MapCondition condition;
  final String? fhirCode;
  final String? fhirDisplay;
  final String? fhirSystem;
  final String? comments;
}

class MessageMap {
  const MessageMap({
    required this.name,
    required this.sourceFile,
    required this.rows,
  });

  /// Message structure, for example `VXU_V04`.
  final String name;
  final String sourceFile;
  final List<MessageMapRow> rows;
}

class FieldMap {
  const FieldMap({
    required this.name,
    required this.sourceFile,
    required this.rows,
  });

  /// For example `PID[Patient]` or `CX[Identifier]`.
  final String name;
  final String sourceFile;
  final List<FieldMapRow> rows;
}

class VocabMap {
  const VocabMap({
    required this.name,
    required this.sourceFile,
    required this.rows,
  });

  /// For example `AdministrativeSex`.
  final String name;
  final String sourceFile;
  final List<VocabMapRow> rows;
}

/// The narrative conditions of HL7 Version 2 to FHIR 1.0.0's VXU chain, each
/// a named option with the choice cicada makes.
///
/// The guide's condition columns hold a computable condition, a narrative
/// one, or both; a narrative condition "must be considered" and is not
/// computable (Mapping Guidelines, read 2026-12-24 from mapping_guidelines.md
/// at commit 873b331b). None is dropped or decided silently: every one is
/// listed here with its rule and the reason, and review/narrative_options.tsv
/// (tool/list_narrative_options.dart) shows them for review. A row carrying
/// both a computable and a narrative condition applies only when both hold.
// The narrative text is HL7's, kept verbatim on one line so it matches the
// map cell exactly.
// ignore_for_file: lines_longer_than_80_chars, avoid_escaping_inner_quotes, use_raw_strings
library;

/// How a narrative condition is decided.
enum NarrativeRule {
  /// Holds.
  always,

  /// Does not hold.
  never,

  /// MSH-4 Sending Facility is valued.
  msh4Valued,

  /// OBX-2 is SN and no structured numeric row of the map applied.
  snFallback,

  /// ORC-4 is the EI data type: no component carries subcomponents.
  orc4IsEi,

  /// ORC-4 is the EIP data type: a component carries subcomponents.
  orc4IsEip,

  /// The value being mapped is a number above zero.
  positive,

  /// The value being mapped is a number below zero.
  negative,

  /// The FHIR element the data type is written to repeats.
  attributeRepeats,

  /// The row names no FHIR element; it holds and writes nothing.
  noAction,

  /// Holds, and the US Core race extension is written (a local rule).
  usCoreRace,

  /// Holds, and the US Core ethnicity extension is written (a local rule).
  usCoreEthnicity,

  /// The converter reads SFT as the original source system
  /// (V2ToFhir.sftIsOriginalSource, the default).
  sftIsSource,

  /// The converter reads SFT as software passing the record on.
  sftIsNotSource,

  /// The ORDER's RXA records a dose the sender gave: RXA-9 is not one of
  /// NIP001's historical codes 01 to 08.
  newlyAdministered,

  /// PRT-10 starts with "(01)" (GS1 human readable form) or "+" (HIBCC).
  udiCarrier,

  /// PRT-10 is valued and is not [udiCarrier].
  notUdiCarrier,

  /// The assigning authority (HD) names an identifier system: a typed
  /// universal ID, or a name the configuration or table 0396 maps to a URI.
  authorityIsSystem,

  /// The assigning authority is valued and is not [authorityIsSystem].
  authorityIsOrganization,

  /// TQ.3 is S, M, H, D, W or L followed by a whole number.
  tq3Duration,

  /// TQ.3 is valued and is not [tq3Duration].
  tq3NotDuration,
}

/// One narrative condition and how it is decided.
class NarrativeOption {
  const NarrativeOption(
    this.kind,
    this.map,
    this.identifier,
    this.target,
    this.text,
    this.rule,
    this.reason,
  );

  /// message, segment or datatype.
  final String kind;
  final String map;

  /// The row's v2 identifier.
  final String identifier;

  /// The row's FHIR attribute or primary target; empty when it has none.
  final String target;

  /// The narrative, as HL7 wrote it.
  final String text;
  final NarrativeRule rule;
  final String reason;
}

/// Every narrative condition in the chain: 76 cells on 2026-12-24, 75 options
/// (the two VXU OBX rows carry the same text).
const List<NarrativeOption> narrativeOptions = [
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.MSH',
    'Provenance[1]',
    'If there is a source in MSH-4, or known based on the configuration.',
    NarrativeRule.msh4Valued,
    'MSH-4 is the sending facility; the configuration knows no other source.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.SFT',
    'Provenance[1].entity.what(Device)',
    'If the software does represent not the original source system',
    NarrativeRule.sftIsNotSource,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N2: a per-sender setting; holds when the converter is told SFT is software passing the record on, and the entity role is then derivation.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.SFT',
    'Provenance[1].entity.what(Device)',
    'If the software represents the original source system',
    NarrativeRule.sftIsSource,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N3: the default, as a per-sender setting; a registry or interface engine may send its own software here.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.PID',
    'Provenance[4]',
    'One  may drop PID-33 from the condition if PID-34 Last Update Facility is still sufficient without a date.',
    NarrativeRule.always,
    'The computable condition is kept as written; nothing is dropped.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.PATIENT_VISIT.PV1',
    'Encounter[1]',
    'Only if the system wants to know about the encounter related to the immunization event',
    NarrativeRule.always,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N5: yes, when the Encounter\'s required status and class can be filled; an Encounter lacking either is not written.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.ORDER.ORC',
    'ServiceRequest[1]',
    'Only if the system wants to know about the order that lead to the immunization event',
    NarrativeRule.newlyAdministered,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N6: yes for a dose the sender gave; no for a historical one (RXA-9 01 to 08), where a ServiceRequest would invent an order.',
  ),
  NarrativeOption(
    'message',
    'VXU_V04',
    'VXU_V04.ORDER.OBSERVATION.OBX',
    'Observation[2]',
    'Some observations about the immunization may map to elements within the Immuniation resource rather than an independent Observation resource. For example, funding source, patient eligibility and educational material are often sent as OBX segments but map to Immunization elements.  Specific guidance on how to map, e.g., the US CDC implementation guide on immunizations, will be provided separately at a future time TBD.',
    NarrativeRule.always,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N7: keep each OBX as an Observation; which ones the forecaster trusts is decided where the forecast is requested.',
  ),
  NarrativeOption(
    'segment',
    'MSH[Provenance-Source]',
    'MSH',
    'entity[1].what(DocumentReference.content.attachment.url)',
    'when you hold on to/persist the v2 message in a data store',
    NarrativeRule.never,
    'cicada stores no message.',
  ),
  NarrativeOption(
    'segment',
    'MSH[Provenance-Source]',
    'MSH',
    'entity[1].what(DocumentReference.content.attachment.data)',
    'when you do not hold on to/persist the v2 message in a data store',
    NarrativeRule.always,
    'cicada stores no message.',
  ),
  NarrativeOption(
    'segment',
    'MSH[Provenance-Source]',
    'MSH',
    'entity[1].what(DocumentReference.status)',
    'when you do not hold on to/persist the v2 message in a data store',
    NarrativeRule.always,
    'cicada stores no message.',
  ),
  NarrativeOption(
    'segment',
    'MSH[Provenance-Transformation]',
    'MSH',
    'entity[1].what(DocumentReference.content.attachment.url)',
    'when you hold on to/persist the v2 message in a data store',
    NarrativeRule.never,
    'cicada stores no message.',
  ),
  NarrativeOption(
    'segment',
    'MSH[Provenance-Transformation]',
    'MSH',
    'entity[1].what(DocumentReference.content.attachment.data)',
    'when you do not hold on to/persist the v2 message in a data store',
    NarrativeRule.always,
    'cicada stores no message.',
  ),
  NarrativeOption(
    'segment',
    'NK1[Patient]',
    'NK1-35',
    '',
    'Use your local extension, e.g., US = US Core Race Extension, AUS = indiginous extension.',
    NarrativeRule.noAction,
    'The contact\'s race: US Core 8.0.0 allows its race extension on '
        'Patient, RelatedPerson, Person, Practitioner and '
        'FamilyMemberHistory, not on Patient.contact. NK1[RelatedPerson] '
        'carries it.',
  ),
  NarrativeOption(
    'segment',
    'NK1[RelatedPerson]',
    'NK1-35',
    '',
    'Use your local extension, e.g., US = US Core Race Extension, AUS = indiginous extension.',
    NarrativeRule.usCoreRace,
    'United States: the US Core race extension, the one the text names.',
  ),
  NarrativeOption(
    'segment',
    'NK1[RelatedPerson]',
    'NK1-37',
    'identifier[3].type.coding.code',
    'If in the US and various other jurisdictions',
    NarrativeRule.never,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N15, N39: the Social Security number may be left out; a forecaster needs no SSN, so NK1-37 is not converted at all.',
  ),
  NarrativeOption(
    'segment',
    'NK1[RelatedPerson]',
    'NK1-37',
    'identifier[3].type.coding.code',
    'If outside the US for certain jurisdictions',
    NarrativeRule.never,
    'cicada forecasts the United States schedule.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-4',
    '\$this',
    'Map to Observation.partOf or Observation.hasMember or Observation.DerivedFrom according to the implementation guidance for the v2 message at hand, otherwise map to the extension-sub-id to enable the final destination to determine how to structure the observations.',
    NarrativeRule.always,
    'No implementation guidance says otherwise, so the text\'s own default: the sub-ID extension.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].valueString',
    'Any markup in ST, FT or TX data may not present properly given that valueString is a string data type',
    NarrativeRule.always,
    'Advice only.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].valueString',
    'If line 19 through 23 all fail while OBX-2 = SN',
    NarrativeRule.snFallback,
    'OBX-2 is SN and none of the structured numeric rows applied.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].extension[1].url',
    'If none of the other observations in OBX-5 are not derived from the documentation included',
    NarrativeRule.always,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].extension[1].valueAttachment',
    'If none of the other observations in OBX-5 are not derived from the documentation included',
    NarrativeRule.always,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'derivedFrom(DocumentReference)',
    'And if other observation in OBX-5 are derived from the documentation included',
    NarrativeRule.never,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].extension[1].url',
    'If none of the other observations in OBX-5 are not derived from the documentation referenced',
    NarrativeRule.always,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'component[each].extension[1].valueAttachment',
    'If none of the other observations in OBX-5 are not derived from the documentation referenced',
    NarrativeRule.always,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation-Component]',
    'OBX-5',
    'derivedFrom(DocumentReference)',
    'And if other observation in OBX-5 are derived from the documentation being referenced',
    NarrativeRule.never,
    'One OBX-5 cannot say whether other values derive from it; the per-value extension is used.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation]',
    'OBX-4',
    '\$this',
    'Map to Observation.partOf or Observation.hasMember or Observation.DerivedFrom according to the implementation guidance for the v2 message at hand, otherwise map to the extension-sub-id to enable the final destination to determine how to structure the observations.',
    NarrativeRule.always,
    'No implementation guidance says otherwise, so the text\'s own default: the sub-ID extension.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation]',
    'OBX-5',
    'valueString',
    'Any markup in ST, FT or TX data may not present properly given that valueString is a string data type',
    NarrativeRule.always,
    'Advice only.',
  ),
  NarrativeOption(
    'segment',
    'OBX[Observation]',
    'OBX-5',
    'valueString',
    'If line 19 through 23 all fail while OBX-2 = SN',
    NarrativeRule.snFallback,
    'OBX-2 is SN and none of the structured numeric rows applied.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[1].value',
    'If ORC-4 data type "EI" is used',
    NarrativeRule.orc4IsEi,
    'ORC-4 is EI when no component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[1].type.coding.code',
    'If ORC-4 data type "EI" is used',
    NarrativeRule.orc4IsEi,
    'ORC-4 is EI when no component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[1].type.coding.system',
    'If ORC-4 data type "EI" is used',
    NarrativeRule.orc4IsEi,
    'ORC-4 is EI when no component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[2].value',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[2].type.coding.code',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4',
    'requisition[2].type.coding.system',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4.2',
    'identifier[3].value',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4.2',
    'identifier[3].type.coding.code',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'ORC[ServiceRequest]',
    'ORC-4.2',
    'identifier[3].type.coding.system',
    'If ORC-4 data type "EIP" is used',
    NarrativeRule.orc4IsEip,
    'ORC-4 is EIP when a component carries subcomponents; EIP\'s components are EIs.',
  ),
  NarrativeOption(
    'segment',
    'PID[Patient]',
    'PID-10',
    '',
    'PID-10 is may map different based on local requirements and should use the local extension, e.g., US = US Core Race Extension, AUS = indiginous extension.',
    NarrativeRule.usCoreRace,
    'United States: the US Core race extension, the one the text names.',
  ),
  NarrativeOption(
    'segment',
    'PID[Patient]',
    'PID-19',
    'identifier[4].type.coding.code',
    'If in the US and various other jurisdictions',
    NarrativeRule.never,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N15: the Social Security number may be left out; a forecaster needs no SSN, so PID-19 is not converted at all.',
  ),
  NarrativeOption(
    'segment',
    'PID[Patient]',
    'PID-19',
    'identifier[4].type.coding.code',
    'If outside the US for certain jurisdictions',
    NarrativeRule.never,
    'cicada forecasts the United States schedule.',
  ),
  NarrativeOption(
    'segment',
    'PID[Patient]',
    'PID-22',
    '',
    'If PID-22 is for administrative purposes use, then use your local extension, e.g., for US = US Core Ethnicity.',
    NarrativeRule.usCoreEthnicity,
    'United States: the US Core ethnicity extension, the one the text names.',
  ),
  NarrativeOption(
    'segment',
    'PRT[Device]',
    'PRT-2',
    '',
    'inactivate the relationship between the mapped resource that the PRT segment is asociated with in the message with the Device resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PRT[Device]',
    'PRT-2',
    '',
    'activate the relationship between the mapped resource that the PRT segment is asociated with in the message with the Device resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PRT[Device]',
    'PRT-10',
    'udiCarrier[1]',
    'If it represents a HRF or AIDC',
    NarrativeRule.udiCarrier,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N44: a UDI carrier when the text starts with "(01)" or "+".',
  ),
  NarrativeOption(
    'segment',
    'PRT[Device]',
    'PRT-10',
    'identifier',
    'If not an HRF or AIDC',
    NarrativeRule.notUdiCarrier,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N44: any other PRT-10 text is a device identifier.',
  ),
  NarrativeOption(
    'segment',
    'PRT[Observation-Location]',
    'PRT-2',
    '',
    'inactivate the relationship between the mapped resource that the PRT segment is asociated with in the message with the location on the Observation resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PRT[Observation-Location]',
    'PRT-2',
    '',
    'activate the relationship between the mapped resource that the PRT segment is asociated with in the message with the location on the Observation resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PRT[PractitionerRole]',
    'PRT-2',
    '',
    'inactivate the relationship between the mapped resource that the PRT segment is asociated with in the message with the PractitionerRole resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PRT[PractitionerRole]',
    'PRT-2',
    '',
    'activate the relationship between the mapped resource that the PRT segment is asociated with in the message with the PractitionerRole resource.',
    NarrativeRule.noAction,
    'The row names no FHIR element; nothing is written.',
  ),
  NarrativeOption(
    'segment',
    'PV1[Patient]',
    'PV1-16',
    'extension[1].url',
    'If person level VIP',
    NarrativeRule.never,
    'PV1-16 is a visit field; nothing says the indicator belongs to the person.',
  ),
  NarrativeOption(
    'segment',
    'PV1[Patient]',
    'PV1-16',
    'extension[1].valueCodeableConcept',
    'If person level VIP',
    NarrativeRule.never,
    'PV1-16 is a visit field; nothing says the indicator belongs to the person.',
  ),
  NarrativeOption(
    'datatype',
    'CE[CodeableConcept]',
    'CE.1',
    'coding[1].code',
    'If mapped to FHIR, use Code System and Display',
    NarrativeRule.always,
    'This is the vocabulary translation itself (Translator Logic).',
  ),
  NarrativeOption(
    'datatype',
    'CF[CodeableConcept]',
    'CWE.1',
    'coding[1].code',
    'If mapped to FHIR, use Code System and Display',
    NarrativeRule.always,
    'This is the vocabulary translation itself (Translator Logic).',
  ),
  NarrativeOption(
    'datatype',
    'CWE[CodeableConcept]',
    'CWE.1',
    'coding[1].code',
    'If mapped to FHIR, use Code System and Display',
    NarrativeRule.always,
    'This is the vocabulary translation itself (Translator Logic).',
  ),
  NarrativeOption(
    'datatype',
    'CX[Identifier]',
    'CX.4',
    'assigner(Organization)',
    'If not in http://hl7.org/implement/standards/fhir/identifier-registry.html then determine whether organization or system',
    NarrativeRule.authorityIsOrganization,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N55, N56: a name alone is an organization; a typed universal ID or a configured name is the system (the next row).',
  ),
  NarrativeOption(
    'datatype',
    'CX[RelatedPerson-Mother]',
    'CX.4',
    'identifier.assigner(Organization)',
    'If not in http://hl7.org/implement/standards/fhir/identifier-registry.html then determine whether organization or system',
    NarrativeRule.authorityIsOrganization,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N55, N56: a name alone is an organization; a typed universal ID or a configured name is the system.',
  ),
  NarrativeOption(
    'datatype',
    'NM[Quantity-LengthOfStay]',
    'NM.1',
    'value',
    'If positive',
    NarrativeRule.positive,
    'The number is greater than zero.',
  ),
  NarrativeOption(
    'datatype',
    'NM[Quantity-LengthOfStay]',
    'NM.1',
    'unit',
    'If positive',
    NarrativeRule.positive,
    'The number is greater than zero.',
  ),
  NarrativeOption(
    'datatype',
    'NM[Quantity-LengthOfStay]',
    'NM.1',
    'system',
    'If positive',
    NarrativeRule.positive,
    'The number is greater than zero.',
  ),
  NarrativeOption(
    'datatype',
    'NM[Quantity-LengthOfStay]',
    'NM.1',
    'code',
    'If positive',
    NarrativeRule.positive,
    'The number is greater than zero.',
  ),
  NarrativeOption(
    'datatype',
    'NM[Quantity-LengthOfStay]',
    'NM.1',
    '',
    'If negative raise an error',
    NarrativeRule.negative,
    'The number is below zero; the row names no element, so the conversion records an error.',
  ),
  NarrativeOption(
    'datatype',
    'NM[positiveInt]',
    'NM.1',
    '\$value',
    'If positive',
    NarrativeRule.positive,
    'The number is greater than zero.',
  ),
  NarrativeOption(
    'datatype',
    'NM[positiveInt]',
    'NM.1',
    '',
    'If negative raise an error',
    NarrativeRule.negative,
    'The number is below zero; the row names no element, so the conversion records an error.',
  ),
  NarrativeOption(
    'datatype',
    'TQ[ServiceRequest]',
    'TQ.3',
    'occurrenceTiming.repeat.boundsDuration.value',
    'If the value and unit in TQ.3 can be unambiguously parsed where the unit is translatable into UCUM and the field contains nothing else.',
    NarrativeRule.tq3Duration,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N64-N66: parse S, M, H, D, W or L followed by a count (HL7 v2.5.1 2.A.1.76.3).',
  ),
  NarrativeOption(
    'datatype',
    'TQ[ServiceRequest]',
    'TQ.3',
    'occurrenceTiming.repeat.boundsDuration.unit',
    'If the value and unit in TQ.3 can be unambiguously parsed where the unit is translatable into UCUM and the field contains nothing else.',
    NarrativeRule.tq3Duration,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N64-N66: the unit as UCUM s, min, h, d, wk or mo.',
  ),
  NarrativeOption(
    'datatype',
    'TQ[ServiceRequest]',
    'TQ.3',
    'occurrenceTiming.repeat.boundsDuration.system',
    'If the value and unit in TQ.3 can be unambiguously parsed where the unit is translatable into UCUM and the field contains nothing else.',
    NarrativeRule.tq3Duration,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N64-N66: UCUM.',
  ),
  NarrativeOption(
    'datatype',
    'TQ[ServiceRequest]',
    'TQ.3',
    '',
    'If TQ.3 cannot be parsed/translated into the duration datatype',
    NarrativeRule.tq3NotDuration,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N67: keep the text when TQ.3 is not a duration. The row\'s target cell is a broken path (source_defects.tsv), so nothing is written and a note says so.',
  ),
  NarrativeOption(
    'datatype',
    'XCN[PractitionerRole]',
    'XCN.9',
    'practitioner(Practitioner.identifier[1].assigner(Organization))',
    'If organization',
    NarrativeRule.authorityIsOrganization,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a name alone is an organization.',
  ),
  NarrativeOption(
    'datatype',
    'XCN[PractitionerRole]',
    'XCN.9',
    'practitioner(Practitioner.identifier[1].system)',
    'If system',
    NarrativeRule.authorityIsSystem,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a typed universal ID (ISO, UUID, URI) or a name the configuration maps to a known system, such as NPI or SSN.',
  ),
  NarrativeOption(
    'datatype',
    'XCN[Practitioner]',
    'XCN.9',
    'identifier[1].assigner(Organization)',
    'If organization',
    NarrativeRule.authorityIsOrganization,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a name alone is an organization.',
  ),
  NarrativeOption(
    'datatype',
    'XCN[Practitioner]',
    'XCN.9',
    'identifier[1].system',
    'If system',
    NarrativeRule.authorityIsSystem,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a typed universal ID (ISO, UUID, URI) or a name the configuration maps to a known system, such as NPI or SSN.',
  ),
  NarrativeOption(
    'datatype',
    'XON[Organization]',
    'XON.6',
    'identifier[1].assigner(Organization)',
    'If organization',
    NarrativeRule.authorityIsOrganization,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a name alone is an organization.',
  ),
  NarrativeOption(
    'datatype',
    'XON[Organization]',
    'XON.6',
    'identifier[1].system',
    'If system',
    NarrativeRule.authorityIsSystem,
    'OpenEvidence 2026-12-24 (oe_answers/v2-mapping-2026-12-24.md), N68-N73: a typed universal ID (ISO, UUID, URI) or a name the configuration maps to a known system.',
  ),
  NarrativeOption(
    'datatype',
    'XPN[HumanName]',
    'XPN.15',
    '[2].given',
    'if the resource attribute using the HumanName datatype allows for multiple names',
    NarrativeRule.attributeRepeats,
    'Read from the FHIR element the name is written to.',
  ),
  NarrativeOption(
    'datatype',
    'XPN[HumanName]',
    'XPN.15',
    '[2].use',
    'if the resource attribute using the HumanName datatype allows for multiple names',
    NarrativeRule.attributeRepeats,
    'Read from the FHIR element the name is written to.',
  ),
];

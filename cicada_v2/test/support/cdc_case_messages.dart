/// CDC's FHIR test cases written as version 2 messages: one VXU with the
/// patient, doses and conditions, and one QBP Z44 dated the case's assessment
/// date (V2-PLAN.md, "How it is proved", 1).
///
/// The doses travel as CDC's guide sends them (ORC, RXA with CVX and MVX).
/// The patient's other records go in OBX under a placeholder RXA (CVX 998 "No
/// vaccine administered"), the way the guide carries observations with no
/// dose:
/// - Condition: 30945-0 contraindication/precaution, the condition's codings
///   as the answer (CE allows one alternate triplet), its onset as OBX-14.
/// - AllergyIntolerance: 30945-0 with the allergy's code and, in the same
///   OBX-4 sub-ID, 31044-1 with its reaction's manifestation.
/// - Procedure: 30945-0 with the procedure's code (a completed transplant or
///   splenectomy is a condition of the patient from then on). CDC's guide has
///   no question for a procedure; these cases are counted as needing a local
///   rule.
/// - ServiceRequest: not sent. An order for a procedure not yet done has no
///   place in CDC's VXU (its OBX questions are about the patient, its RXA
///   about doses), and sent as a condition the planned splenectomy counted as
///   done. The case is compared without it ([CaseMessages.dropped]).
/// - Observation: its own code as OBX-3 and its coded value as OBX-5. A CDSi
///   observation code with no value is answered Y (HL7 table 0136).
/// Codes in a system with no table 0396 name travel under the local name
/// 99CDSI (Table 0396: local systems start with 99), which the test's
/// converter is configured to read as the CDSi observation code system.
library;

// A segment's text is split across lines.
// ignore_for_file: no_adjacent_strings_in_list

/// The local coding-system name for CDSi observation codes.
const String cdsiLocalName = '99CDSI';

/// The CDSi observation code system, as the forecaster reads it.
const String cdsiSystem =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

const Map<String, String> _systemNames = {
  'http://snomed.info/sct': 'SCT',
  'http://hl7.org/fhir/sid/icd-10-cm': 'I10C',
  'http://hl7.org/fhir/sid/cvx': 'CVX',
  'http://loinc.org': 'LN',
  'http://www.ama-assn.org/go/cpt': 'C4',
  cdsiSystem: cdsiLocalName,
};

/// The VXU and QBP for one case, and what it needed.
class CaseMessages {
  const new({
    required this.vxu,
    required this.qbp,
    required this.usesLocalCode,
    required this.usesLocalRule,
    required this.dropped,
  });

  final String vxu;
  final String qbp;

  /// Some code went as 99CDSI.
  final bool usesLocalCode;

  /// Some record has no CDC question of its own (Procedure, ServiceRequest),
  /// or an allergy's reaction was paired with it by sub-ID.
  final bool usesLocalRule;

  /// The ids of the case's records the messages cannot carry.
  final Set<String> dropped;
}

/// Escapes the HL7 delimiters in a text value (HL7 v2.5.1 section 2.7).
String _esc(String? s) => (s ?? '')
    .replaceAll(r'\', r'\E\')
    .replaceAll('|', r'\F\')
    .replaceAll('^', r'\S\')
    .replaceAll('&', r'\T\')
    .replaceAll('~', r'\R\')
    // A line break inside a value would end the segment: HL7's hexadecimal
    // escape carries it (v2.5.1 section 2.7.4, \Xdddd...\).
    .replaceAll('\r', r'\X0D\')
    .replaceAll('\n', r'\X0A\');

String _dt(String fhirDate) => fhirDate.replaceAll('-', '').substring(0, 8);

/// Writes [parameters] (a CDC test case, FHIR R4 JSON) as messages.
CaseMessages caseMessages(Map<String, Object?> parameters) {
  final params = [
    for (final p in parameters['parameter']! as List)
      (p as Map).cast<String, Object?>(),
  ];
  final assessment =
      params.firstWhere((p) => p['name'] == 'assessmentDate')['valueDate']!
          as String;
  Map<String, Object?> res(Map<String, Object?> p) =>
      (p['resource']! as Map).cast<String, Object?>();
  final patient = res(params.firstWhere((p) => p['name'] == 'patient'));
  final id = patient['id']! as String;
  var localCode = false;
  var localRule = false;
  final dropped = <String>{};

  String ce(Map<String, Object?>? concept) {
    final codings = [
      for (final c in (concept?['coding'] as List?) ?? const [])
        (c as Map).cast<String, Object?>(),
    ];
    final parts = <String>[];
    for (final c in codings.take(2)) {
      final name = _systemNames[c['system']];
      if (name == null) {
        throw ArgumentError('no coding-system name for ${c['system']}');
      }
      if (name == cdsiLocalName) localCode = true;
      parts.addAll([
        _esc(c['code'] as String?),
        _esc(c['display'] as String?),
        name,
      ]);
    }
    return parts.join('^');
  }

  final gender = switch (patient['gender']) {
    'male' => 'M',
    'female' => 'F',
    'other' => 'O',
    _ => 'U',
  };
  final segments = [
    'MSH|^~\\&|CDCTEST|CDCTEST|CICADA|CICADA|${_dt(assessment)}||'
        'VXU^V04^VXU_V04|v-$id|P|2.5.1|||ER|AL|||||Z22^CDCPHINVS',
    'PID|1||${_esc(id)}^^^CDCTEST^MR||Case^Test||'
        '${_dt(patient['birthDate']! as String)}|$gender',
  ];
  final obx = <String>[];
  var setId = 0;
  var subId = 0;
  void add(String type, String question, String value, String? date) {
    obx.add(
      'OBX|${++setId}|$type|$question|$subId|$value||||||F|||'
      '${date == null ? '' : _dt(date)}',
    );
  }

  const contraindication = '30945-0^Vaccination contraindication^LN';
  for (final p in params) {
    final name = p['name'];
    if (p['resource'] == null) continue;
    final r = res(p);
    switch (name) {
      case 'immunization':
        final date = _dt(r['occurrenceDateTime']! as String);
        final mvx = (r['manufacturer'] as Map?)?['identifier'] as Map?;
        final status = r['status'] == 'completed' ? 'CP' : 'NA';
        segments
          ..add('ORC|RE||${_esc(r['id'] as String?)}^CDCTEST')
          ..add(
            'RXA|0|1|$date|$date|${ce((r['vaccineCode']! as Map).cast())}|999'
            // RXA-9 information source, RXA-17 manufacturer, RXA-20
            // completion status, RXA-21 action code.
            '|||01^Historical^NIP001||||||||'
            '${mvx == null ? '' : '${_esc(mvx['value'] as String?)}^^MVX'}'
            '|||$status|A',
          );
      case 'condition':
        subId++;
        add(
          'CE',
          contraindication,
          ce((r['code']! as Map).cast()),
          r['onsetDateTime'] as String?,
        );
      case 'allergyIntolerance':
        subId++;
        add('CE', contraindication, ce((r['code']! as Map).cast()), null);
        for (final reaction in (r['reaction'] as List?) ?? const []) {
          for (final m
              in ((reaction as Map)['manifestation'] as List?) ?? const []) {
            localRule = true;
            add('CE', '31044-1^Reaction^LN', ce((m as Map).cast()), null);
          }
        }
      case 'serviceRequest':
        dropped.add(r['id']! as String);
      case 'procedure':
        subId++;
        localRule = true;
        add('CE', contraindication, ce((r['code']! as Map).cast()), null);
      case 'observation':
        subId++;
        final value = r['valueCodeableConcept'] as Map?;
        add(
          'CE',
          ce((r['code']! as Map).cast()),
          value == null ? 'Y^Yes^HL70136' : ce(value.cast()),
          r['effectiveDateTime'] as String?,
        );
    }
  }
  if (obx.isNotEmpty) {
    segments
      ..add('ORC|RE||9999^CDCTEST')
      ..add(
        'RXA|0|1|${_dt(assessment)}|${_dt(assessment)}|'
        '998^No vaccine administered^CVX|999||||||||||||||NA',
      )
      ..addAll(obx);
  }
  final qbp = [
    'MSH|^~\\&|CDCTEST|CDCTEST|CICADA|CICADA|${_dt(assessment)}||'
        'QBP^Q11^QBP_Q11|q-$id|P|2.5.1|||ER|AL|||||Z44^CDCPHINVS',
    'QPD|Z44^Request Evaluated History and Forecast^CDCPHINVS|t-$id|'
        '${_esc(id)}^^^CDCTEST^MR|Case^Test||'
        '${_dt(patient['birthDate']! as String)}|$gender',
    'RCP|I|1^RD&records&HL70126',
  ];
  return CaseMessages(
    vxu: segments.join('\r'),
    qbp: qbp.join('\r'),
    usesLocalCode: localCode,
    usesLocalRule: localRule,
    dropped: dropped,
  );
}

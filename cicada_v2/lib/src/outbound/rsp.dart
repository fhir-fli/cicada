import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/outbound/ack.dart';
import 'package:cicada_v2/src/outbound/v2_text.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// QAK-2, User-defined Table 0208 (Appendix A).
enum QueryStatus {
  /// "Data found, no errors (this is the default)".
  ok('OK'),

  /// "No data found, no errors".
  nf('NF'),

  /// "Application error": "Query had an error in content of format."
  ae('AE'),

  /// "Application reject".
  ar('AR');

  const QueryStatus(this.code);
  final String code;
}

/// QAK and the echoed QPD.
///
/// QAK-1 "contains the value sent in QPD-2 (query tag)"; QAK-3 "shall mirror
/// the QPD-1 (Message Query Name) found in the query message" (chapter 12, QAK
/// field definitions). QPD "Matches the information in the requesting QBP
/// message" (Table 12-1, footnote 39), so it is copied as received.
List<String> _qakQpd(V2Inbound query, QueryStatus status) => [
  v2Segment('QAK', [
    query.field('QPD', 2),
    status.code,
    query.field('QPD', 1),
  ]),
  query.segment('QPD') ?? 'QPD',
];

/// RSP^K11^RSP_K11, Profile Z33 (chapter 10): no person records.
///
/// Sent when "No high confidence matches are found" (MSA AA, QAK NF, as the
/// Appendix B example "Acknowledging Query That Returns No Clients/Patients"
/// does) or when "An error has occurred when processing the query" (MSA AE,
/// QAK AE, with the error in ERR; "The message can be parsed but has errors,
/// such as missing data elements", Table 10-3). Too many matches (QAK TM)
/// cannot arise: a match here is the same identifier, and one identifier is
/// one record. ERR is [0..1] (Table 10-1).
String buildRspZ33(
  V2Inbound query, {
  V2Error? error,
  required ReplySender sender,
  required DateTime now,
  required String controlId,
}) {
  final failed = error != null && error.severity == ErrSeverity.error;
  return [
    replyMsh(
      query,
      sender: sender,
      now: now,
      controlId: controlId,
      messageType: 'RSP^K11^RSP_K11',
      profile: 'Z33^CDCPHINVS',
    ),
    v2Segment('MSA', [
      if (failed) AckCode.ae.code else AckCode.aa.code,
      query.controlId,
    ]),
    if (error != null) error.toSegment(),
    ..._qakQpd(query, failed ? QueryStatus.ae : QueryStatus.nf),
  ].join('\r');
}

/// One administered dose as the VXU carried it, for the evaluated history.
///
/// [immunizationId] is the id the converter gave the dose's Immunization; the
/// forecaster's evaluations point at it (`Immunization/<id>`).
class HistoryDose {
  const HistoryDose({
    required this.immunizationId,
    required this.orc,
    required this.rxa,
    this.rxr,
  });

  final String immunizationId;
  final String orc;
  final String rxa;
  final String? rxr;
}

/// The coding system names CDC's guide uses (HL7 Table 0396), and for codes
/// with no name there, local names: "99zzz" is the form Table 0396 reserves
/// for local coding systems.
const _cvx = 'CVX';
const _loinc = 'LN';
const _localImmds = '99IMMDS';
const _localCicada = '99CICADA';

/// RSP^K11^RSP_K11, Profile Z42 (chapter 12): the evaluated history and
/// forecast, written from the forecaster's FHIR response.
///
/// Order (Table 12-1): MSH, MSA, [ERR], QAK, QPD, PID, then for each history
/// dose ORC, RXA, [RXR] and its OBX, then the forecast. Appendix B
/// ("Complete Example Of Evaluation And Forecasting", pages 29 to 32) gives
/// the observations:
/// - every group: 30956-7 vaccine type (the vaccine group's CVX) and 59779-9
///   schedule (VXC16 ACIP), which "is a required element in a message that is
///   carrying evaluation or recommendation information";
/// - evaluation: 59780-7 series, 30973-2 dose number ("empty for ... doses
///   which are not valid"), 59781-5 validity (Y, N), 30982-3 reason
///   (59782-3 is left out; see _writeEvaluation);
/// - forecast: 30981-5 earliest, 30980-7 recommended, 59778-1 overdue,
///   59777-3 latest, 59783-1 series status, 30982-3 reason, and the next
///   dose number (see _writeRecommendation).
/// "When sending multiple recommendations ... the recommendations are sent
/// using a single ORC/RXA pair followed by multiple sets of related OBX
/// segments (grouped via the Sub-ID in OBX-4)" (Appendix B, "Sending Multiple
/// Recommendations"). The forecast RXA is CVX 998 with RXA-6 999 (IZ-49) and
/// RXA-20 NA, so ORC-3.1 is 9999 (IZ-45).
/// OBX-1 counts up through the message (IZ-20); OBX-4 restarts in each order
/// group ("Sub-IDs may be re-used between order groups"); OBX-11 is F (IZ-22);
/// OBX-14 is the assessment date, as the examples date their observations.
String buildRspZ42(
  V2Inbound query, {
  required String pid,
  required List<HistoryDose> history,
  required Parameters response,
  required DateTime assessmentDate,
  required ReplySender sender,
  required DateTime now,
  required String controlId,
}) {
  final assessed = v2Date(assessmentDate.toIso8601String());
  final evaluations = <ImmunizationEvaluation>[];
  final recommendations = <ImmunizationRecommendationRecommendation>[];
  final issues = <OperationOutcomeIssue>[];
  for (final p in response.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is ImmunizationEvaluation) evaluations.add(r);
    if (r is ImmunizationRecommendation) {
      recommendations.addAll(r.recommendation);
    }
    if (r is OperationOutcome) issues.addAll(r.issue);
  }

  final out = _ObxWriter(assessed);
  final body = <String>[];
  final usedIssues = <OperationOutcomeIssue>{};

  // The evaluated history.
  for (final dose in history) {
    final ref = 'Immunization/${dose.immunizationId}';
    final evals =
        evaluations
            .where((e) => e.immunizationEvent.reference?.valueString == ref)
            .toList();
    final notes = issues.where((i) => _expressions(i).contains(ref)).toList();
    usedIssues.addAll(notes);
    if (evals.isEmpty && notes.isEmpty) continue;
    body
      ..add(dose.orc)
      ..add(dose.rxa);
    if (dose.rxr != null) body.add(dose.rxr!);
    out.startOrder();
    final sets = _evaluationSets(evals);
    for (final set in sets) {
      out.nextSubId();
      _writeEvaluation(out, set);
    }
    if (notes.isNotEmpty) {
      if (sets.isEmpty) {
        // No evaluation: the set still names the vaccine group and the
        // schedule ("Schedule is a required element in a message that is
        // carrying evaluation or recommendation information", Appendix B).
        // The group comes from the dose's own CVX (RXA-5.1) through CDSi's
        // CVX-to-antigen map; the first group when it covers several.
        out.nextSubId();
        _writeGroupAndSchedule(out, _groupOfCvx(_rxaCvx(dose.rxa)));
      }
      for (final n in notes) {
        out.st('30982-3', 'Reason applied by forecast logic', _issueText(n));
      }
    }
    body.addAll(out.take());
  }

  // The forecast: one ORC/RXA, one OBX set per recommendation.
  if (recommendations.isNotEmpty) {
    body
      ..add('ORC|RE||9999')
      ..add(
        v2Segment('RXA', [
          '0',
          '1',
          assessed,
          assessed,
          v2Components(['998', 'No vaccine administered', _cvx]),
          '999',
          ...List.filled(13, ''),
          'NA',
        ]),
      );
    out.startOrder();
    for (final rec in recommendations) {
      out.nextSubId();
      final group = rec.targetDisease?.text?.valueString;
      final notes =
          issues
              .where(
                (i) => (_noteGroups[_clinicalCheckCode(i)] ?? const {})
                    .contains(group),
              )
              .toList();
      usedIssues.addAll(notes);
      _writeRecommendation(out, rec, notes);
    }
    body.addAll(out.take());
  }

  // Anything left concerns the request as a whole. ERR is [0..1] in this
  // reply (Table 12-1), so the sentences travel together in one ERR-8, as
  // information (ERR-3 0 "Message accepted", ERR-4 I).
  final rest = issues.where((i) => !usedIssues.contains(i)).toList();
  final err =
      rest.isEmpty
          ? null
          : V2Error(
            hl7Code: 0,
            severity: ErrSeverity.information,
            userMessage: rest.map(_issueText).join(' | '),
          );

  return [
    replyMsh(
      query,
      sender: sender,
      now: now,
      controlId: controlId,
      messageType: 'RSP^K11^RSP_K11',
      profile: 'Z42^CDCPHINVS',
    ),
    v2Segment('MSA', [AckCode.aa.code, query.controlId]),
    if (err != null) err.toSegment(),
    ..._qakQpd(query, QueryStatus.ok),
    _pidForZ42(pid),
    ...body,
  ].join('\r');
}

/// Clinical-check notes that concern a vaccine group, by group name (the
/// recommendation's targetDisease.text). Pregnancy dating decides when Tdap
/// and maternal RSV vaccine are given (OpenEvidence 2026-12-24 and
/// 2026-12-25 rulings), so those notes go with those two groups.
const _noteGroups = <String, Set<String>>{
  'tdap-in-pregnancy': {'DTaP/Tdap/Td'},
  'confirm-gestational-age': {'RSV'},
  'pregnancy-timing-unknown': {'DTaP/Tdap/Td', 'RSV'},
  'pregnancy-outcome-missing': {'DTaP/Tdap/Td', 'RSV'},
  'pregnancy-dates-disagree': {'DTaP/Tdap/Td', 'RSV'},
};

String? _clinicalCheckCode(OperationOutcomeIssue i) {
  for (final c in i.details?.coding ?? const <Coding>[]) {
    if (c.system?.valueString?.endsWith('/clinical-check') ?? false) {
      return c.code?.valueString;
    }
  }
  return null;
}

/// The Immunizations an issue names, as `Immunization/<id>`. The engine
/// writes either a reference ('Immunization/x', or a path into it,
/// 'Immunization/x.occurrence') or a FHIRPath into the request
/// ("Parameters.parameter.where(name='immunization').resource
/// .ofType(Immunization).where(id='x')", immds_response.dart
/// _immunizationPath).
Set<String> _expressions(OperationOutcomeIssue i) => {
  for (final e in i.expression ?? const <FhirString>[])
    if (e.valueString != null) ...[
      if (e.valueString!.startsWith('Immunization/'))
        e.valueString!.split('.').first,
      if (e.valueString!.contains('ofType(Immunization)'))
        for (final m in _whereId.allMatches(e.valueString!))
          'Immunization/${m.group(1)}',
    ],
};

final _whereId = RegExp(r"ofType\(Immunization\)\.where\(id='([^']*)'\)");

String _issueText(OperationOutcomeIssue i) =>
    i.details?.text?.valueString ??
    i.diagnostics?.valueString ??
    _clinicalCheckCode(i) ??
    'See the FHIR response.';

/// PID for Z42: "PID-1 (Set ID) SHALL have the literal value '1'" (IZ-46);
/// fields the profile does not support (usage X: PID-2, 4, 9, 12, 19, 20, 21;
/// Table 12-6) are emptied. The rest is the patient as the VXU sent them.
String _pidForZ42(String pid) {
  final f = pid.split('|');
  while (f.length < 22) {
    f.add('');
  }
  f[1] = '1';
  for (final n in const [2, 4, 9, 12, 19, 20, 21]) {
    f[n] = '';
  }
  return v2Segment('PID', f.sublist(1));
}

/// Antigen name to its CDSi vaccine group name.
final Map<String, String> _antigenGroup = {
  for (final g
      in scheduleSupportingData.vaccineGroupToAntigenMap?.vaccineGroupMap ??
          const <VaccineGroupMap>[])
    for (final a in g.antigen ?? const <String>[]) a: g.name ?? '',
};

/// The OBX sets for one dose's evaluations.
///
/// The guide reports evaluation "by vaccine group", one OBX set per group
/// (Appendix B, "Indicating Vaccine Group associated"). CDSi evaluates each
/// antigen. A group whose antigens all give the same answer (validity, dose
/// number, doses in series, reasons) is one set; otherwise each antigen is
/// its own set, named by its series (59780-7), so no antigen's answer is
/// lost.
List<List<ImmunizationEvaluation>> _evaluationSets(
  List<ImmunizationEvaluation> evals,
) {
  final byGroup = <String, List<ImmunizationEvaluation>>{};
  for (final e in evals) {
    final antigen = e.targetDisease.text?.valueString ?? '';
    byGroup.putIfAbsent(_antigenGroup[antigen] ?? antigen, () => []).add(e);
  }
  final sets = <List<ImmunizationEvaluation>>[];
  for (final group in byGroup.values) {
    final keys = group.map(_evaluationKey).toSet();
    if (keys.length == 1) {
      sets.add(group);
    } else {
      sets.addAll(group.map((e) => [e]));
    }
  }
  return sets;
}

String _evaluationKey(ImmunizationEvaluation e) => [
  _valid(e),
  e.doseNumberPositiveInt?.valueString,
  e.seriesDosesPositiveInt?.valueString,
  for (final r in e.doseStatusReason ?? const <CodeableConcept>[])
    r.coding?.first.code?.valueString,
].join('|');

String? _valid(ImmunizationEvaluation e) {
  for (final c in e.doseStatus.coding ?? const <Coding>[]) {
    if (c.code?.valueString == 'valid') return 'Y';
    if (c.code?.valueString == 'notvalid') return 'N';
  }
  return null;
}

String? _rxaCvx(String rxa) {
  final f = rxa.split('|');
  return f.length > 5 ? f[5].split('^').first : null;
}

String? _groupOfCvx(String? cvx) {
  for (final antigen in antigensFromCvx(cvx)) {
    final g = _antigenGroup[antigen];
    if (g != null) return g;
  }
  return null;
}

void _writeGroupAndSchedule(_ObxWriter out, String? group) {
  final groupCvx = vaccineGroupCvx[group];
  if (groupCvx != null) {
    out.ce('30956-7', 'Vaccine type', [groupCvx.$1, groupCvx.$2, _cvx]);
  }
  out.ce('59779-9', 'Immunization schedule used', [
    'VXC16',
    'ACIP',
    'CDCPHINVS',
  ]);
}

void _writeEvaluation(_ObxWriter out, List<ImmunizationEvaluation> set) {
  final first = set.first;
  final antigen = first.targetDisease.text?.valueString ?? '';
  _writeGroupAndSchedule(out, _antigenGroup[antigen]);
  if (set.length == 1 && first.series != null) {
    out.ce('59780-7', 'Immunization series name', [
      null,
      first.series!.valueString,
    ]);
  }
  final valid = _valid(first);
  if (valid == 'Y' && first.doseNumberPositiveInt != null) {
    out.nm(
      '30973-2',
      'Dose number in series',
      first.doseNumberPositiveInt!.valueString!,
    );
  }
  // 59782-3 is left out. It is "the number of doses required to meet the
  // goals of the primary series ... It would be empty for a booster dose"
  // (Appendix B, "Reporting the Number of Doses in a Series"), and boosters
  // "do not increase the number of doses in the primary series". A CDSi series
  // counts every target dose, boosters included (DTaP/Tdap/Td: 11), and marks
  // none as primary, so its count is not this number. Table B-3 makes 59782-3
  // optional.
  if (valid != null) out.id('59781-5', 'Dose validity', valid);
  for (final r in first.doseStatusReason ?? const <CodeableConcept>[]) {
    final c = r.coding?.first;
    out.ce('30982-3', 'Reason applied by forecast logic', [
      c?.code?.valueString,
      c?.display?.valueString ?? r.text?.valueString,
      _localImmds,
    ]);
  }
}

void _writeRecommendation(
  _ObxWriter out,
  ImmunizationRecommendationRecommendation rec,
  List<OperationOutcomeIssue> notes,
) {
  final groupCoding = rec.vaccineCode?.first.coding?.first;
  if (groupCoding != null) {
    out.ce('30956-7', 'Vaccine type', [
      groupCoding.code?.valueString,
      groupCoding.display?.valueString,
      _cvx,
    ]);
  }
  out.ce('59779-9', 'Immunization schedule used', [
    'VXC16',
    'ACIP',
    'CDCPHINVS',
  ]);
  if (rec.series != null) {
    out.ce('59780-7', 'Immunization series name', [
      null,
      rec.series!.valueString,
    ]);
  }
  // The next dose's number. Appendix B says "There is a different code to be
  // used for indicating the number of the next dose due" and names none, and
  // its forecast examples send no dose number. 30973-2 is the code AIRA's
  // forecast reader takes it from (VaccineForecastConnector IISConnector,
  // read 2026-12-22). Our choice, asked of OpenEvidence.
  final doseNumber = rec.doseNumberString?.valueString;
  if (doseNumber != null && int.tryParse(doseNumber) != null) {
    out.nm('30973-2', 'Dose number in series', doseNumber);
  }
  const dates = {
    '30981-5': 'Earliest date to give',
    '30980-7': 'Date vaccine due',
    '59778-1': 'Date when overdue for immunization',
    '59777-3': 'Latest date next dose may be given',
  };
  for (final entry in dates.entries) {
    for (final d
        in rec.dateCriterion ??
            const <ImmunizationRecommendationDateCriterion>[]) {
      final code = d.code.coding?.first.code?.valueString;
      final value = d.value.valueString;
      if (code == entry.key && value != null) {
        out.dt(entry.key, entry.value, v2Date(value));
      }
    }
  }
  for (final c in rec.forecastStatus.coding ?? const <Coding>[]) {
    if (c.system?.valueString == 'http://loinc.org') {
      out.ce('59783-1', 'Status in immunization series', [
        c.code?.valueString,
        c.display?.valueString,
        _loinc,
      ]);
    }
  }
  for (final r in rec.forecastReason ?? const <CodeableConcept>[]) {
    final codings = r.coding ?? const <Coding>[];
    final c =
        codings.isEmpty
            ? null
            : codings.firstWhere(
              (x) => x.system?.valueString?.contains('fhirfli.dev') ?? false,
              orElse: () => codings.first,
            );
    out.ce('30982-3', 'Reason applied by forecast logic', [
      c?.code?.valueString,
      c?.display?.valueString ?? r.text?.valueString,
      if (c?.system?.valueString?.contains('fhirfli.dev') ?? false)
        _localCicada
      else
        _localImmds,
    ]);
  }
  for (final n in notes) {
    out.st('30982-3', 'Reason applied by forecast logic', _issueText(n));
  }
}

/// OBX numbering: OBX-1 through the message, OBX-4 per order group.
class _ObxWriter {
  _ObxWriter(this.assessed);

  final String assessed;
  final List<String> _pending = [];
  int _setId = 0;
  int _subId = 0;

  void startOrder() => _subId = 0;
  void nextSubId() => _subId++;

  List<String> take() {
    final t = [..._pending];
    _pending.clear();
    return t;
  }

  void _obx(
    String type,
    String loinc,
    String name,
    String value, {
    String units = '',
  }) => _pending.add(
    v2Segment('OBX', [
      (++_setId).toString(),
      type,
      v2Components([loinc, name, _loinc]),
      _subId.toString(),
      value,
      units,
      '',
      '',
      '',
      '',
      'F',
      '',
      '',
      assessed,
    ]),
  );

  void ce(String loinc, String name, List<String?> value) =>
      _obx('CE', loinc, name, v2Components(value));
  // OBX-6 is required when OBX-2 is NM; "If there is not a unit of measure
  // available ... the value "NA" SHALL be used in CE.1 and "HL70353" in CE.3"
  // (Table 12-3). A dose number has no unit.
  void nm(String loinc, String name, String value) => _obx(
    'NM',
    loinc,
    name,
    v2Escape(value),
    units: v2Components(['NA', null, 'HL70353']),
  );
  void dt(String loinc, String name, String value) =>
      _obx('DT', loinc, name, v2Escape(value));
  void id(String loinc, String name, String value) =>
      _obx('ID', loinc, name, v2Escape(value));
  void st(String loinc, String name, String value) =>
      _obx('ST', loinc, name, v2Escape(value));
}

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

  new(this.code);
  final String code;
}

/// QAK and the echoed QPD.
///
/// QAK-1 "contains the value sent in QPD-2 (query tag)"; QAK-3 "shall mirror
/// the QPD-1 (Message Query Name) found in the query message" (chapter 12, QAK
/// field definitions). QPD "Matches the information in the requesting QBP
/// message" (Table 12-1, footnote 39), so it is copied as received.
List<String> _qakQpd(V2Inbound query, QueryStatus status) => [
  v2Segment('QAK', [query.field('QPD', 2), status.code, query.field('QPD', 1)]),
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
  const new({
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
/// for local coding systems, one alphanumeric character per z (OpenEvidence
/// 2026-12-25, v2-reply-2026-12-25.md, 6: "Use three characters, for example
/// 99IMD and 99CIC"). The code lists behind both are in V2-PLAN.md.
const _cvx = 'CVX';
const _loinc = 'LN';

/// HL7 US ImmDS StatusReason codes
/// (http://hl7.org/fhir/us/immds/CodeSystem/StatusReason).
const _localImmds = '99IMD';

/// The forecaster's own codes (http://fhirfli.dev/fhir/ig/cicada/CodeSystem):
/// forecast reasons, clinical-check and data-integrity notes, extraneous.
const _localCicada = '99CIC';

/// CE.2 "Text" is ST 1..999 (Table 4-2, Coded Element; read 2026-12-25).
const _ceTextMax = 999;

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
  V2Error? warning,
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

  // The evaluated history. A dose the VXU deleted (RXA-21 D) is never
  // echoed (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md, 9).
  for (final dose in history) {
    final ref = 'Immunization/${dose.immunizationId}';
    final rxa = _echoRxa(dose.rxa);
    if (rxa == null) {
      // A deleted dose's notes go with it, not into ERR.
      usedIssues.addAll(issues.where((i) => _expressions(i).contains(ref)));
      continue;
    }
    final evals = evaluations
        .where((e) => e.immunizationEvent.reference?.valueString == ref)
        .toList();
    final notes = issues.where((i) => _expressions(i).contains(ref)).toList();
    usedIssues.addAll(notes);
    // Every dose stays in the history, evaluated or not: Table 11-3, "Exactly
    // one high confidence match found": "Response includes a complete
    // immunization history" (CDC guide release 1.5, read 2026-12-28,
    // verbatim). A dose with neither evaluation nor note is its ORC, RXA and
    // RXR alone (Table 12-1 brackets the observation group).
    body
      ..add(dose.orc)
      ..add(rxa);
    if (dose.rxr != null) body.add(dose.rxr!);
    out.startOrder();
    final sets = _evaluationSets(evals);
    for (final set in sets) {
      out.nextSubId();
      _writeEvaluation(out, set.evals, split: set.split);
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
        // A dose dated before birth is not evaluated by the engine; the reply
        // marks it not valid (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md,
        // 8: "Dated before birth | Always | N, with 'verify date'"). Other
        // doses with only a note (from memory, not counted; refused) carry
        // no 59781-5: "Omit the 59781-5 segment rather than sending it with
        // an empty OBX-5".
        if (notes.any((n) => _issueCode(n) == 'dose-before-birth')) {
          out.id('59781-5', 'Dose validity', 'N');
        }
      }
      for (final n in notes) {
        _writeNote(out, n);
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
      final supporting = {
        for (final s in rec.supportingPatientInformation ?? const <Reference>[])
          if (s.reference?.valueString != null) s.reference!.valueString!,
      };
      final notes = issues
          .where(
            (i) =>
                (_noteGroups[_issueCode(i)] ?? const {}).contains(group) ||
                _everyGroupNotes.contains(_issueCode(i)) ||
                // "Put 'verify this allergy record' in every
                // recommendation set the allergy affects" (OpenEvidence
                // 2026-12-25, 7): the engine lists the record on each
                // recommendation it would contraindicate.
                ((_issueCode(i) == 'allergy-to-verify' ||
                        _issueCode(i) == 'record-to-verify') &&
                    _allergyBearsOn(i, group, supporting)) ||
                // OpenEvidence 2026-12-25: "warn only for the implicated
                // vaccine and others sharing its antigen".
                (_issueCode(i) == 'immune-complex-after-dose' &&
                    _issueObservations(i)
                        .any((o) => _observationBearsOn(o, group))),
          )
          .toList();
      usedIssues.addAll(notes);
      _writeRecommendation(out, rec, notes);
    }
    body.addAll(out.take());
  }

  // Anything left names no dose and no vaccine group in the reply. Clinical
  // notes belong in the dose or recommendation set, "Keep ERR (0, I) for
  // processing facts" (OpenEvidence 2026-12-25, 7); a note with no set to go
  // in is still sent rather than dropped. ERR is [0..1] in this reply (Table
  // 12-1), so [warning] (a problem with the message itself, such as a
  // missing MSH-11) takes it and these sentences follow in its ERR-8;
  // otherwise they travel as information (ERR-3 0 "Message accepted",
  // ERR-4 I).
  if (warning != null && warning.severity == ErrSeverity.error) {
    // MSA-1 is AA here, "Message was accepted without error" (Table 0008);
    // a message with an error is answered with an ACK, AR or AE, instead.
    throw ArgumentError('Z42 is MSA AA; an error ERR needs an ACK instead.');
  }
  final rest = issues
      .where((i) => !usedIssues.contains(i))
      .map(_issueText)
      .toList();
  final err = switch ((warning, rest.isEmpty)) {
    (null, true) => null,
    (null, false) => V2Error(
      hl7Code: 0,
      severity: ErrSeverity.information,
      userMessage: rest.join(' | '),
    ),
    (final V2Error w, _) => V2Error(
      hl7Code: w.hl7Code,
      severity: w.severity,
      location: w.location,
      applicationCode: w.applicationCode,
      userMessage: [
        if (w.userMessage != null) w.userMessage!,
        ...rest,
      ].join(' | '),
    ),
  };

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
  'rsv-vaccine-in-pregnancy': {'RSV'},
  'pregnancy-outcome-missing': {'DTaP/Tdap/Td', 'RSV'},
  'pregnancy-dates-disagree': {'DTaP/Tdap/Td', 'RSV'},
  // OpenEvidence 2026-12-25 (allergy-immune-complex-arthus-2026-12-25.md):
  // ACIP's Arthus precaution is for DT, Td, DTaP and Tdap; the rabies note
  // concerns further rabies vaccine doses.
  'arthus-precaution': {'DTaP/Tdap/Td'},
  'arthus-carrier-verify': {'DTaP/Tdap/Td'},
  'rabies-immune-complex': {'Rabies'},
  // OpenEvidence 2026-12-26 (previous-dose-influenza-covid-2026-12-26.md):
  // the precaution concerns the influenza types still allowed; the allergist
  // note, further COVID-19 doses.
  'influenza-type-precaution': {'Influenza'},
  'covid-allergist-review': {'COVID-19'},
  // OpenEvidence 2026-12-22 (v2-condition-codes-2026-12-22.md): A22-A23 "an
  // MMR precaution"; E1 rabies exposure; B6 GBS, for further doses of the
  // vaccine type it followed.
  'mmr-thrombocytopenia-precaution': {'MMR'},
  'rabies-exposure': {'Rabies'},
  'gbs-tetanus-precaution': {'DTaP/Tdap/Td'},
  'gbs-influenza-precaution': {'Influenza'},
};

/// Notes for every recommendation set: OpenEvidence 2026-12-22, A7, "ACIP's
/// acute-illness precaution, which applies to every vaccine".
const _everyGroupNotes = {'acute-illness-precaution'};

/// The issue's code in the forecaster's clinical-check or data-integrity
/// code system.
String? _issueCode(OperationOutcomeIssue i) {
  for (final c in i.details?.coding ?? const <Coding>[]) {
    final system = c.system?.valueString ?? '';
    if (system.endsWith('/clinical-check') ||
        system.endsWith('/data-integrity')) {
      return c.code?.valueString;
    }
  }
  return null;
}

/// A note as OBX 30982-3, value type CE: the note's code, the sentence, 99CIC.
/// "The same observation should not switch between CE and ST. Send a note
/// code with the sentence as its text" (OpenEvidence 2026-12-25, 7). CE.1 is
/// required (Table 4-2), so a note with no code is sent as "note".
void _writeNote(_ObxWriter out, OperationOutcomeIssue n) {
  var text = _issueText(n);
  if (text.length > _ceTextMax) text = text.substring(0, _ceTextMax);
  out.ce('30982-3', 'Reason applied by forecast logic', [
    _issueCode(n) ?? 'note',
    text,
    _localCicada,
  ]);
}

/// RXA as echoed in the evaluated history, or null for a deleted dose.
/// "Never return a dose sent with RXA-21 = D (delete). Clear RXA-21 on the
/// others" (OpenEvidence 2026-12-25, 9); RXA-21 is usage O in Z42 (Table
/// 12-1's RXA, read 2026-12-25). The rest is the VXU's own text: V2Inbound
/// accepts only the standard delimiters, so nothing needs re-escaping.
String? _echoRxa(String rxa) {
  final f = rxa.split('|');
  if (f.length <= 21) return rxa;
  if (f[21] == 'D') return null;
  f[21] = '';
  return f.join('|').replaceFirst(RegExp(r'\|+$'), '');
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
      for (final m in _whereId.allMatches(e.valueString!))
        '${m.group(1)}/${m.group(2)}',
    ],
};

/// `ofType(Type).where(id='x')` in a FHIRPath into the request.
final _whereId = RegExp(r"ofType\((\w+)\)\.where\(id='([^']*)'\)");

/// Whether an allergy-to-verify note bears on the recommendation for
/// [group]: the recommendation lists the record (supportingPatientInformation,
/// which the engine fills with the records whose observation contraindicates
/// one of the group's series), and the note's CDSi observation is a
/// contraindication of an antigen in the group. One record can be a
/// candidate for several observations (a tobramycin allergy for 106
/// gentamicin and 107 neomycin), each its own note, and each goes only where
/// its observation applies.
bool _allergyBearsOn(
  OperationOutcomeIssue i,
  String? group,
  Set<String> supporting,
) {
  if (!_expressions(i).any(supporting.contains)) return false;
  final observation = _issueObservations(i).firstOrNull;
  if (observation == null) return true;
  return _observationBearsOn(observation, group);
}

/// The issue's CDSi observation codings, in order.
List<String> _issueObservations(OperationOutcomeIssue i) => [
  for (final c in i.details?.coding ?? const <Coding>[])
    if ((c.system?.valueString?.endsWith('/cdsi-observation-codes') ?? false) &&
        c.code?.valueString != null)
      c.code!.valueString!,
];

/// Whether CDSi [observation] is a contraindication of an antigen in [group],
/// or evidence of immunity to one (a hepatitis A disease record to verify,
/// OpenEvidence 2026-12-22 C4, bears on the hepatitis A recommendation).
bool _observationBearsOn(String observation, String? group) {
  for (final antigen in _groupAntigens[group] ?? const <String>[]) {
    final ci = antigenSupportingDataMap[antigen]?.contraindications;
    final codes = <String?>{
      for (final c
          in ci?.vaccineGroup?.contraindication ??
              const <GroupContraindication>[])
        c.observationCode,
      for (final c
          in ci?.vaccine?.contraindication ?? const <VaccineContraindication>[])
        c.observationCode,
      for (final h
          in antigenSupportingDataMap[antigen]?.immunity?.clinicalHistory ??
              const <ClinicalHistory>[])
        h.guidelineCode,
    };
    if (codes.contains(observation)) return true;
  }
  return false;
}

String _issueText(OperationOutcomeIssue i) =>
    i.details?.text?.valueString ??
    i.diagnostics?.valueString ??
    _issueCode(i) ??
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

/// CDSi vaccine group name to its antigens, in CDSi's order.
final Map<String, List<String>> _groupAntigens = {
  for (final g
      in scheduleSupportingData.vaccineGroupToAntigenMap?.vaccineGroupMap ??
          const <VaccineGroupMap>[])
    g.name ?? '': g.antigen ?? const <String>[],
};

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
/// antigen, and only the antigens the dose contains. A group whose antigens
/// all give the same answer (validity, dose number, reasons; not the number
/// of doses, which the reply leaves out) is one set; otherwise each antigen
/// is its own set, named by its series (59780-7) and in its reason text, in
/// the order CDSi lists the group's antigens, so no antigen's answer is lost
/// (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md, 2).
List<({List<ImmunizationEvaluation> evals, bool split})> _evaluationSets(
  List<ImmunizationEvaluation> evals,
) {
  final byGroup = <String, List<ImmunizationEvaluation>>{};
  for (final e in evals) {
    final antigen = _antigenOf(e);
    byGroup.putIfAbsent(_antigenGroup[antigen] ?? antigen, () => []).add(e);
  }
  final sets = <({List<ImmunizationEvaluation> evals, bool split})>[];
  for (final group in byGroup.values) {
    final keys = group.map(_evaluationKey).toSet();
    if (keys.length == 1) {
      sets.add((evals: group, split: false));
    } else {
      final ordered = [...group]
        ..sort((a, b) => _antigenRank(a).compareTo(_antigenRank(b)));
      sets.addAll(ordered.map((e) => (evals: [e], split: true)));
    }
  }
  return sets;
}

String _antigenOf(ImmunizationEvaluation e) =>
    e.targetDisease.text?.valueString ?? '';

/// The antigen's place in its CDSi vaccine group's antigen list.
int _antigenRank(ImmunizationEvaluation e) {
  final antigen = _antigenOf(e);
  final i = (_groupAntigens[_antigenGroup[antigen]] ?? const <String>[])
      .indexOf(antigen);
  return i < 0 ? 1 << 20 : i;
}

String _evaluationKey(ImmunizationEvaluation e) => [
  _valid(e),
  _extraneous(e),
  e.doseNumberPositiveInt?.valueString,
  for (final r in e.doseStatusReason ?? const <CodeableConcept>[])
    r.coding?.first.code?.valueString,
].join('|');

bool _extraneous(ImmunizationEvaluation e) =>
    e.doseStatus.coding?.any((c) => c.code?.valueString == 'extraneous') ??
    false;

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

void _writeEvaluation(
  _ObxWriter out,
  List<ImmunizationEvaluation> set, {
  required bool split,
}) {
  final first = set.first;
  final antigen = _antigenOf(first);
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
  // When the set is one antigen of a split group, its reasons name it.
  final prefix = split ? '$antigen: ' : '';
  // An extraneous dose is N, and "N usually means 'repeat' ... Make the
  // reason mandatory and explicit: 'Extra dose, not needed; do not repeat'"
  // (OpenEvidence 2026-12-25, 4). It fills no target dose, so it has no
  // 30973-2 (sent only for Y above).
  if (_extraneous(first)) {
    out.ce('30982-3', 'Reason applied by forecast logic', [
      'extraneous',
      '${prefix}Extra dose, not needed; do not repeat',
      _localCicada,
    ]);
  }
  for (final r in first.doseStatusReason ?? const <CodeableConcept>[]) {
    final c = r.coding?.first;
    final text = c?.display?.valueString ?? r.text?.valueString;
    out.ce('30982-3', 'Reason applied by forecast logic', [
      c?.code?.valueString,
      if (text == null) null else '$prefix$text',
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
  // OpenEvidence 2026-12-25 (v2-reply-2026-12-25.md, 11) agreed, and said to
  // omit it when "the dose is recurring, such as a Td booster". When the
  // antigens of a group need different numbers, the number sent is CDSi's
  // own for the group (FORECASTDN-2), the one the FHIR reply carries; we did
  // not take OpenEvidence's "omit" there (decided with Grey 2026-12-25).
  final doseNumber = rec.doseNumberString?.valueString;
  final n = doseNumber == null ? null : int.tryParse(doseNumber);
  if (n != null && !_nextDoseRecurs(rec, n)) {
    out.nm('30973-2', 'Dose number in series', doseNumber!);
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
    final c = codings.isEmpty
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
    _writeNote(out, n);
  }
}

/// Whether dose [n] of [rec]'s series is, or comes after, the series'
/// recurring dose (CDSi seriesDose recurringDose "Yes"): a Td booster every
/// 10 years, a yearly influenza dose. Its number counts repeats, not a place
/// in a series. The series are the recommendation's own (`series`) or, for a
/// group several series answer together (DTaP/Tdap/Td), the contributing
/// series the engine names in the recommendation's detail extension
/// (`seriesName`); the number is left out only when every one of them is at
/// or past its recurring dose. With no series named, it is sent.
bool _nextDoseRecurs(ImmunizationRecommendationRecommendation rec, int n) {
  final names = {
    if (rec.series?.valueString != null) rec.series!.valueString!,
    if (rec.series == null) ..._nestedSeriesNames(rec.extension_),
  };
  if (names.isEmpty) return false;
  for (final name in names) {
    final series = _seriesByName[name];
    if (series == null) return false;
    final doses = series.seriesDose ?? const <SeriesDose>[];
    final k = doses.indexWhere((d) => d.recurringDose?.toString() == 'Yes');
    if (k < 0 || n < k + 1) return false;
  }
  return true;
}

Iterable<String> _nestedSeriesNames(List<FhirExtension>? extensions) sync* {
  for (final e in extensions ?? const <FhirExtension>[]) {
    if (e.url.valueString == 'seriesName' &&
        e.valueString?.valueString != null) {
      yield e.valueString!.valueString!;
    }
    yield* _nestedSeriesNames(e.extension_);
  }
}

/// CDSi series by name (names are unique across antigens).
final Map<String, Series> _seriesByName = {
  for (final antigen in antigenSupportingDataMap.values)
    for (final series in antigen.series ?? const <Series>[])
      if (series.seriesName != null) series.seriesName!: series,
};

/// OBX numbering: OBX-1 through the message, OBX-4 per order group.
class _ObxWriter {
  new(this.assessed);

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

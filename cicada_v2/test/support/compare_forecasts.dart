/// One CDC case forecast two ways, over FHIR and over version 2, reduced to
/// what must be equal: every evaluation and every recommendation.
library;

import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:cicada_v2/src/outbound/ack.dart';
import 'package:cicada_v2/src/outbound/rsp.dart';
import 'package:cicada_v2/src/outbound/v2_text.dart';
import 'package:fhir_r4/fhir_r4.dart';

import 'cdc_case_messages.dart';

/// The outcome of one case.
class CaseComparison {
  const new({
    required this.id,
    required this.fhir,
    required this.v2,
    required this.messages,
    required this.z42,
    required this.expectedZ42,
  });

  final String id;

  /// The reduced replies, one line per evaluation or recommendation.
  final List<String> fhir;
  final List<String> v2;
  final CaseMessages messages;

  /// The service's reply to the case's QBP.
  final String z42;

  /// The Z42 the FHIR forecast gives for the same query and history, the
  /// stamp (MSH-7) and control id (MSH-10) aside.
  final String expectedZ42;

  /// [z42] with its MSH-7 and MSH-10 blanked, to compare with
  /// [expectedZ42].
  String get z42Content => _unstamped(z42);

  bool get same =>
      fhir.length == v2.length &&
      [for (var i = 0; i < fhir.length; i++) fhir[i] == v2[i]].every((b) => b);
}

/// A fresh service whose converter reads 99CDSI as CDSi observation codes.
V2Service caseService() => V2Service(
  converter: V2ToFhir(localCodingSystems: const {cdsiLocalName: cdsiSystem}),
);

/// The sentences of the transplant-date-needed note that state the date on
/// the transplant record. Version 2 cannot send a record with no date: its
/// start is OBX-14, "else message date" (OpenEvidence 2026-12-22, R3,
/// cdc_records.dart), so the version 2 side has a first recorded date (the
/// message's) where the FHIR case has none (2016-UC-0060). Both give the
/// series no dates; only these sentences differ, and they are left out of
/// the comparison.
final RegExp _transplantRecordDate = RegExp(
  r'no transplant date is on file\.|the records give no single transplant '
  r'date\.|No transplant record gives a transplant date\.|The records place the '
  r'transplant no later than \S+; without a transplant date, dose 1 falls '
  r'due no later than \S+\.',
);

String _unstamped(String message) {
  final lines = message.split('\r');
  final msh = lines.first.split('|');
  if (msh.length > 9) {
    msh[6] = '';
    msh[9] = '';
  }
  return [
    msh.join('|'),
    ...lines.skip(1),
  ].join('\r').replaceAll(_transplantRecordDate, '<transplant record date>');
}

/// Forecasts [caseJson] over FHIR and through [service] over version 2.
CaseComparison compareCase(V2Service service, Map<String, Object?> caseJson) {
  final params = [
    for (final p in caseJson['parameter']! as List)
      (p as Map).cast<String, Object?>(),
  ];
  final patient =
      (params.firstWhere((p) => p['name'] == 'patient')['resource']! as Map)
          .cast<String, Object?>();
  final id = patient['id']! as String;
  final messages = caseMessages(caseJson);

  // What version 2 cannot carry is compared by leaving it out of the FHIR
  // side too.
  final fhirInput = {
    ...caseJson,
    'parameter': [
      for (final p in params)
        if (!messages.dropped.contains((p['resource'] as Map?)?['id'])) p,
    ],
  };
  final fhirReply = forecastFromParameters(Parameters.fromJson(fhirInput));
  final caseResources = [
    for (final p in fhirInput['parameter']! as List<Map<String, Object?>>)
      if (p['resource'] != null)
        (p['resource']! as Map).cast<String, Object?>(),
  ];
  final fhirLines = reduce(fhirReply, _keys(caseResources));

  service.clear();
  final ack = service.handle(messages.vxu);
  final z42 = service.handle(messages.qbp);
  final stored = service.patient((id: id, authority: 'CDCTEST', type: 'MR'));
  final assessmentDate = DateTime.parse(
    params.firstWhere((p) => p['name'] == 'assessmentDate')['valueDate']!
        as String,
  );
  final List<String> v2Lines;
  var expectedZ42 = '';
  if (stored == null) {
    v2Lines = ['no patient stored; ACK: ${ack.replaceAll('\r', ' / ')}'];
  } else {
    // The Z42 the FHIR reply gives, each dose under the case's own
    // Immunization (the same dose, matched by date and CVX in order).
    final caseDoses = [
      for (final r in caseResources)
        if (r['resourceType'] == 'Immunization') r,
    ];
    final history = <HistoryDose>[];
    final unused = [...caseDoses];
    for (final d in stored.history) {
      final key = _doseKeys([
        stored.records.firstWhere((x) => x['id'] == d.immunizationId),
      ]).values.single;
      final match = unused
          .where((r) => _doseKeys([r]).values.single == key)
          .firstOrNull;
      if (match != null) unused.remove(match);
      history.add(
        HistoryDose(
          immunizationId: (match?['id'] ?? 'unmatched') as String,
          orc: d.orc,
          rxa: d.rxa,
          rxr: d.rxr,
        ),
      );
    }
    expectedZ42 = _unstamped(
      buildRspZ42(
        V2Inbound.parse(messages.qbp),
        pid: stored.pid,
        history: history,
        response: fhirReply,
        assessmentDate: assessmentDate,
        sender: const ReplySender(),
        now: DateTime.utc(2000),
        controlId: 'X',
      ),
    );
    final v2Reply = forecastFromParameters(
      parametersFor(stored, assessmentDate),
    );
    v2Lines = reduce(v2Reply, _keys(stored.records));
  }
  return CaseComparison(
    id: id,
    fhir: fhirLines,
    v2: v2Lines,
    messages: messages,
    z42: z42,
    expectedZ42: expectedZ42,
  );
}

/// Each reference to a record, written as what the record is (the ids
/// differ: the case names its own, the converter makes new ones). A dose is
/// its date and CVX; any other record its code. The resource type is left
/// out: a Procedure in the case arrives as a Condition over version 2, and
/// what must match is the forecast.
Map<String, String> _keys(List<Map<String, Object?>> resources) => {
  ..._doseKeys([
    for (final r in resources)
      if (r['resourceType'] == 'Immunization') r,
  ]),
  for (final r in resources)
    if (r['resourceType'] != 'Immunization' && r['code'] != null)
      '${r['resourceType']}/${r['id']}': 'record ${_codings(r['code'])}',
};

String _codes(Object? concept) =>
    [for (final c in (concept! as Map)['coding']! as List) (c as Map)['code']]
        .join('/');

String _codings(Object? concept) => [
  for (final c in (concept! as Map)['coding'] as List? ?? const [])
    '${(c as Map)['system']}|${c['code']}',
].join(',');

Map<String, String> _doseKeys(List<Map<String, Object?>> immunizations) => {
  for (final i in immunizations)
    'Immunization/${i['id']}':
        'dose ${(i['occurrenceDateTime']! as String).substring(0, 10)} '
        'CVX ${_codes(i['vaccineCode'])}',
};

/// The evaluations and recommendations of [reply], one JSON line each, with
/// each dose reference written as its date and CVX and resource ids dropped.
List<String> reduce(Parameters reply, Map<String, String> doseKeys) {
  final lines = <String>[];
  Object? clean(Object? v) {
    if (v is Map) {
      return {
        for (final e in v.entries)
          if (e.key != 'id' && e.key != 'contained' && e.key != 'patient')
            e.key: e.key == 'reference' && v['reference'] is String
                ? _ref(v['reference'] as String, doseKeys)
                : clean(e.value),
      };
    }
    if (v is List) return [for (final x in v) clean(x)];
    if (v is String) return _ref(v, doseKeys);
    return v;
  }

  for (final p in reply.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is ImmunizationEvaluation) {
      lines.add('evaluation ${jsonEncode(clean(r.toJson()))}');
    }
    if (r is ImmunizationRecommendation) {
      for (final rec in r.recommendation) {
        final json = (clean(rec.toJson())! as Map).cast<String, Object?>();
        // The records a recommendation rests on are a set: the forecaster
        // lists them in an order that follows the records' ids, which differ
        // between the two paths.
        final supporting = json['supportingPatientInformation'] as List?;
        if (supporting != null) {
          json['supportingPatientInformation'] = [
            for (final s in supporting) jsonEncode(s),
          ]..sort();
        }
        lines.add('recommendation ${jsonEncode(json)}');
      }
    }
  }
  return lines;
}

/// A reference or expression with every dose id written as its key.
String _ref(String s, Map<String, String> doseKeys) {
  var out = s;
  for (final e in doseKeys.entries) {
    out = out.replaceAll(e.key, e.value);
  }
  return out;
}

/// [V2Inbound] reads the reply's segments.
List<String> replySegments(String reply) => V2Inbound.parse(reply).segments;

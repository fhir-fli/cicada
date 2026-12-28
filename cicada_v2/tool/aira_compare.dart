// Compares what AIRA's forecast reader made of each reply (tool/aira_proof,
// one JSON line per case) with the FHIR forecast for the same history: the
// birth date, sex and doses of the VXU the connector actually sent, assessed
// on the date of its QBP (MSH-7, the date the service assesses on).
//
// For every case it checks:
// - the reader raised no issue and marked no line PROBLEM or NOT_READ;
// - every forecast it read (vaccine CVX, dose number, the four dates, series
//   status) equals the FHIR recommendation with that CVX, and every FHIR
//   recommendation was read;
// - every evaluation it read (dose, vaccine group CVX, validity, dose number)
//   equals the FHIR evaluations of that dose, written per vaccine group.
//
// - each forecast set's series status code on the wire (59783-1) equals the
//   FHIR recommendation's, since the reader drops codes it does not know.
//
// What this does not check: the reasons (30982-3), which the reader keeps as
// a code only. And it writes the FHIR answer in version 2 terms with the
// reply's own rules (one entry per vaccine group unless its antigens differ,
// a dose number only on a valid dose, none for a recurring dose), so it shows
// that AIRA reads what the reply means. That the reply encodes the FHIR answer
// line by line is proof 1 (test/cdc_cases_both_ways_test.dart).
//
// Writes one line per difference to <out.tsv> as it goes, and counts.
//
//   dart run tool/aira_compare.dart <reader.ndjson> <out.tsv>
import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// AIRA's series-status map (IISConnector `adminStatusMap`, ff8008ba): the
/// only LOINC answers it knows. Any other code is read as no status at all.
const _airaStatus = {
  'LA13423-1': 'NOT_COMPLETE',
  'LA13422-3': 'NOT_COMPLETE',
  'LA13421-5': 'COMPLETE',
  'LA13424-9': 'AGED_OUT',
};

final Map<String, String> _antigenGroup = {
  for (final g
      in scheduleSupportingData.vaccineGroupToAntigenMap?.vaccineGroupMap ??
          const <VaccineGroupMap>[])
    for (final a in g.antigen ?? const <String>[]) a: g.name ?? '',
};

void main(List<String> args) {
  final out = File(args[1]).openSync(mode: FileMode.write)
    ..writeStringSync('case\tkind\tkey\treader\tfhir\n');
  final counts = <String, int>{};
  final casesWith = <String, Set<String>>{};
  var n = 0;
  var clean = 0;
  for (final line in File(args[0]).readAsLinesSync()) {
    if (line.trim().isEmpty) continue;
    final r = (jsonDecode(line) as Map).cast<String, Object?>();
    final id = r['id']! as String;
    n++;
    final diffs = <List<String>>[];
    void diff(String kind, String key, Object? reader, Object? fhir) =>
        diffs.add([kind, key, '$reader', '$fhir']);

    if (r['error'] != null) {
      diff('error', '', r['error'], '');
    } else {
      for (final i in r['issues']! as List) {
        final m = i as Map;
        final what = '${m['level']} ${m['description']}';
        diff('reader issue', '${m['path']}', what, '');
      }
      for (final l in r['lines']! as List) {
        final m = l as Map;
        // The reader records no observation code for these lines, so it is
        // taken from OBX-3 here.
        final f = '${m['line']}'.split('|');
        final code = f.length > 3 && f[0] == 'OBX' ? f[3].split('^')[0] : '';
        if (m['status'] == 'NOT_READ' && code == '59780-7') {
          // Series name in an evaluation set: handleEvaluation has no branch
          // for it unless it opens the set (ff8008ba); a forecast set's is
          // EXPECTED_BUT_NOT_READ.
          diff(
            'known: series name (59780-7) in an evaluation, not read',
            f.length > 5 ? f[5] : '',
            m['reason'],
            '',
          );
        } else if (m['status'] == 'PROBLEM' || m['status'] == 'NOT_READ') {
          diff('line ${m['status']}', '${m['line']}', m['reason'], '');
        }
      }
      if (r['rspCount'] != 1) diff('queries', '', r['rspCount'], 1);
      _compare(r, diff);
    }
    if (diffs.every((d) => d[0].startsWith('known: '))) clean++;
    for (final d in diffs) {
      counts[d[0]] = (counts[d[0]] ?? 0) + 1;
      (casesWith[d[0]] ??= {}).add(id);
      out
        ..writeStringSync('$id\t${d.join('\t')}\n')
        ..flushSync();
    }
  }
  out.closeSync();
  stdout.writeln(
    '$n cases, $clean with no difference other than the known limits '
    '(rows starting "known: ")',
  );
  for (final e in counts.entries) {
    stdout.writeln('${e.key}: ${e.value} in ${casesWith[e.key]!.length} cases');
  }
}

void _compare(
  Map<String, Object?> r,
  void Function(String kind, String key, Object? reader, Object? fhir) diff,
) {
  final messages = (r['messages']! as Map).cast<String, Object?>();
  final vxu = ((messages['VXU']! as List).single as String).split('\r');
  final qbp = ((messages['QBP']! as List).first as String).split('\r');
  final pid = vxu.firstWhere((s) => s.startsWith('PID|')).split('|');
  final assessed = _iso(qbp.first.split('|')[6]);

  // The FHIR request, from the messages as sent.
  final doseKeys = <String, String>{};
  final params = <Map<String, Object?>>[
    {'name': 'assessmentDate', 'valueDate': assessed},
    {
      'name': 'patient',
      'resource': {
        'resourceType': 'Patient',
        'id': 'p',
        'gender': pid[8] == 'M' ? 'male' : 'female',
        'birthDate': _iso(pid[7]),
      },
    },
  ];
  var i = 0;
  for (final s in vxu.where((s) => s.startsWith('RXA|'))) {
    final f = s.split('|');
    final cvx = f[5].split('^').first;
    final date = _iso(f[3]);
    final id = 'd${i++}';
    doseKeys['Immunization/$id'] = '$date CVX $cvx';
    params.add({
      'name': 'immunization',
      'resource': {
        'resourceType': 'Immunization',
        'id': id,
        'status': 'completed',
        'vaccineCode': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
          ],
        },
        'patient': {'reference': 'Patient/p'},
        'occurrenceDateTime': date,
      },
    });
  }
  final reply = forecastFromParameters(
    Parameters.fromJson({'resourceType': 'Parameters', 'parameter': params}),
  );

  // Forecasts, compared as lists so a repeated or missing one shows.
  final fhirByCvx = <String, List<String>>{};
  final fhirStatus = <String>[];
  final recurringOmitted = <String, String>{};
  final evaluations = <ImmunizationEvaluation>[];
  for (final p in reply.parameter ?? const <ParametersParameter>[]) {
    final res = p.resource;
    if (res is ImmunizationEvaluation) evaluations.add(res);
    if (res is! ImmunizationRecommendation) continue;
    for (final rec in res.recommendation) {
      final cvx = rec.vaccineCode?.first.coding?.first.code?.valueString ?? '';
      String? date(String loinc) => rec.dateCriterion
          ?.where((d) => d.code.coding?.first.code?.valueString == loinc)
          .map((d) => d.value.valueString?.substring(0, 10))
          .firstOrNull;
      final loinc = rec.forecastStatus.coding
          ?.where((c) => c.system?.valueString == 'http://loinc.org')
          .map((c) => c.code?.valueString)
          .firstOrNull;
      fhirStatus.add('CVX $cvx status $loinc');
      if (loinc != null && !_airaStatus.containsKey(loinc)) {
        diff(
          'known: series status AIRA has no code for',
          'CVX $cvx',
          null,
          loinc,
        );
      }
      final dose = rec.doseNumberString?.valueString;
      String key(String? d) => _forecastKey(
        d,
        date('30981-5'),
        date('30980-7'),
        date('59778-1'),
        date('59777-3'),
        _airaStatus[loinc],
      );
      (fhirByCvx[cvx] ??= []).add(key(dose));
      // The reply leaves out the number of a recurring dose (OpenEvidence
      // 2026-12-25, v2-reply-2026-12-25.md, 11): the same forecast with no
      // number is what the reader should then see.
      final n = dose == null ? null : int.tryParse(dose);
      if (n != null && _recurs(rec, n)) {
        recurringOmitted[key(dose)] = key(null);
      }
    }
  }
  // The reader makes one forecast per vaccine group it maps the CVX to, the
  // same for every OBX set with that CVX; one group stands for the set.
  final readerForecasts = (r['forecasts']! as List)
      .cast<Map<String, Object?>>();
  final firstGroup = <String, String>{};
  for (final m in readerForecasts) {
    final g = '${m['group']}';
    final c = '${m['cvx']}';
    final held = firstGroup[c];
    if (held == null || g.compareTo(held) < 0) firstGroup[c] = g;
  }
  final readerByCvx = <String, List<String>>{};
  for (final m in readerForecasts) {
    if ('${m['group']}' != firstGroup['${m['cvx']}']) continue;
    (readerByCvx['${m['cvx']}'] ??= []).add(
      _forecastKey(
        m['doseNumber'] as String?,
        m['earliest'] as String?,
        m['due'] as String?,
        m['overdue'] as String?,
        m['latest'] as String?,
        m['admin'] as String?,
      ),
    );
  }
  bool same(List<String> x, List<String> y) =>
      ([...x]..sort()).join('\n') == ([...y]..sort()).join('\n');
  for (final cvx in {...fhirByCvx.keys, ...readerByCvx.keys}) {
    final a = readerByCvx[cvx] ?? const <String>[];
    final b = fhirByCvx[cvx] ?? const <String>[];
    if (same(a, b)) continue;
    if (same(a, [for (final k in b) recurringOmitted[k] ?? k])) {
      diff(
        'known: dose number of a recurring dose left out',
        'CVX $cvx',
        a.join(' ; '),
        b.join(' ; '),
      );
      continue;
    }
    diff(
      a.isEmpty
          ? 'forecast not read'
          : b.isEmpty
          ? 'forecast not in FHIR'
          : 'forecast differs',
      'CVX $cvx',
      a.join(' ; '),
      b.join(' ; '),
    );
  }

  // The series status on the wire (59783-1), which the reader turns into
  // nothing when it has no code for it: each forecast set's code must be
  // the FHIR recommendation's LOINC code.
  final rsp = ((messages['RSP']! as List).last as String).split('\r');
  final wireStatus = <String>[];
  var inForecast = false;
  String? setCvx;
  String? setStatus;
  void close() {
    if (setCvx != null) wireStatus.add('CVX $setCvx status $setStatus');
    setCvx = null;
    setStatus = null;
  }

  for (final seg in rsp) {
    final f = seg.split('|');
    if (f.first == 'RXA') {
      close();
      inForecast = f.length > 5 && f[5].split('^').first == '998';
    } else if (inForecast && f.first == 'OBX' && f.length > 5) {
      final code = f[3].split('^').first;
      if (code == '30956-7') {
        close();
        setCvx = f[5].split('^').first;
      } else if (code == '59783-1') {
        setStatus = f[5].split('^').first;
      }
    }
  }
  close();
  if (!same(wireStatus, fhirStatus)) {
    diff(
      'series status on the wire differs',
      '',
      wireStatus.join(' ; '),
      fhirStatus.join(' ; '),
    );
  }

  // Evaluations, per dose: one entry per vaccine group, or per antigen when
  // the group's antigens disagree.
  final fhirEval = <String, List<String>>{};
  final byDoseGroup = <String, List<ImmunizationEvaluation>>{};
  for (final e in evaluations) {
    final dose = doseKeys[e.immunizationEvent.reference?.valueString] ?? '?';
    final antigen = e.targetDisease.text?.valueString ?? '';
    final group = _antigenGroup[antigen] ?? antigen;
    (byDoseGroup['$dose\u0000$group'] ??= []).add(e);
  }
  for (final e in byDoseGroup.entries) {
    final parts = e.key.split('\u0000');
    final groupCvx = vaccineGroupCvx[parts[1]]?.$1;
    final keys = e.value.map(_evaluationSplitKey).toSet();
    final sets = keys.length == 1 ? [e.value.first] : e.value;
    for (final ev in sets) {
      final valid = _valid(ev);
      (fhirEval[parts[0]] ??= []).add(
        _evaluationKey(
          groupCvx,
          valid,
          valid == 'Y' ? ev.doseNumberPositiveInt?.valueString : null,
        ),
      );
    }
  }
  final readerEval = <String, List<String>>{};
  for (final e in r['evaluations']! as List) {
    final m = e as Map;
    (readerEval['${m['doseDate']} CVX ${m['doseCvx']}'] ??= []).add(
      _evaluationKey(
        m['groupCvx'] as String?,
        m['valid'] as String?,
        m['doseNumber'] as String?,
      ),
    );
  }
  for (final dose in {...fhirEval.keys, ...readerEval.keys}) {
    final a = [...?readerEval[dose]]..sort();
    final b = [...?fhirEval[dose]]..sort();
    if (a.join(';') == b.join(';')) continue;
    diff('evaluation differs', dose, a.join(' ; '), b.join(' ; '));
  }
}

String _forecastKey(
  String? dose,
  String? earliest,
  String? due,
  String? overdue,
  String? latest,
  String? status,
) =>
    'dose ${_v(dose)}, earliest ${_v(earliest)}, due ${_v(due)}, '
    'overdue ${_v(overdue)}, latest ${_v(latest)}, status ${_v(status)}';

/// CDSi series by name.
final Map<String, Series> _seriesByName = {
  for (final antigen in antigenSupportingDataMap.values)
    for (final series in antigen.series ?? const <Series>[])
      if (series.seriesName != null) series.seriesName!: series,
};

/// Whether dose [n] of every series answering [rec] (its `series`, or the
/// series named in its detail extensions) is at or past that series' first
/// recurring dose (CDSi seriesDose recurringDose "Yes").
bool _recurs(ImmunizationRecommendationRecommendation rec, int n) {
  Iterable<String> nested(List<FhirExtension>? es) sync* {
    for (final e in es ?? const <FhirExtension>[]) {
      if (e.url.valueString == 'seriesName' &&
          e.valueString?.valueString != null) {
        yield e.valueString!.valueString!;
      }
      yield* nested(e.extension_);
    }
  }

  final names = rec.series?.valueString != null
      ? {rec.series!.valueString!}
      : nested(rec.extension_).toSet();
  if (names.isEmpty) return false;
  for (final name in names) {
    final doses = _seriesByName[name]?.seriesDose ?? const <SeriesDose>[];
    final k = doses.indexWhere((d) => d.recurringDose?.toString() == 'Yes');
    if (k < 0 || n < k + 1) return false;
  }
  return true;
}

/// An empty value is no value: the reader starts its fields as "".
String _evaluationKey(String? group, String? valid, String? dose) =>
    'group ${_v(group)} valid ${_v(valid)} dose ${_v(dose)}';

String? _v(String? s) => s == null || s.isEmpty ? null : s;

String _evaluationSplitKey(ImmunizationEvaluation e) => [
  _valid(e),
  e.doseStatus.coding?.any((c) => c.code?.valueString == 'extraneous'),
  e.doseNumberPositiveInt?.valueString,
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

/// yyyyMMdd... as yyyy-MM-dd.
String _iso(String v2) =>
    '${v2.substring(0, 4)}-${v2.substring(4, 6)}-${v2.substring(6, 8)}';

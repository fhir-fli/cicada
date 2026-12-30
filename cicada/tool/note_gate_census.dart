// ignore_for_file: avoid_print
// A command-line tool: it prints its counts.
//
// Three clinician notes are shown only "while a series still owes a dose".
// Until 2026-12-30 the reply asked that of ANY series of the antigen; the
// answer that matches the forecast is the series behind it ([reportedSeries]).
// This counts, over every CDC test case, how often the two disagree.
//
//   dart run tool/note_gate_census.dart <out.tsv>
import 'dart:io';

import 'package:cicada/cicada.dart';

import '../test/cdc_suite.dart';

bool _from170(VaxSeries s) =>
    s.series.seriesDose
        ?.elementAtOrNull(s.targetDose)
        ?.preferableInterval
        ?.any((i) => i.fromRelevantObs?.code == '170') ??
    false;

void main(List<String> args) {
  final out = File(args[0]).openSync(mode: FileMode.write);
  final differ = <String, int>{};
  final anyTrue = <String, int>{};
  var cases = 0;
  for (final file in [
    'test/healthyTestCases.ndjson',
    'test/conditionTestCases.ndjson',
  ]) {
    final all = loadCdcTestCases(file);
    for (var i = 0; i < all.length; i++) {
      cases++;
      final id = cdcCaseId(all[i], i);
      final r = evaluateForForecast(all[i]);
      final reported = reportedSeries(r);
      for (final (gate, disease, needs170) in [
        ('mmr-thrombocytopenia-precaution', 'Measles', false),
        ('tdap-in-pregnancy', 'Pertussis', true),
        ('confirm-gestational-age', 'RSV', true),
      ]) {
        bool owes(VaxSeries s) =>
            s.shouldRecieveAnotherDose && (!needs170 || _from170(s));
        final any =
            r.agMap[disease]?.groups.values
                .expand((g) => g.series)
                .any(owes) ??
            false;
        final best = reported
            .where((s) => s.targetDisease == disease)
            .any(owes);
        if (any) anyTrue[gate] = (anyTrue[gate] ?? 0) + 1;
        if (any != best) {
          differ[gate] = (differ[gate] ?? 0) + 1;
          out
            ..writeStringSync('$id\t$gate\tany=$any\treported=$best\n')
            ..flushSync();
        }
      }
    }
  }
  out.closeSync();
  print('$cases cases');
  for (final gate in anyTrue.keys) {
    print('$gate: any-series says owes in ${anyTrue[gate]}; '
        'differs from the reported series in ${differ[gate] ?? 0}');
  }
  print('gates never true: checked 3 gates; differ=$differ');
}

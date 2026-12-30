// Counts how the CDC suites' dose comparison (test/cdc_suite.dart
// `cdcMismatches`) comes to pass. That comparison accepts a dose when any
// antigen its vaccine carries has the expected status, so a dose could pass on
// an antigen outside the vaccine group CDC's row is about. This puts every
// expected dose in one class: every antigen of the row's group that evaluated
// it has the expected status (D), they split (C), only an antigen outside the
// group has it (B), or the row's group never evaluated the dose, which is
// another vaccine named in the row, such as the live vaccine in a live-virus
// conflict case (A). Run from cicada/:
//   dart run tool/dose_match_census.dart <rows.tsv> > <counts.txt>
// Results: cicada_generator/results/dose_match_census.txt and .tsv.
// Control: a second argument `control` swaps inside and outside the row's
// group, so class A and class D must trade counts.
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:cicada/generated_files/test_condition_doses.dart';
import 'package:cicada/generated_files/test_condition_forecasts.dart';
import 'package:cicada/generated_files/test_doses.dart';
import 'package:cicada/generated_files/test_forecasts.dart';
import 'package:collection/collection.dart';

import '../test/cdc_suite.dart';
import '../test/condition_test.dart' show conditionExcelToEngine;
import '../test/healthy_test.dart' show healthyExcelToEngine;

void main(List<String> args) {
  final out = File(args[0])
    ..writeAsStringSync(
      'suite\tcase\tdose\texpected\t'
      'rowGroup\tclass\tinGroupMatched\tinGroupNot\toutGroupMatched\n',
    );
  final control = args.length > 1 && args[1] == 'control';
  final counts = <String, int>{};
  final cases = <String, Set<String>>{};
  void run(
    String suite,
    String path,
    Map<String, List<Map<String, Object>>> doses,
    Map<String, List<Map<String, String>>> forecasts,
    Map<String, String> names,
  ) {
    final all = loadCdcTestCases(path);
    for (var i = 0; i < all.length; i++) {
      final id = cdcCaseId(all[i], i);
      final expectedDoses = doses[id];
      if (expectedDoses == null) continue;
      final rowVgs = {
        for (final f in forecasts[id] ?? const <Map<String, String>>[])
          names[f['vaccineGroup']!.trim()] ?? f['vaccineGroup']!.trim(),
      };
      final result = evaluateForForecast(all[i]);
      for (final doseMap in expectedDoses) {
        final expected = VaxDose.fromJson(doseMap);
        if (expected.evalStatus == null) continue;
        final type = doseMap['seriesType'] as String?;
        final inYes = <String>[];
        final inNo = <String>[];
        final outYes = <String>[];
        final outNo = <String>[];
        result.agMap.forEach((name, antigen) {
          if (!expected.antigens
              .map((s) => s.toLowerCase())
              .contains(name.toLowerCase())) {
            return;
          }
          var any = false;
          var match = false;
          antigen.groups.forEach((_, group) {
            for (final series in group.series) {
              if (type != null && series.series.seriesType != null) {
                if (series.series.seriesType.toString().toLowerCase() != type) {
                  continue;
                }
              }
              final d = series.doses.firstWhereOrNull(
                (d) => d.doseId == expected.doseId,
              );
              if (d == null || d.evalStatus == null) continue;
              any = true;
              if (d.evalStatus == expected.evalStatus) match = true;
            }
          });
          if (!any) return;
          final inGroup = rowVgs.contains(antigen.vaccineGroupName) != control;
          (inGroup ? (match ? inYes : inNo) : (match ? outYes : outNo)).add(
            name,
          );
        });
        final loose = inYes.isNotEmpty || outYes.isNotEmpty;
        final cls = !loose
            ? 'fails-today'
            : rowVgs.isEmpty
            ? 'no-row-group'
            : inYes.isEmpty && inNo.isEmpty
            ? 'A-row-group-never-evaluated-dose'
            : inYes.isEmpty
            ? 'B-passes-only-outside-row-group'
            : inNo.isNotEmpty
            ? 'C-row-group-antigens-split'
            : 'D-all-row-group-antigens-match';
        counts['$suite $cls'] = (counts['$suite $cls'] ?? 0) + 1;
        (cases['$suite $cls'] ??= {}).add(id);
        if (!cls.startsWith('D')) {
          out.writeAsStringSync(
            '$suite\t$id\t${expected.doseId}\t${expected.evalStatus}\t'
            '${rowVgs.join(",")}\t$cls\t${inYes.join(",")}\t'
            '${inNo.join(",")}\t${outYes.join(",")}\n',
            mode: FileMode.append,
            flush: true,
          );
        }
      }
    }
  }

  run(
    'healthy',
    'test/healthyTestCases.ndjson',
    testDoses,
    testForecasts,
    healthyExcelToEngine,
  );
  run(
    'condition',
    'test/conditionTestCases.ndjson',
    testConditionDoses,
    testConditionForecasts,
    conditionExcelToEngine,
  );
  for (final k in counts.keys.toList()..sort()) {
    stdout.writeln('$k\tdoses ${counts[k]}\tcases ${cases[k]!.length}');
  }
}

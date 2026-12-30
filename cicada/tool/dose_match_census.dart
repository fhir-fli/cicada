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
// group; classes B and C, empty in the real run, must then appear.
//
// A second question, per dose. Until 2026-12-30 the suite accepted a match
// in any series of an antigen, while the reply reported one evaluation per
// dose and target disease, from the first series group whose first
// prioritized series evaluated the dose. The `reported` rows keep that old
// pick, computed here, so the run still shows what it cost; the
// `now-reported` and `now-differs` rows are what the engine reports today
// (lib/forecast/reported_evaluations.dart). `reported` says whether those
// evaluations, one per antigen of the row's group, all have the expected
// status (all), some do (some), none does (none), or none exists (absent).
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:cicada/generated_files/test_condition_doses.dart';
import 'package:cicada/generated_files/test_condition_forecasts.dart';
import 'package:cicada/generated_files/test_doses.dart';
import 'package:cicada/generated_files/test_forecasts.dart';
import 'package:collection/collection.dart';

import '../test/cdc_row_collapse.dart';
import '../test/cdc_suite.dart';
import '../test/condition_test.dart' show conditionExcelToEngine;
import '../test/healthy_test.dart' show healthyExcelToEngine;

void main(List<String> args) {
  final out = File(args[0])
    ..writeAsStringSync(
      'suite\tcase\tdose\texpected\t'
      'rowGroup\tclass\tinGroupMatched\tinGroupNot\toutGroupMatched\t'
      'reported\treportedDetail\tbest\tbestOfRowType\tbestDetail\t'
      'rowForecastSeries\trowForecastDetail\n',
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
      // Every dose any series evaluated: does a series behind one of the
      // vaccine group's forecasts evaluate it too?
      final behind = {
        for (final list in result.vaccineGroupForecasts.values)
          for (final f in list) ...f.contributingSeries,
      };
      for (final antigen in result.agMap.values) {
        final evaluated = <String>{};
        final covered = <String>{};
        for (final group in antigen.groups.values) {
          for (final series in group.series) {
            for (final d in series.doses) {
              if (d.evalStatus == null) continue;
              evaluated.add(d.doseId);
              if (behind.contains(series)) covered.add(d.doseId);
            }
          }
        }
        counts['$suite all-doses evaluated (dose x antigen)'] =
            (counts['$suite all-doses evaluated (dose x antigen)'] ?? 0) +
            evaluated.length;
        final un = evaluated.difference(covered);
        if (un.isNotEmpty) {
          counts['$suite all-doses with no forecast series'] =
              (counts['$suite all-doses with no forecast series'] ?? 0) +
              un.length;
          (cases['$suite all-doses with no forecast series'] ??= {}).add(id);
          (cases['$suite uncovered ${antigen.targetDisease}'] ??= {}).add(id);
          counts['$suite uncovered ${antigen.targetDisease}'] =
              (counts['$suite uncovered ${antigen.targetDisease}'] ?? 0) +
              un.length;
        }
      }
      for (final doseMap in expectedDoses) {
        final expected = VaxDose.fromJson(doseMap);
        if (expected.evalStatus == null) continue;
        final type = doseMap['seriesType'] as String?;
        final inYes = <String>[];
        final inNo = <String>[];
        final outYes = <String>[];
        final outNo = <String>[];
        final reported = <String>[];
        var reportedYes = 0;
        final row = <String>[];
        var rowYes = 0;
        for (final vg in rowVgs) {
          final f = collapseForComparison(result.vaccineGroupForecasts[vg]);
          for (final series in f?.contributingSeries ?? const <VaxSeries>[]) {
            if (!expected.antigens
                .map((s) => s.toLowerCase())
                .contains(series.targetDisease.toLowerCase())) {
              continue;
            }
            final d = series.doses.firstWhereOrNull(
              (d) => d.doseId == expected.doseId,
            );
            if (d == null || d.evalStatus == null) continue;
            if (d.evalStatus == expected.evalStatus) rowYes++;
            row.add('${series.series.seriesName}=${d.evalStatus}');
          }
        }
        final best = <String>[];
        var bestYes = 0;
        var bestTyped = 0;
        var bestTypedYes = 0;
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
          if (rowVgs.contains(antigen.vaccineGroupName)) {
            for (final entry in antigen.groups.entries) {
              final group = entry.value;
              final series = group.prioritizedSeries.isNotEmpty
                  ? group.prioritizedSeries.first
                  : group.series.firstOrNull;
              final d = series?.doses.firstWhereOrNull(
                (d) => d.doseId == expected.doseId,
              );
              if (d == null || d.evalStatus == null) continue;
              if (d.evalStatus == expected.evalStatus) reportedYes++;
              reported.add(
                '$name/${entry.key}/${series!.series.seriesName}='
                '${d.evalStatus}',
              );
              break;
            }
          }
          if (rowVgs.contains(antigen.vaccineGroupName)) {
            for (final series
                in result.bestPatientSeries[antigen.targetDisease] ??
                    const <VaxSeries>[]) {
              final d = series.doses.firstWhereOrNull(
                (d) => d.doseId == expected.doseId,
              );
              if (d == null || d.evalStatus == null) continue;
              final yes = d.evalStatus == expected.evalStatus;
              if (yes) bestYes++;
              final typed =
                  type == null ||
                  series.series.seriesType == null ||
                  series.series.seriesType.toString().toLowerCase() == type;
              if (typed) {
                bestTyped++;
                if (yes) bestTypedYes++;
              }
              best.add(
                '$name/${series.series.seriesType}/'
                '${series.series.seriesName}=${d.evalStatus}',
              );
            }
          }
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
        final rep = reported.isEmpty
            ? 'absent'
            : reportedYes == reported.length
            ? 'all'
            : reportedYes == 0
            ? 'none'
            : 'some';
        String grade(int yes, int n) => n == 0
            ? 'absent'
            : yes == n
            ? 'all'
            : yes == 0
            ? 'none'
            : 'some';
        final bst = grade(bestYes, best.length);
        final bstTyped = grade(bestTypedYes, bestTyped);
        final rw = grade(rowYes, row.length);
        if (loose && !cls.startsWith('A')) {
          for (final k in [
            'best-$bst',
            'best-of-row-type-$bstTyped',
            'row-forecast-series-$rw',
          ]) {
            counts['$suite $k'] = (counts['$suite $k'] ?? 0) + 1;
            (cases['$suite $k'] ??= {}).add(id);
          }
        }
        counts['$suite $cls'] = (counts['$suite $cls'] ?? 0) + 1;
        (cases['$suite $cls'] ??= {}).add(id);
        // What the engine reports now, through the function the suites
        // compare with (lib/forecast/reported_evaluations.dart). The
        // `reported` columns above keep the pick the reply made until
        // 2026-12-30, so one run gives the before and the after.
        final now = reportedEvaluationsOfDose(
          reportedEvaluations(result),
          doseId: expected.doseId,
          antigens: expected.antigens,
          vaccineGroups: rowVgs.toSet(),
          seriesType: type,
        );
        final nowGrade = grade(
          now.where((e) => e.dose.evalStatus == expected.evalStatus).length,
          now.length,
        );
        counts['$suite now-reported-$nowGrade'] =
            (counts['$suite now-reported-$nowGrade'] ?? 0) + 1;
        (cases['$suite now-reported-$nowGrade'] ??= {}).add(id);
        // Where what is reported is not CDC's row: is CDC's status reported
        // from a series of another type (the difference is the row's
        // series type only), or from none (the status itself differs)?
        if (nowGrade != 'all') {
          final anyType = reportedEvaluationsOfDose(
            reportedEvaluations(result),
            doseId: expected.doseId,
            antigens: expected.antigens,
            vaccineGroups: rowVgs.toSet(),
          );
          final k = anyType.isEmpty
              ? 'not reported at all'
              : anyType.every((e) => e.dose.evalStatus == expected.evalStatus)
              ? "CDC's status, another series type"
              : anyType.any((e) => e.dose.evalStatus == expected.evalStatus)
              ? "CDC's status from one series, another from a second"
              : 'status differs';
          counts['$suite now-differs: $k'] =
              (counts['$suite now-differs: $k'] ?? 0) + 1;
          (cases['$suite now-differs: $k'] ??= {}).add(id);
          stderr.writeln('$suite\t$id\t${expected.doseId}\t$k');
        }
        if (loose && !cls.startsWith('A')) {
          counts['$suite reported-$rep'] =
              (counts['$suite reported-$rep'] ?? 0) + 1;
          (cases['$suite reported-$rep'] ??= {}).add(id);
        }
        if (!cls.startsWith('D') ||
            rep != 'all' ||
            bst != 'all' ||
            rw != 'all') {
          out.writeAsStringSync(
            '$suite\t$id\t${expected.doseId}\t${expected.evalStatus}\t'
            '${rowVgs.join(",")}\t$cls\t${inYes.join(",")}\t'
            '${inNo.join(",")}\t${outYes.join(",")}\t$rep\t'
            '${reported.join(" | ")}\t$bst\t$bstTyped\t${best.join(" | ")}\t'
            '$rw\t${row.join(" | ")}\n',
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
    stdout.writeln('$k\tdoses ${counts[k]}\tcases ${cases[k]?.length}');
  }
}

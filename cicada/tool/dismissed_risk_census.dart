// ignore_for_file: avoid_print
// Table 8-14 rule 3 against the engine's own dismissal of Aged Out and Not
// Recommended series: does a standard series ever lose its place to a risk
// series that is itself dismissed, leaving the antigen with no best series?
//
// Every CDC condition case is run at its own assessment date and again with
// the assessment moved 1, 2, 5, 10, 20, 40 and 60 years later (doses and
// conditions as sent), because CDC's cases do not reach the situation.
//
//   dart run tool/dismissed_risk_census.dart <rows.tsv>
import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

import '../test/cdc_suite.dart';

void main(List<String> args) {
  final out = File(args[0])
    ..writeAsStringSync(
      'case\tyearsLater\tantigen\tstandard\tstandardStatus\trisk\t'
      'riskStatus\tbest\n',
      flush: true,
    );
  final all = loadCdcTestCases('test/conditionTestCases.ndjson');
  var runs = 0;
  var hits = 0;
  final hitCases = <String>{};
  for (var i = 0; i < all.length; i++) {
    final id = cdcCaseId(all[i], i);
    for (final years in [0, 1, 2, 5, 10, 20, 40, 60]) {
      final json =
          jsonDecode(jsonEncode(all[i].toJson())) as Map<String, dynamic>;
      for (final p
          in (json['parameter'] as List).cast<Map<String, dynamic>>()) {
        if (p['name'] != 'assessmentDate') continue;
        for (final k in ['valueDate', 'valueDateTime']) {
          final v = p[k] as String?;
          if (v == null) continue;
          final y = int.parse(v.substring(0, 4)) + years;
          p[k] = '$y${v.substring(4)}'.replaceFirst('-02-29', '-02-28');
        }
      }
      final ForecastResult result;
      try {
        result = evaluateForForecast(Parameters.fromJson(json));
      } on Object catch (e) {
        print('$id +$years threw $e');
        continue;
      }
      runs++;
      for (final antigen in result.agMap.values) {
        final best = result.bestPatientSeries[antigen.targetDisease] ?? [];
        final pri = <String, VaxSeries>{
          for (final g in antigen.groups.entries)
            if (g.value.prioritizedSeries.isNotEmpty)
              g.key: g.value.prioritizedSeries.first,
        };
        for (final s in pri.values) {
          if (s.series.seriesType != SeriesType.standard) continue;
          if (s.seriesStatus != SeriesStatus.notComplete) continue;
          if (best.contains(s)) continue;
          final named = s.series.equivalentSeriesGroups?.toString();
          final risk = pri[named];
          if (risk == null || risk.series.seriesType != SeriesType.risk) {
            continue;
          }
          if (best.any((b) => b.seriesGroupKey == risk.seriesGroupKey)) {
            continue;
          }
          hits++;
          hitCases.add(id);
          out.writeAsStringSync(
            '$id\t$years\t${antigen.targetDisease}\t${s.series.seriesName}\t'
            '${s.seriesStatus}\t${risk.series.seriesName}\t'
            '${risk.seriesStatus}\t'
            '${best.map((b) => b.series.seriesName).join("|")}\n',
            mode: FileMode.append,
            flush: true,
          );
        }
      }
    }
  }
  print('runs $runs\thits $hits\tcases ${hitCases.length}');
}

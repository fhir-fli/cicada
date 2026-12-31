// ignore_for_file: avoid_print, lines_longer_than_80_chars
// A command-line tool: it prints its counts.
//
// Counts the CDC test cases in which the engine makes more than one forecast
// for a vaccine group (a standard and a risk best patient series, Chapter 9).
// CDC's workbook has one forecast row per case, so each such case needs the
// test harness to choose (test/cdc_row_collapse.dart).
//
//   dart run tool/multi_forecast_census.dart <out.tsv>
import 'dart:io';

import 'package:cicada/cicada.dart';

import '../test/cdc_suite.dart';

void main(List<String> args) {
  final out = File(args[0]).openSync(mode: FileMode.write);
  for (final file in [
    'test/healthyTestCases.ndjson',
    'test/conditionTestCases.ndjson',
  ]) {
    final all = loadCdcTestCases(file);
    var cases = 0;
    var groups = 0;
    for (var i = 0; i < all.length; i++) {
      final id = cdcCaseId(all[i], i);
      final r = evaluateForForecast(all[i]);
      var any = false;
      r.vaccineGroupForecasts.forEach((group, forecasts) {
        if (forecasts.length < 2) return;
        any = true;
        groups++;
        out
          ..writeStringSync(
            '$id\t$group\t${forecasts.map((f) => '${f.isRiskForecast ? 'risk' : 'standard'}:${f.status}:${f.contributingSeries.map((s) => s.series.seriesName).join('+')}').join('\t')}\n',
          )
          ..flushSync();
      });
      if (any) cases++;
    }
    print(
      '$file: ${all.length} cases, $cases with a vaccine group holding '
      'more than one forecast ($groups vaccine groups)',
    );
  }
  out.closeSync();
}

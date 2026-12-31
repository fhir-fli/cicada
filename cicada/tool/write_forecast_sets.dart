// ignore_for_file: avoid_print
// A command-line tool: it prints its count.
//
// Writes test/forecast_sets.tsv: for each CDC test case, every forecast the
// engine makes for the vaccine group of CDC's row. CDC's row holds one
// forecast and a patient can have several, so the suites pass a row that one
// of them matches; this file is what makes an extra, missing or wrong one
// fail (test/cdc_suite.dart). Read the diff before committing a new one.
//
//   dart run tool/write_forecast_sets.dart
import 'dart:io';

import 'package:cicada/generated_files/test_condition_forecasts.dart';
import 'package:cicada/generated_files/test_forecasts.dart';

import '../test/cdc_suite.dart';
import '../test/condition_test.dart';
import '../test/healthy_test.dart';

void main() {
  final out = File(forecastSetsPath).openSync(mode: FileMode.write);
  var lines = 0;
  for (final (path, expected, names) in [
    ('test/healthyTestCases.ndjson', testForecasts, healthyExcelToEngine),
    (
      'test/conditionTestCases.ndjson',
      testConditionForecasts,
      conditionExcelToEngine,
    ),
  ]) {
    for (final line in forecastSets(path, expected, names)) {
      out
        ..writeStringSync('$line\n')
        ..flushSync();
      lines++;
    }
  }
  out.closeSync();
  print('$lines lines in $forecastSetsPath');
}

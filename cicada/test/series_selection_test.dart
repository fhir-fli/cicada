// Sections 8.2 and 8.7 of the logic specification, on the points an outside
// review of 2026-12-30 found no test could tell apart.

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart' show Parameters;
import 'package:test/test.dart';

import 'cdc_suite.dart';

Parameters _case(String id) {
  for (final file in ['healthy', 'condition']) {
    final all = loadCdcTestCases('test/${file}TestCases.ndjson');
    for (var i = 0; i < all.length; i++) {
      if (cdcCaseId(all[i], i) == id) return all[i];
    }
  }
  throw StateError('no CDC case $id');
}

void main() {
  test('SELECTBEST-2: a tie goes to the best ranked series preference, not '
      "to the first series in CDC's file", () {
    final group = evaluateForForecast(_case('2013-0337'))
        .agMap['Hib']!
        .groups['1']!;
    // CDC lists Hib group 1 with preferences 1, 3, 4, 5, 2.
    expect(
      [
        for (final s in group.series)
          '${s.series.selectSeries?.seriesPreference}',
      ],
      ['1', '3', '4', '5', '2'],
    );
    // Tie every series but the first: preference 2 is listed last.
    final tied = group.series.skip(1).toList();
    for (final s in tied) {
      s.score = 3;
    }
    group.prioritizedSeries.clear();
    group.prioritizedScoredSeries(tied);
    expect(
      group.prioritizedSeries.first.series.seriesName,
      'Hib PRP-OMP 3-dose series',
    );
    expect(group.prioritizedSeries, hasLength(1));
  });

  test('Series Preference 10 is a preference, and an unknown number is an '
      'error', () {
    // CDC's HepB data gives "HepB Twinrix 4-dose series" preference 10;
    // until 2026-12-30 it was read as none.
    final twinrix = antigenSupportingDataMap['HepB']!.series!.firstWhere(
      (s) => s.seriesName == 'HepB Twinrix 4-dose series',
    );
    expect(twinrix.selectSeries!.seriesPreference, SeriesPreference.ten);
    expect(SeriesPreference.fromString('10').toString(), '10');
    expect(() => SeriesPreference.fromString('11'), throwsFormatException);
    expect(SeriesPreference.fromString('n/a'), isNull);
    // Every preference in CDC's data is read.
    for (final antigen in antigenSupportingDataMap.values) {
      for (final s in antigen.series ?? const <Series>[]) {
        expect(
          s.selectSeries?.seriesPreference,
          isNot(SeriesPreference.none),
          reason: s.seriesName,
        );
      }
    }
  });

  test('Table 8-3, fifth rule: a contraindicated group with a default series '
      'is answered from it', () {
    // CDC case 2016-UC-0017: rotavirus contraindicated, one valid dose.
    // More than one scorable series, none complete, none in-process
    // (SELECTB-16 needs Not Complete), one default: "Rotavirus 3-dose
    // series".
    final result = evaluateForForecast(_case('2016-UC-0017'));
    final forecast = result.vaccineGroupForecasts['Rotavirus']!.single;
    expect(forecast.status, SeriesStatus.contraindicated);
    expect(
      forecast.contributingSeries.single.series.seriesName,
      'Rotavirus 3-dose series',
    );
    expect(
      forecast.contributingSeries.single.series.selectSeries!.defaultSeries,
      Binary.yes,
    );
  });
}

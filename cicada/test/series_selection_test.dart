// Sections 8.2 and 8.7 of the logic specification, on the points an outside
// review of 2026-12-30 found no test could tell apart.

import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart'
    show ImmunizationEvaluation, Parameters, ParametersParameter;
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

Map<String, dynamic> _json(String id) =>
    jsonDecode(jsonEncode(_case(id).toJson())) as Map<String, dynamic>;

List<Map<String, dynamic>> _parameters(Map<String, dynamic> json) =>
    (json['parameter'] as List).cast<Map<String, dynamic>>();

void main() {
  test('SELECTB-7 and SELECTSCORE-2: a contraindicated default is still the '
      'default, so the other series are not scorable without a valid dose', () {
    // No group in CDC's data has exactly this shape for one patient.
    VaxSeries series(String name, {required bool isDefault}) => VaxSeries(
      targetDisease: 'Test',
      assessmentDate: VaxDate(2021, 1, 1),
      dob: VaxDate(2020, 1, 1),
      series: Series.fromJson({
        'seriesName': name,
        'seriesType': 'Standard',
        'selectSeries': {'defaultSeries': isDefault ? 'Yes' : 'No'},
        'seriesDose': [
          {'doseNumber': 'Dose 1'},
        ],
      }),
    );
    final standing = series('default', isDefault: true)
      ..seriesStatus = SeriesStatus.contraindicated;
    final other = series('other', isDefault: false);
    final group = VaxGroup(
      targetDisease: 'Test',
      vaccineGroup: 'Test',
      vaccineGroupName: 'Test',
      series: [standing, other],
      assessmentDate: VaxDate(2021, 1, 1),
      dob: VaxDate(2020, 1, 1),
    );
    final scorable = group.getScorableSeries(
      group.getRelevantSeries(group.series),
    );
    expect(scorable, isEmpty);
    // Table 8-3, fifth rule.
    expect(group.getPrioritizedSeries(scorable, group.series), same(standing));
  });

  test('SELECTBEST-2: a series with no preference loses a tie to one that '
      'has any', () {
    final group = evaluateForForecast(_case('2013-0337'))
        .agMap['Hib']!
        .groups['1']!;
    // Take the preference off the first series (CDC gives it 1).
    final first = group.series.first;
    final select = first.series.selectSeries!.toJson()
      ..remove('seriesPreference');
    first.series = first.series.copyWith(
      selectSeries: SelectSeries.fromJson(select),
    );
    expect(first.series.selectSeries!.seriesPreference, isNull);
    final tied = [first, group.series[3]];
    for (final s in tied) {
      s.score = 3;
    }
    group.prioritizedSeries.clear();
    group.prioritizedScoredSeries(tied);
    expect(group.prioritizedSeries.single, same(group.series[3]));
  });

  test('SELECTB-19 and SELECTB-5 count doses for a series with no forecast '
      'date', () {
    // CDC case 2016-UC-0179 (Japanese Encephalitis, contraindicated) with
    // longer-term travel (observation 165) and doses on 2016-05-15 and
    // 2016-05-22. The series group has no default series, so the finding 17
    // deviation scores its two contraindicated series by section 8.5.
    // "Japanese Encephalitis risk 2-dose series 18-65 years" reads both
    // doses valid (7 days apart is its interval); "Japanese Encephalitis
    // risk 2-dose series" reads the second not valid. Most valid doses and
    // closest to completion decide it; they had been skipped for a series
    // with no forecast date and the first series listed answered.
    final json = _json('2016-UC-0179');
    final parameters = _parameters(json);
    final dose1 = parameters.firstWhere(
      (p) => (p['resource'] as Map?)?['resourceType'] == 'Immunization',
    );
    (dose1['resource'] as Map)['occurrenceDateTime'] = '2016-05-15';
    final dose2 = jsonDecode(jsonEncode(dose1)) as Map<String, dynamic>;
    (dose2['resource'] as Map)['id'] = '2016-UC-0179_dose2';
    (dose2['resource'] as Map)['occurrenceDateTime'] = '2016-05-22';
    parameters
      ..add(dose2)
      ..add({
        'name': 'Observation',
        'resource': {
          'resourceType': 'Observation',
          'id': '2016-UC-0179_obs2',
          'status': 'final',
          'code': {
            'coding': [
              {
                'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
                'code': '165',
              },
            ],
          },
          'subject': {'reference': 'Patient/2016-UC-0179'},
        },
      });
    for (final p in parameters) {
      if (p['name'] == 'assessmentDate') {
        for (final k in ['valueDate', 'valueDateTime']) {
          if (p.containsKey(k)) p[k] = '2016-06-30';
        }
      }
    }
    final result = evaluateForForecast(Parameters.fromJson(json));
    final forecast = result.vaccineGroupForecasts['Japanese Encephalitis']!;
    expect(forecast.single.status, SeriesStatus.contraindicated);
    expect(
      forecast.single.contributingSeries.single.series.seriesName,
      'Japanese Encephalitis risk 2-dose series 18-65 years',
    );
    final statuses = [
      for (final p
          in buildImmdsResponse(result).parameter ??
              const <ParametersParameter>[])
        if (p.resource is ImmunizationEvaluation)
          (p.resource! as ImmunizationEvaluation)
              .doseStatus
              .coding!
              .first
              .code!
              .valueString,
    ];
    expect(statuses, ['valid', 'valid']);
  });

  test('Table 8-3, fifth rule: the default series answers for a '
      'contraindicated group even when it is not scorable', () {
    // CDC case 2016-UC-0007 (hepatitis A contraindicated, one dose) with
    // the birth date moved so the patient is 19 at the assessment. "HepA
    // adult 2-dose series" reads the dose valid and is scorable; the
    // default, "HepA 2-dose series", is not. The letter of the rule gives
    // the group to the default (asked of CDC, CDC-REPORT.md finding 17).
    final json = _json('2016-UC-0007');
    final parameters = _parameters(json);
    final assessment = parameters.firstWhere(
      (p) => p['name'] == 'assessmentDate',
    );
    final on =
        (assessment['valueDate'] ?? assessment['valueDateTime']) as String;
    final born = '${int.parse(on.substring(0, 4)) - 19}${on.substring(4, 10)}';
    for (final p in parameters) {
      final r = p['resource'] as Map<String, dynamic>?;
      if (r?['resourceType'] == 'Patient') r!['birthDate'] = born;
    }
    final result = evaluateForForecast(Parameters.fromJson(json));
    final forecast = result.vaccineGroupForecasts['HepA']!.single;
    expect(forecast.status, SeriesStatus.contraindicated);
    final series = forecast.contributingSeries.single.series;
    expect(series.seriesName, 'HepA 2-dose series');
    expect(series.selectSeries!.defaultSeries, Binary.yes);
  });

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
    expect(() => SeriesPreference.fromString('0'), throwsFormatException);
    expect(() => SeriesPreference.fromString('2.5'), throwsFormatException);
    expect(() => SeriesPreference.fromJson(11), throwsFormatException);
    expect(SeriesPreference.fromString('n/a'), isNull);
    expect(SeriesPreference.fromString(''), SeriesPreference.none);
    // However a spreadsheet or JSON writes the number.
    expect(SeriesPreference.fromString(' 3 '), SeriesPreference.three);
    expect(SeriesPreference.fromString('03'), SeriesPreference.three);
    expect(SeriesPreference.fromString('3.0'), SeriesPreference.three);
    expect(SeriesPreference.fromJson(10), SeriesPreference.ten);
    expect(SeriesPreference.fromJson(10.0), SeriesPreference.ten);
    // CDC's workbooks state no preference (n/a) for ten series, all
    // meningococcal; every other series carries a rank.
    final unranked = <String>[];
    for (final entry in antigenSupportingDataMap.entries) {
      for (final s in entry.value.series ?? const <Series>[]) {
        final preference = s.selectSeries?.seriesPreference;
        expect(preference, isNot(SeriesPreference.none), reason: s.seriesName);
        if (preference == null) unranked.add(entry.key);
      }
    }
    expect(unranked, hasLength(10));
    expect(unranked.toSet(), {'Meningococcal', 'Meningococcal B'});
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

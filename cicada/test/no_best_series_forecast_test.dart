// When Table 8-14 selects no best patient series.
//
// FORECASTVG-1 makes a vaccine group forecast from best patient series, so
// with none there is no forecast. The engine still makes one when every
// series group's prioritized series is Aged Out, Not Recommended or
// Contraindicated (a labelled deviation in forecast.dart). These are the
// patients two outside reviews of 2026-12-30 found it getting wrong; no CDC
// case reaches them as assessed here.

import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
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

/// CDC case [id] as sent, assessed on [date].
Parameters _assessedOn(String id, String date) {
  final json =
      jsonDecode(jsonEncode(_case(id).toJson())) as Map<String, dynamic>;
  var moved = 0;
  for (final p in (json['parameter'] as List).cast<Map<String, dynamic>>()) {
    if (p['name'] != 'assessmentDate') continue;
    for (final k in ['valueDate', 'valueDateTime']) {
      if (p.containsKey(k)) {
        p[k] = date;
        moved++;
      }
    }
  }
  if (moved != 1) throw StateError('$id: $moved assessment dates');
  return Parameters.fromJson(json);
}

List<ImmunizationEvaluation> _evaluations(Parameters reply) => [
  for (final p in reply.parameter ?? const <ParametersParameter>[])
    if (p.resource is ImmunizationEvaluation)
      p.resource! as ImmunizationEvaluation,
];

void main() {
  test('a contraindicated patient younger than the minimum age to start '
      'is still told the vaccine is contraindicated, and the dose is still '
      'evaluated', () {
    // CDC case 2016-UC-0179 (Japanese Encephalitis, contraindicated; born
    // 1977-12-10), moved to 15 days of age with its dose at 10 days. CDC's
    // Japanese Encephalitis series start at 2 months.
    final json = jsonDecode(
      jsonEncode(_case('2016-UC-0179').toJson()),
    ) as Map<String, dynamic>;
    var doses = 0;
    for (final p in (json['parameter'] as List).cast<Map<String, dynamic>>()) {
      if (p['name'] == 'assessmentDate') {
        if (p.containsKey('valueDate')) p['valueDate'] = '1977-12-25';
        if (p.containsKey('valueDateTime')) p['valueDateTime'] = '1977-12-25';
      }
      final r = p['resource'] as Map<String, dynamic>?;
      if (r?['resourceType'] == 'Immunization') {
        r!['occurrenceDateTime'] = '1977-12-20';
        doses++;
      }
    }
    expect(doses, 1);
    final result = evaluateForForecast(Parameters.fromJson(json));
    final forecasts = result.vaccineGroupForecasts['Japanese Encephalitis'];
    expect(forecasts, hasLength(1));
    expect(forecasts!.single.status, SeriesStatus.contraindicated);
    // It stands on "Japanese Encephalitis risk 2-dose series" alone.
    expect(forecasts.single.isRiskForecast, isTrue);
    final evaluations = _evaluations(buildImmdsResponse(result));
    expect(evaluations, isNotEmpty);
    for (final e in evaluations) {
      expect(e.doseStatus.coding!.first.code!.valueString, 'notvalid');
    }
  });

  test('a routine series is not dropped for a risk series that is itself '
      'dismissed', () {
    // CDC case 2016-UC-0029 with the assessment moved 40 years later: the
    // record still says pregnant (it carries no date), so "RSV risk pregnant
    // 1-dose series" is relevant, and Not Recommended. The patient is now
    // over 75 and "RSV 75 years+ 1-dose series", which names the pregnant
    // series' group as equivalent, is Not Complete. Table 8-14 rule 3 read
    // by its letter drops the routine series for the risk one; the engine
    // does not report a Not Recommended series as best, so the forecast
    // read Not Recommended (cicada_generator/results/dismissed_risk_census.tsv).
    final json = jsonDecode(
      jsonEncode(_case('2016-UC-0029').toJson()),
    ) as Map<String, dynamic>;
    var moved = 0;
    for (final p in (json['parameter'] as List).cast<Map<String, dynamic>>()) {
      if (p['name'] != 'assessmentDate') continue;
      for (final k in ['valueDate', 'valueDateTime']) {
        final v = p[k] as String?;
        if (v == null) continue;
        p[k] = '${int.parse(v.substring(0, 4)) + 40}${v.substring(4)}';
        moved++;
      }
    }
    expect(moved, 1);
    final result = evaluateForForecast(Parameters.fromJson(json));
    final forecasts = result.vaccineGroupForecasts['RSV'];
    expect(forecasts, hasLength(1));
    expect(forecasts!.single.status, SeriesStatus.notComplete);
    expect(
      forecasts.single.contributingSeries.single.series.seriesName,
      'RSV 75 years+ 1-dose series',
    );
  });

  test('a child who started a series and aged out of it is told so, and '
      'the doses keep their evaluations', () {
    // CDC healthy case 2013-0337 (born 2025-10-09, two Hib doses) assessed
    // at age 7. Every Hib series is Aged Out; three hold valid doses, none
    // is complete or in-process, and Table 8-3's fifth rule gives the group
    // to its default series, which SELECTB-7 defines on a relevant series.
    // The rule had looked among scorable series only and found none.
    final result = evaluateForForecast(_assessedOn('2013-0337', '2032-11-09'));
    final forecasts = result.vaccineGroupForecasts['Hib'];
    expect(forecasts, hasLength(1));
    expect(forecasts!.single.status, SeriesStatus.agedOut);
    final evaluations = _evaluations(buildImmdsResponse(result));
    final hib = [
      for (final e in evaluations)
        if (e.series!.valueString!.startsWith('Hib'))
          e.doseStatus.coding!.first.code!.valueString,
    ];
    expect(hib, ['valid', 'valid']);
    expect(
      forecasts.single.contributingSeries.single.series.seriesName,
      'Hib start at 2 months 4-dose series',
    );
  });

  test('a forecast blended from a complete series and one that needs a dose '
      'describes the dose that is needed', () {
    // CDC healthy case 2013-0594 (born 2010-03-04, three infant PCV doses)
    // assessed at 51. "Pneumococcal 4-dose series" and "Pneumococcal 50+
    // 1-dose PCV series" are both best standard series (their series groups
    // are not equivalent), and Table 9-4 makes the forecast Not Complete
    // from the second. The reason and dose number had come from the first:
    // "Patient series is complete", and no dose number.
    final result = evaluateForForecast(_assessedOn('2013-0594', '2061-03-05'));
    final forecast = result.vaccineGroupForecasts['Pneumococcal']!.single;
    expect(forecast.contributingSeries, hasLength(2));
    expect(forecast.status, SeriesStatus.notComplete);
    expect(forecast.earliestDate, isNotNull);
    expect(
      forecast.forecastReason,
      isNot(ForecastReason.patientSeriesIsComplete),
    );
    expect(forecast.doseNumber, isNotNull);
  });

  test('an aged-out child is not judged by a series they are too young to '
      'start', () {
    // CDC case 2023-UC-0050: a 19-month-old given nirsevimab. No RSV series
    // is best; "RSV 75 years+ 1-dose series" has a minimum age to start of
    // 75 years and must not speak for the child.
    final result = evaluateForForecast(_case('2023-UC-0050'));
    expect(result.bestPatientSeries['RSV'], isEmpty);
    final names = {
      for (final e in _evaluations(buildImmdsResponse(result)))
        e.series!.valueString!,
    };
    expect(names, {'RSV 1-dose series', 'RSV risk under 20 months series'});
  });
}

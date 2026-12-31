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
    // by its letter drops the routine series for the risk one and the
    // patient would read only Not Recommended
    // (cicada_generator/results/dismissed_risk_census.tsv). The engine's one
    // departure from the table keeps the routine series; the pregnant
    // series is still a best patient series (rule 2) with its own forecast.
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
    final forecasts = {
      for (final f in result.vaccineGroupForecasts['RSV']!)
        f.contributingSeries.single.series.seriesName: f.status,
    };
    expect(
      forecasts['RSV risk pregnant 1-dose series'],
      SeriesStatus.notRecommended,
    );
    expect(forecasts['RSV 75 years+ 1-dose series'], SeriesStatus.notComplete);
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

  test('each best patient series has its own forecast: a finished childhood '
      'series and the adult dose that is due', () {
    // CDC healthy case 2013-0594 (born 2010-03-04, three infant PCV doses)
    // assessed at 51. "Pneumococcal 4-dose series" (Complete) and
    // "Pneumococcal 50+ 1-dose PCV series" (Not Complete) are both best
    // patient series; their series groups are not equivalent. DEFFORECAST-012
    // and -016 give each its own vaccine group forecast. They had been
    // blended into one, which read Not Complete with the reason "Patient
    // series is complete" and no dose number.
    final result = evaluateForForecast(_assessedOn('2013-0594', '2061-03-05'));
    final forecasts = {
      for (final f in result.vaccineGroupForecasts['Pneumococcal']!)
        f.contributingSeries.single.series.seriesName: f,
    };
    expect(forecasts.keys, {
      'Pneumococcal 4-dose series',
      'Pneumococcal 50+ 1-dose PCV series',
    });
    final child = forecasts['Pneumococcal 4-dose series']!;
    expect(child.status, SeriesStatus.complete);
    expect(child.forecastReason, ForecastReason.patientSeriesIsComplete);
    expect(child.earliestDate, isNull);
    final adult = forecasts['Pneumococcal 50+ 1-dose PCV series']!;
    expect(adult.status, SeriesStatus.notComplete);
    expect(adult.doseNumber, 1);
    expect(adult.earliestDate, isNotNull);
    expect(adult.forecastReason, isNull);
  });

  test("an adult's valid childhood dose keeps its evaluation", () {
    // CDC healthy case 2013-0579 (born 2026-08-05, two infant PCV doses)
    // assessed at 51. The childhood series is Aged Out and is still a best
    // patient series (Table 8-14 rule 3), so dose 1 is reported valid from
    // it; the 50+ series reads both doses too young (section 4.4: "a status
    // ... per dose per relevant patient series"). Until 2026-12-30 an Aged
    // Out series was dropped before the table and only "too young" went out.
    final result = evaluateForForecast(_assessedOn('2013-0579', '2077-09-01'));
    final rows = {
      for (final e in _evaluations(buildImmdsResponse(result)))
        if (e.series!.valueString!.startsWith('Pneumococcal'))
          [
            e.immunizationEvent.reference!.valueString!.split('_').last,
            e.series!.valueString,
            e.doseStatus.coding!.first.code!.valueString,
          ].join(' '),
    };
    expect(rows, {
      'dose1 Pneumococcal 4-dose series valid',
      'dose2 Pneumococcal 4-dose series notvalid',
      'dose1 Pneumococcal 50+ 1-dose PCV series notvalid',
      'dose2 Pneumococcal 50+ 1-dose PCV series notvalid',
    });
    final statuses = {
      for (final f in result.vaccineGroupForecasts['Pneumococcal']!)
        f.contributingSeries.single.series.seriesName: f.status,
    };
    expect(statuses, {
      'Pneumococcal 4-dose series': SeriesStatus.agedOut,
      'Pneumococcal 50+ 1-dose PCV series': SeriesStatus.notComplete,
    });
  });

  test('every best patient series reports, an adult series for a toddler '
      'included', () {
    // CDC case 2023-UC-0050: a 19-month-old given nirsevimab. All three RSV
    // series groups have a best patient series (the two routine ones do not
    // lose their place to an Aged Out risk series, the engine's one
    // departure from Table 8-14). CDC's "Vaccine Recommendation Category
    // Determination" (supporting data 4.66, read 2026-12-30) says the best
    // patient series include the adult series for a child and leaves
    // showing it to the implementer.
    final result = evaluateForForecast(_case('2023-UC-0050'));
    final names = {
      for (final e in _evaluations(buildImmdsResponse(result)))
        e.series!.valueString!,
    };
    expect(names, {
      'RSV 1-dose series',
      'RSV risk under 20 months series',
      'RSV 75 years+ 1-dose series',
    });
  });
}

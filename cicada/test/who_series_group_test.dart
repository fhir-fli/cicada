// WHO mode: schedules that are alternatives of one another are one series
// group, so a patient gets one forecast and a finished alternative is
// finished. CDC's data does the same: its rotavirus 2-dose and 3-dose series
// are both series group 1. DEFFORECAST-017: "A series group may contain only
// one best patient series."
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

ForecastResult _who(
  String born,
  String assessed,
  List<(String, String)> given,
) {
  return evaluateForForecast(
    Parameters.fromJson({
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': assessed},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': 'p',
            'gender': 'female',
            'birthDate': born,
          },
        },
        for (final (i, (cvx, date)) in given.indexed)
          {
            'name': 'immunization',
            'resource': {
              'resourceType': 'Immunization',
              'id': 'd${i + 1}',
              'status': 'completed',
              'vaccineCode': {
                'coding': [
                  {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
                ],
              },
              'patient': {'reference': 'Patient/p'},
              'occurrenceDateTime': date,
            },
          },
      ],
    }),
    mode: ForecastMode.who,
  );
}

Map<String?, SeriesStatus> _forecasts(ForecastResult r, String group) => {
  for (final f in r.vaccineGroupForecasts[group]!)
    f.contributingSeries.single.series.seriesName: f.status,
};

void main() {
  test('a child who finished the 3+0 pneumococcal schedule is not due a dose '
      'of the 2+1 schedule', () {
    final r = _who('2025-01-01', '2026-06-01', [
      ('133', '2025-02-19'),
      ('133', '2025-03-19'),
      ('133', '2025-04-16'),
    ]);
    expect(_forecasts(r, 'PCV'), {
      'WHO Pneumococcal 3+0 series': SeriesStatus.complete,
    });
  });

  test('an unvaccinated infant has one pneumococcal and one rotavirus '
      'forecast, from the default schedule', () {
    final r = _who('2026-04-01', '2026-06-01', []);
    expect(_forecasts(r, 'PCV'), {
      'WHO Pneumococcal 2+1 series': SeriesStatus.notComplete,
    });
    expect(_forecasts(r, 'Rotavirus'), {
      'WHO Rotavirus 2-dose series (RV1)': SeriesStatus.notComplete,
    });
  });

  test('a child who finished RV5 is not due RV1, and one who finished RV1 is '
      'not due RV5', () {
    final rv5 = _who('2026-01-01', '2026-06-01', [
      ('116', '2026-02-19'),
      ('116', '2026-03-19'),
      ('116', '2026-04-16'),
    ]);
    expect(_forecasts(rv5, 'Rotavirus'), {
      'WHO Rotavirus 3-dose series (RV5)': SeriesStatus.complete,
    });
    final rv1 = _who('2026-01-01', '2026-06-01', [
      ('119', '2026-02-19'),
      ('119', '2026-03-19'),
    ]);
    expect(_forecasts(rv1, 'Rotavirus'), {
      'WHO Rotavirus 2-dose series (RV1)': SeriesStatus.complete,
    });
  });

  group('HPV: the 1-dose series to age 20 and the 2-dose series from 21', () {
    test('a 10-year-old is due the 1-dose series', () {
      expect(_forecasts(_who('2016-01-01', '2026-06-01', []), 'HPV'), {
        'WHO HPV 1-dose series': SeriesStatus.notComplete,
      });
    });
    test('an unvaccinated 25-year-old is due the 2-dose series', () {
      expect(_forecasts(_who('2001-01-01', '2026-06-01', []), 'HPV'), {
        'WHO HPV 2-dose series (>=21y)': SeriesStatus.notComplete,
      });
    });
    test('a 25-year-old vaccinated at 10 is complete', () {
      final r = _who('2001-01-01', '2026-06-01', [('165', '2011-06-01')]);
      expect(_forecasts(r, 'HPV'), {
        'WHO HPV 1-dose series': SeriesStatus.complete,
      });
    });
    test('a 25-year-old with one dose at 24 is due the second', () {
      final r = _who('2001-01-01', '2026-06-01', [('165', '2025-12-01')]);
      expect(_forecasts(r, 'HPV'), {
        'WHO HPV 2-dose series (>=21y)': SeriesStatus.notComplete,
      });
    });
  });
}

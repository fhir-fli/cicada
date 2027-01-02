// FORECASTRECVAC-1 (logic specification 4.6, Table 7-13, read 2027-01-01 in
// logic-spec-acip-rec-4.6.txt): a vaccine is recommended only when "There is
// no vaccine contraindication involving the vaccine type that is used for the
// series dose vaccine", and only inside its begin and end age.
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

ForecastResult _evaluate(
  String born,
  String assessed, {
  String? observation,
  ForecastMode mode = ForecastMode.cdc,
}) => evaluateForForecast(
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
      if (observation != null)
        {
          'name': 'condition',
          'resource': {
            'resourceType': 'Condition',
            'id': 'c',
            'code': {
              'coding': [
                {
                  'system':
                      'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/'
                      'cdsi-observation-codes',
                  'code': observation,
                },
              ],
            },
            'subject': {'reference': 'Patient/p'},
          },
        },
    ],
  }),
  mode: mode,
);

VaccineGroupForecast _forecast(
  String group,
  String born,
  String assessed, {
  String? observation,
}) => _evaluate(born, assessed, observation: observation)
    .vaccineGroupForecasts[group]!
    .firstWhere((f) => f.status == SeriesStatus.notComplete);

void main() {
  // CDC: diphtheria toxoid allergy (117) rules out the CRM197 conjugates.
  test('a contraindicated vaccine is not recommended', () {
    final healthy = _forecast('Pneumococcal', '2026-01-01', '2026-03-10');
    expect(healthy.forecastCvxCodes, isNotEmpty);
    final allergic = _forecast(
      'Pneumococcal',
      '2026-01-01',
      '2026-03-10',
      observation: '117',
    );
    expect(allergic.contraindicatedCvxCodes, isNotEmpty);
    expect(
      allergic.forecastCvxCodes.toSet().intersection(
        allergic.contraindicatedCvxCodes.toSet(),
      ),
      isEmpty,
    );
  });

  // WHO mode: rotavirus and polio vaccines have begin ages; the injected polio
  // vaccine begins at 6 weeks and dose 3 is due at 14 weeks.
  test('every recommended vaccine is in its age range on a forecast date', () {
    addTearDown(() => setForecastMode(ForecastMode.cdc));
    var checked = 0;
    for (final mode in ForecastMode.values) {
      for (final (born, assessed) in [
        ('2026-01-01', '2026-03-10'),
        ('2015-01-01', '2026-03-10'),
        ('1990-01-01', '2026-03-10'),
        ('1950-01-01', '2026-03-10'),
      ]) {
        final r = _evaluate(born, assessed, mode: mode);
        for (final s in r.bestPatientSeries.values.expand((l) => l)) {
          for (final v in s.recommendedVaccines) {
            final begin = r.patient.birthdate.changeNullable(
              v.beginAge,
              false,
            )!;
            final end = r.patient.birthdate.changeNullable(v.endAge, true)!;
            expect(
              [
                s.candidateEarliestDate,
                s.adjustedRecommendedDate,
              ].any((d) => d != null && d >= begin && d < end),
              isTrue,
              reason: '${s.series.seriesName} CVX ${v.cvx} $born',
            );
            checked++;
          }
        }
      }
    }
    expect(checked, greaterThan(50));
  });
}

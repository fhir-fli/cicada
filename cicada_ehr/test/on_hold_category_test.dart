import 'package:cicada/cicada.dart';
import 'package:cicada_ehr/cicada_ehr.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-28: with HIV recorded and no CD4 result, MMR is
/// "Needed, on hold: confirm CD4", and "should appear as an urgent task".
void main() {
  test('a dose on hold for CD4 is On Hold, not Upcoming', () {
    final r = evaluateForForecast(
      Parameters.fromJson(<String, dynamic>{
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-03-01'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '2020-01-01',
              'gender': 'female',
            },
          },
          {
            'name': 'condition',
            'resource': {
              'resourceType': 'Condition',
              'id': 'h',
              'code': {
                'coding': [
                  {
                    'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
                    'code': '186',
                  },
                ],
              },
              'subject': {'reference': 'Patient/1'},
              'onsetDateTime': '2020-06-01',
            },
          },
        ],
      }),
    );
    final mmr = r.vaccineGroupForecasts['MMR']!.single;
    final category = categorize(mmr, VaxDate(2026, 3, 1));
    expect(category, ForecastCategory.onHold);
    expect(category.isActionable, isFalse);
  });
}

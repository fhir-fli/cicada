import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// CDSi 245 "American Indian or Alaskan Native" is read from the Patient's
/// US Core race extension. It is used once: the RSV risk under-20-months
/// series, a nirsevimab dose for at-risk children in their second season.
/// CDC's own code for it, SNOMED 413490006, is retired with no successor,
/// and US Core puts race on the Patient, so without this no real chart
/// reached it. Grey, 2026-12-13: race is acceptable here only because it
/// adds a dose.
const _race = 'http://hl7.org/fhir/us/core/StructureDefinition/us-core-race';
const _cdcrec = 'urn:oid:2.16.840.1.113883.6.238';

Parameters _patient(String birthDate, List<(String, String)> race) =>
    Parameters.fromJson(<String, dynamic>{
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': 'race-test',
            'birthDate': birthDate,
            if (race.isNotEmpty)
              'extension': [
                {
                  'url': _race,
                  'extension': [
                    for (final (part, code) in race)
                      {
                        'url': part,
                        'valueCoding': {'system': _cdcrec, 'code': code},
                      },
                    {'url': 'text', 'valueString': 'as recorded'},
                  ],
                },
              ],
          },
        },
      ],
    });

List<VaccineGroupForecast> _rsv(Parameters p) =>
    evaluateForForecast(p).vaccineGroupForecasts['RSV'] ??
    <VaccineGroupForecast>[];

bool _riskDoseDue(Parameters p) =>
    _rsv(p)
        .any((f) => f.isRiskForecast && f.status == SeriesStatus.notComplete);

void main() {
  // Ten months old on 2026-10-15: past the routine first-season dose
  // (under 8 months), inside the risk series (under 20 months).
  const tenMonths = '2025-12-15';

  test('American Indian or Alaska Native (OMB category) gets the dose', () {
    expect(
      _riskDoseDue(_patient(tenMonths, [('ombCategory', '1002-5')])),
      isTrue,
    );
  });

  // US Core sets no constraint requiring the OMB category when a detailed
  // code is sent; Shoshone (1586-7) is the detailed code in US Core's own
  // Patient-example.json.
  test('a detailed tribe code alone gets the dose', () {
    expect(_riskDoseDue(_patient(tenMonths, [('detailed', '1586-7')])), isTrue);
  });

  test('another race category does not', () {
    expect(
      _riskDoseDue(_patient(tenMonths, [('ombCategory', '2028-9')])),
      isFalse,
    );
  });

  test('no race recorded does not', () {
    expect(_riskDoseDue(_patient(tenMonths, const [])), isFalse);
  });
}

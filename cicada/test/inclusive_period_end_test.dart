import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// R4 Period.end, read 2026-12-27 in hl7.fhir.r4.core#4.0.1
/// StructureDefinition-Period.json, verbatim: "The high value includes any
/// matching date/time. i.e. 2012-02-03T10:00:00 is in a period that has an
/// end value of 2012-02-03." Until 2026-12-27 the engine read a sender's
/// Period.end as the first day after the period, so a record ending on the
/// assessment date no longer counted on it.
Map<String, dynamic> _case(String end) => {
  'resourceType': 'Parameters',
  'parameter': [
    {'name': 'assessmentDate', 'valueDate': '2015-06-19'},
    {
      'name': 'patient',
      'resource': {
        'resourceType': 'Patient',
        'id': 'p',
        'gender': 'female',
        'birthDate': '1977-06-19',
      },
    },
    {
      'name': 'observation',
      'resource': {
        'resourceType': 'Observation',
        'id': 'o',
        'status': 'final',
        'code': {
          'coding': [
            {
              'system': 'http://snomed.info/sct',
              'code': '77386006',
              'display': 'Patient currently pregnant',
            },
          ],
        },
        'subject': {'reference': 'Patient/p'},
        'effectivePeriod': {'start': '2015-05-01', 'end': end},
      },
    },
  ],
};

List<String> _contraindicatedInfluenza(Map<String, dynamic> input) {
  final out = forecastFromParameters(Parameters.fromJson(input));
  for (final p in out.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is! ImmunizationRecommendation) continue;
    for (final rec in r.recommendation) {
      if (rec.targetDisease?.text?.valueString != 'Influenza') continue;
      return [
        for (final c in rec.contraindicatedVaccineCode ?? <CodeableConcept>[])
          for (final coding in c.coding ?? <Coding>[]) coding.code.toString(),
      ];
    }
  }
  return const [];
}

void main() {
  group('an observation period', () {
    VaxObservation ending(String end) => VaxObservation(
      observationCode: '007',
      period: Period.fromJson({'start': '2026-12-20', 'end': end}),
    );

    test('holds on its end date', () {
      expect(ending('2026-12-27').isCurrentOn(VaxDate(2026, 12, 27)), isTrue);
    });

    test('has ended the day after', () {
      expect(ending('2026-12-27').isCurrentOn(VaxDate(2026, 12, 28)), isFalse);
    });

    test('an end with a time holds all of its date', () {
      expect(
        ending('2026-12-27T00:00:00Z').isCurrentOn(VaxDate(2026, 12, 27)),
        isTrue,
      );
    });
  });

  // CVX 111 and 333 are the live intranasal influenza vaccines CDSi lists
  // under the pregnancy contraindication (Table 7-6).
  test('a pregnancy record ending on the assessment date contraindicates '
      'LAIV', () {
    expect(
      _contraindicatedInfluenza(_case('2015-06-19')),
      containsAll(['111', '333']),
    );
  });

  test('one ending the day before does not', () {
    expect(_contraindicatedInfluenza(_case('2015-06-18')), isEmpty);
  });
}

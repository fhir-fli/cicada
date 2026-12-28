import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// CDC's own waiting periods, from the contraindication text of each CDSi
/// observation in schedule supporting data 4.66 (for example 125 Tetanus IG:
/// "Do not vaccinate if the patient has had Tetanus IG administered in the
/// previous 3 months."; 168 Chemotherapy: "including 14 days before the start
/// of therapy and 3 months after the completion of therapy."). OpenEvidence
/// 2026-12-27 (oe_answers/condition-end-date-2026-12-27.md): a state with a
/// waiting period "Starts the waiting period; does not clear the condition";
/// an antibody-containing blood product is timed "from the event itself".
/// Until 2026-12-28 none was built: an immune globulin dose recorded with a
/// date blocked MMR for ever, and chemotherapy stopped blocking the day it
/// ended.

const _cdsi =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

Map<String, dynamic> _procedure(String id, String code, String date) => {
  'name': 'procedure',
  'resource': {
    'resourceType': 'Procedure',
    'id': id,
    'status': 'completed',
    'code': {
      'coding': [
        {'system': _cdsi, 'code': code},
      ],
    },
    'subject': {'reference': 'Patient/1'},
    'performedDateTime': date,
  },
};

Map<String, dynamic> _condition(
  String id,
  String code, {
  String? onset,
  String? abatement,
}) => {
  'name': 'condition',
  'resource': {
    'resourceType': 'Condition',
    'id': id,
    'clinicalStatus': {
      'coding': [
        {
          'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'code': abatement == null ? 'active' : 'resolved',
        },
      ],
    },
    'code': {
      'coding': [
        {'system': _cdsi, 'code': code},
      ],
    },
    'subject': {'reference': 'Patient/1'},
    'onsetDateTime': ?onset,
    'abatementDateTime': ?abatement,
  },
};

bool _mmrBlocked(String assessmentDate, List<Map<String, dynamic>> records) {
  final r = evaluateForForecast(
    Parameters.fromJson(<String, dynamic>{
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': assessmentDate},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': '1',
            'birthDate': '2020-01-01',
            'gender': 'female',
          },
        },
        ...records,
      ],
    }),
  );
  return r.agMap['Measles']?.contraindication ?? false;
}

Map<String, dynamic> _medication(
  String type,
  String id,
  String code,
  Map<String, dynamic> effective,
) => {
  'name': 'medication',
  'resource': {
    'resourceType': type,
    'id': id,
    'status': 'completed',
    'medicationCodeableConcept': {
      'coding': [
        {'system': _cdsi, 'code': code},
      ],
    },
    'subject': {'reference': 'Patient/1'},
    ...effective,
  },
};

/// Whether live intranasal influenza vaccine (CVX 111) is contraindicated.
bool _laivBlocked(String assessmentDate, List<Map<String, dynamic>> records) {
  final out = forecastFromParameters(
    Parameters.fromJson(<String, dynamic>{
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': assessmentDate},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': '1',
            'birthDate': '2015-01-01',
            'gender': 'female',
          },
        },
        ...records,
      ],
    }),
  );
  for (final p in out.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is! ImmunizationRecommendation) continue;
    for (final rec in r.recommendation) {
      for (final c in rec.contraindicatedVaccineCode ?? <CodeableConcept>[]) {
        for (final coding in c.coding ?? <Coding>[]) {
          if (coding.code.toString() == '111') return true;
        }
      }
    }
  }
  return false;
}

void main() {
  group('tetanus immune globulin (3 months)', () {
    final ig = [_procedure('ig', '125', '2026-01-10')];

    test('blocks MMR on the day given', () {
      expect(_mmrBlocked('2026-01-10', ig), isTrue);
    });

    test('blocks MMR the day before 3 months have passed', () {
      expect(_mmrBlocked('2026-04-09', ig), isTrue);
    });

    test('no longer blocks MMR once 3 months have passed', () {
      expect(_mmrBlocked('2026-04-10', ig), isFalse);
    });

    test('nor 5 months later', () {
      expect(_mmrBlocked('2026-06-10', ig), isFalse);
    });
  });

  test('tetanus immune globulin recorded as an Immunization (CVX 13) blocks '
      'MMR for 3 months', () {
    final ig = [
      {
        'name': 'immunization',
        'resource': {
          'resourceType': 'Immunization',
          'id': 'ig',
          'status': 'completed',
          'patient': {'reference': 'Patient/1'},
          'vaccineCode': {
            'coding': [
              {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '13'},
            ],
          },
          'occurrenceDateTime': '2026-01-10',
        },
      },
    ];
    expect(_mmrBlocked('2026-02-01', ig), isTrue);
    expect(_mmrBlocked('2026-04-10', ig), isFalse);
  });

  test("an immune globulin's end date does nothing: timed from the day "
      'given', () {
    final ig = [
      _condition('ig', '125', onset: '2025-01-10', abatement: '2026-01-01'),
    ];
    expect(_mmrBlocked('2025-04-09', ig), isTrue);
    expect(_mmrBlocked('2025-04-10', ig), isFalse);
  });

  test('an immune globulin known only by an end date is timed from it', () {
    final ig = [_condition('ig', '125', abatement: '2026-01-01')];
    expect(_mmrBlocked('2026-03-30', ig), isTrue);
    expect(_mmrBlocked('2026-04-01', ig), isFalse);
  });

  test('an active MedicationStatement with one date is still being taken', () {
    final chemo = [
      {
        'name': 'medication',
        'resource': {
          'resourceType': 'MedicationStatement',
          'id': 's',
          'status': 'active',
          'medicationCodeableConcept': {
            'coding': [
              {'system': _cdsi, 'code': '168'},
            ],
          },
          'subject': {'reference': 'Patient/1'},
          'effectiveDateTime': '2026-01-10',
        },
      },
    ];
    expect(_mmrBlocked('2026-06-01', chemo), isTrue);
  });

  group('influenza antivirals (48 hours) and live influenza vaccine', () {
    test('one dose on a day blocks through the second day after', () {
      final dose = [
        _medication('MedicationAdministration', 'a', '033', {
          'effectiveDateTime': '2026-01-10',
        }),
      ];
      expect(_laivBlocked('2026-01-12', dose), isTrue);
      expect(_laivBlocked('2026-01-13', dose), isFalse);
    });

    test('a course with no end is ongoing', () {
      final course = [
        _medication('MedicationStatement', 's', '033', {
          'effectivePeriod': {'start': '2026-01-15'},
        }),
      ];
      expect(_laivBlocked('2026-02-15', course), isTrue);
    });

    test('a course with an end blocks through the second day after it', () {
      final course = [
        _medication('MedicationStatement', 's', '033', {
          'effectivePeriod': {'start': '2026-01-15', 'end': '2026-01-20'},
        }),
      ];
      expect(_laivBlocked('2026-01-22', course), isTrue);
      expect(_laivBlocked('2026-01-23', course), isFalse);
    });
  });

  test('IGIV for Kawasaki disease blocks MMR for 11 months', () {
    final ig = [_procedure('ig', '141', '2026-01-10')];
    expect(_mmrBlocked('2026-12-09', ig), isTrue);
    expect(_mmrBlocked('2026-12-10', ig), isFalse);
  });

  group('chemotherapy (14 days before, 3 months after)', () {
    // The Condition's abatement, 2026-02-01, is the first day off therapy.
    final chemo = [
      _condition('c', '168', onset: '2025-09-01', abatement: '2026-02-01'),
    ];

    test('blocks MMR 2 months after it ends', () {
      expect(_mmrBlocked('2026-04-01', chemo), isTrue);
    });

    test('no longer once 3 months have passed', () {
      expect(_mmrBlocked('2026-05-01', chemo), isFalse);
    });

    test('blocks MMR in the 14 days before it starts', () {
      final planned = [_condition('c', '168', onset: '2026-03-15')];
      expect(_mmrBlocked('2026-03-01', planned), isTrue);
      expect(_mmrBlocked('2026-02-28', planned), isFalse);
    });

    test('with no end it is ongoing', () {
      final ongoing = [_condition('c', '168', onset: '2025-09-01')];
      expect(_mmrBlocked('2027-06-01', ongoing), isTrue);
    });
  });

  test("every waiting period CDC's text gives is read", () {
    expect(waitingPeriods.keys.toSet(), {
      '033',
      '035',
      for (var c = 125; c <= 141; c++) '$c',
      '168',
      // Not in CDC's text: OpenEvidence 2026-12-28 (therapy_wait_hiv_test).
      '158',
      '159',
    });
    expect(waitingPeriods['158'], (
      before: '14 days',
      afterEvent: null,
      afterEnd: '3 months',
    ));
    expect(waitingPeriods['125']?.afterEvent, '3 months');
    expect(waitingPeriods['033']?.afterEnd, '48 hours');
    expect(waitingPeriods['035']?.afterEnd, '72 hours');
    expect(waitingPeriods['168']?.afterEnd, '3 months');
    expect(waitingPeriods['168']?.before, '14 days');
  });
}

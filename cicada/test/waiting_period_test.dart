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
    });
    expect(waitingPeriods['125']?.afterEvent, '3 months');
    expect(waitingPeriods['033']?.afterEvent, '2 days');
    expect(waitingPeriods['168']?.afterEnd, '3 months');
    expect(waitingPeriods['168']?.before, '14 days');
  });
}

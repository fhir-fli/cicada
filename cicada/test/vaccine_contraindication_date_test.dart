import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// Logic specification for ACIP Recommendations 4.6, Table 7-6, read
/// 2026-12-27 in logic-spec-acip-rec-4.6.txt (page 76), verbatim: "Does the
/// vaccine contraindication describe any active patient observations?" and
/// "Is the contraindication begin age date ≤ assessment date < contraindication
/// end age date?". Table 7-4 (page 74) gives the assessment date the assumed
/// value "current date" only when it is empty. Until 2026-12-27 the check
/// used today whatever the assessment date, so a pregnancy recorded with a
/// date long past did not contraindicate LAIV on a 2015 assessment.
///
/// The patient is CDC's 2016-UC-0029 (a woman born 1977-06-19, pregnant,
/// assessed 2015-06-19), whose pregnancy CDC sends with no date.
Map<String, dynamic> _case({String? onset}) => {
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
      'name': 'condition',
      'resource': {
        'resourceType': 'Condition',
        'id': 'c',
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'active',
            },
          ],
        },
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
        'onsetDateTime': ?onset,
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
  // CVX 111 and 333 are the live intranasal influenza vaccines CDSi lists
  // under the pregnancy contraindication.
  test('an undated pregnancy contraindicates LAIV', () {
    expect(_contraindicatedInfluenza(_case()), containsAll(['111', '333']));
  });

  test('a pregnancy dated 7 weeks before the assessment date does too', () {
    expect(
      _contraindicatedInfluenza(_case(onset: '2015-05-01')),
      containsAll(['111', '333']),
    );
  });

  test('a pregnancy dated on the assessment date does too', () {
    expect(
      _contraindicatedInfluenza(_case(onset: '2015-06-19')),
      containsAll(['111', '333']),
    );
  });

  test('a pregnancy that ended before the assessment date does not', () {
    // 42 weeks 6 days after 2014-01-01 is 2014-10-28.
    expect(_contraindicatedInfluenza(_case(onset: '2014-01-01')), isEmpty);
  });
}

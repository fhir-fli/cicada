// Influenza and COVID-19 allergy records by vaccine type. OpenEvidence
// 2026-12-26 (cicada_generator/lib/crosswalk/oe_answers/
// previous-dose-influenza-covid-2026-12-26.md), from CDC's 2026-27 influenza
// Table 3 and ACIP's adult schedule: a severe reaction to one type blocks
// that type (and, for influenza, egg-based IIV and LAIV); the other types
// are a precaution. Only an unknown type blocks the whole vaccine group.
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

const _cvx = 'http://hl7.org/fhir/sid/cvx';
const _sct = 'http://snomed.info/sct';

Parameters _request(List<String> cvxCodes) =>
    Parameters.fromJson(<String, dynamic>{
      'resourceType': 'Parameters',
      'parameter': [
        {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
        {
          'name': 'patient',
          'resource': {
            'resourceType': 'Patient',
            'id': 'p1',
            'birthDate':
                '1970-03-01', // 56: old enough for mRNA influenza (CVX 338)
          },
        },
        for (final (i, cvx) in cvxCodes.indexed)
          {
            'name': 'allergy',
            'resource': {
              'resourceType': 'AllergyIntolerance',
              'id': 'a$i',
              'patient': {'reference': 'Patient/p1'},
              'code': {
                'coding': [
                  {'system': _cvx, 'code': cvx},
                ],
              },
              'reaction': [
                {
                  'manifestation': [
                    {
                      'coding': [
                        {'system': _sct, 'code': '39579001'},
                      ],
                    },
                  ],
                  'severity': 'severe',
                },
              ],
            },
          },
      ],
    });

({ForecastResult result, List<String> notes, String json}) _run(
  List<String> cvxCodes,
) {
  final result = evaluateForForecast(_request(cvxCodes));
  final response = buildImmdsResponse(result);
  final notes = <String>[];
  for (final p in response.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is OperationOutcome) {
      for (final i in r.issue) {
        final code = i.details?.coding?.firstOrNull?.code?.valueString;
        if (code != null) notes.add(code);
      }
    }
  }
  return (result: result, notes: notes, json: response.toJson().toString());
}

Set<String> _blocked(ForecastResult r, String group) => {
  for (final f
      in r.vaccineGroupForecasts[group] ?? const <VaccineGroupForecast>[])
    ...f.contraindicatedCvxCodes,
};

bool _wholeGroup(ForecastResult r, String group) =>
    (r.vaccineGroupForecasts[group] ?? const <VaccineGroupForecast>[]).any(
      (f) => f.status == SeriesStatus.contraindicated,
    );

void main() {
  setUp(() => setForecastMode(ForecastMode.cdc));

  group('influenza', () {
    test('Flublok: recombinant and egg-based blocked, cell-culture a '
        'precaution, not every influenza vaccine', () {
      final r = _run(['185']);
      expect(_wholeGroup(r.result, 'Influenza'), isFalse);
      // 194's list corrected in the generator: 155 (RIV3), 141 and 168.
      expect(
        _blocked(r.result, 'Influenza'),
        containsAll(<String>['111', '135', '140', '141', '155', '168', '333']),
      );
      expect(_blocked(r.result, 'Influenza'), isNot(contains('320')));
      expect(r.notes, contains('influenza-type-precaution'));
      expect(
        r.json,
        contains(
          'cell-culture (ccIIV), mRNA influenza vaccine is a precaution',
        ),
      );
    });

    test('Flucelvax: cell-culture and egg-based blocked, recombinant a '
        'precaution', () {
      final r = _run(['320']);
      expect(_wholeGroup(r.result, 'Influenza'), isFalse);
      expect(_blocked(r.result, 'Influenza'), contains('320'));
      expect(_blocked(r.result, 'Influenza'), isNot(contains('155')));
      expect(
        r.json,
        contains('recombinant (RIV), mRNA influenza vaccine is a precaution'),
      );
    });

    test("CDC's own egg-based code blocks egg-based only", () {
      final r = _run(['150']);
      expect(_wholeGroup(r.result, 'Influenza'), isFalse);
      expect(_blocked(r.result, 'Influenza'), contains('140'));
      expect(
        r.json,
        contains(
          'cell-culture (ccIIV), recombinant (RIV), mRNA influenza vaccine',
        ),
      );
    });

    test('cell-culture and recombinant together leave only mRNA to caution '
        '(review 2026-12-26: 338 is blocked by none of 192-194)', () {
      final r = _run(['320', '185']);
      expect(
        r.json,
        contains(
          'cell-culture (ccIIV) and recombinant (RIV) influenza vaccine. '
          'mRNA influenza vaccine is a precaution',
        ),
      );
      expect(
        _blocked(r.result, 'Influenza'),
        containsAll(<String>['155', '320', '140']),
      );
    });

    test('an unknown type blocks every influenza vaccine', () {
      for (final unknown in ['88', '338']) {
        final r = _run([unknown]);
        expect(_wholeGroup(r.result, 'Influenza'), isTrue, reason: unknown);
        expect(r.notes, isNot(contains('influenza-type-precaution')));
      }
    });
  });

  group('influenza, review 2026-12-26', () {
    test('085 with 192: every vaccine blocked, so no precaution', () {
      final r = _run(['88', '150']);
      expect(_wholeGroup(r.result, 'Influenza'), isTrue);
      expect(r.notes, isNot(contains('influenza-type-precaution')));
    });

    test('egg-based and cell-culture: recombinant and mRNA left', () {
      final r = _run(['150', '320']);
      expect(
        r.json,
        contains(
          'egg-based IIV or LAIV and cell-culture (ccIIV) influenza vaccine. '
          'recombinant (RIV), mRNA influenza vaccine is a precaution',
        ),
      );
    });
  });

  test('a child after an egg-based reaction: no mRNA in the note (CVX 338 '
      'begins at 50 years)', () {
    final params = _request(['150']).toJson();
    (((params['parameter'] as List)[1] as Map)['resource']
            as Map)['birthDate'] =
        '2020-03-01';
    final response = buildImmdsResponse(
      evaluateForForecast(Parameters.fromJson(params)),
    ).toJson().toString();
    expect(
      response,
      contains(
        'egg-based IIV or LAIV influenza vaccine. cell-culture (ccIIV), '
        'recombinant (RIV) influenza vaccine is a precaution',
      ),
    );
  });

  group('COVID-19', () {
    test('Novavax blocks Novavax, not mRNA vaccines', () {
      final r = _run(['313']);
      expect(_wholeGroup(r.result, 'COVID-19'), isFalse);
      expect(_blocked(r.result, 'COVID-19'), contains('313'));
      expect(_blocked(r.result, 'COVID-19'), isNot(contains('309')));
    });

    test("CDC's Pfizer 208 blocks mRNA vaccines, not Novavax", () {
      final r = _run(['208']);
      expect(_wholeGroup(r.result, 'COVID-19'), isFalse);
      expect(_blocked(r.result, 'COVID-19'), contains('309'));
      expect(_blocked(r.result, 'COVID-19'), isNot(contains('313')));
    });

    test('an unspecified product blocks every COVID-19 vaccine', () {
      for (final unknown in ['213', '500']) {
        expect(
          _wholeGroup(_run([unknown]).result, 'COVID-19'),
          isTrue,
          reason: unknown,
        );
      }
    });

    test('Janssen named only as the reaction substance: the note', () {
      final params = _request(['212']).toJson();
      final allergy =
          ((params['parameter'] as List).last as Map)['resource'] as Map;
      final reaction = (allergy['reaction'] as List).single as Map;
      reaction['substance'] = allergy['code'];
      allergy['code'] = {
        'coding': [
          // Vaccines allergy (disorder).
          {'system': _sct, 'code': '294640001'},
        ],
      };
      final response = buildImmdsResponse(
        evaluateForForecast(Parameters.fromJson(params)),
      ).toJson().toString();
      expect(response, contains('covid-allergist-review'));
    });

    test('Janssen with only contact dermatitis: no note', () {
      final params = _request(['212']).toJson();
      final allergy =
          ((params['parameter'] as List).last as Map)['resource'] as Map;
      ((allergy['reaction'] as List).single as Map)['manifestation'] = [
        {
          'coding': [
            {'system': _sct, 'code': '40275004'},
          ],
        },
      ];
      final response = buildImmdsResponse(
        evaluateForForecast(Parameters.fromJson(params)),
      ).toJson().toString();
      expect(response, isNot(contains('covid-allergist-review')));
    });

    test('Janssen beside an unspecified product: 122 blocks all, no note', () {
      final r = _run(['213', '212']);
      expect(_wholeGroup(r.result, 'COVID-19'), isTrue);
      expect(r.notes, isNot(contains('covid-allergist-review')));
    });

    test('two records with no words read apart by their codes', () {
      // The sentence reaches HL7 version 2 replies, which carry no expression.
      final r = _run(['210', '212']);
      expect(r.json, contains('(the allergy record "CVX 210")'));
      expect(r.json, contains('(the allergy record "CVX 212")'));
    });

    test('a record coded only with a CDC code is named by it', () {
      // HL7 version 2 senders code contraindications with CDC's VXC codes.
      final r = evaluateForForecast(
        Parameters.fromJson({
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '2025-06-01',
              },
            },
            {
              'name': 'allergy',
              'resource': {
                'resourceType': 'AllergyIntolerance',
                'id': 'a0',
                'patient': {'reference': 'Patient/p1'},
                'code': {
                  'coding': [
                    {
                      'system':
                          'https://phinvads.cdc.gov/vads/ViewCodeSystem'
                          '.action?id=2.16.840.1.114222.4.5.274',
                      'code': 'VXC18',
                    },
                  ],
                },
                // A reaction the rules do not class: an allergy to verify,
                // whose note names the record.
                'reaction': [
                  {
                    'manifestation': [
                      {
                        'coding': [
                          {'system': 'urn:example:local', 'code': 'R1'},
                        ],
                      },
                    ],
                  },
                ],
              },
            },
          ],
        }),
      );
      final json = buildImmdsResponse(r).toJson().toString();
      expect(json, contains('"CDC VXC18"'));
      expect(json, isNot(contains('"https://phinvads')));
    });

    test('Janssen: nothing blocked, an allergist-review note', () {
      final r = _run(['212']);
      expect(_wholeGroup(r.result, 'COVID-19'), isFalse);
      expect(_blocked(r.result, 'COVID-19'), isEmpty);
      expect(r.notes, contains('covid-allergist-review'));
      // The note names the record in its expression.
      expect(r.json, contains("ofType(AllergyIntolerance).where(id='a0')"));
    });
  });
}

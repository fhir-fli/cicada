import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-28 (cicada_generator/lib/crosswalk/oe_answers/
/// therapy-wait-hiv-mmr-2026-12-28.md). Immunosuppressive therapy (158), drug
/// unknown, and radiation therapy (159): "3 months" after; "Days 1-14 before
/// the start: block"; "Days 15-28 before the start: show a caution"; for
/// immunosuppressive therapy, "From 3 to 6 months, add a note: 'If this was
/// an anti-B-cell drug, wait at least 6 months.'" HIV with no CD4 result:
/// MMR "needed, on hold: confirm CD4", shown as "not recommended until
/// confirmed" when the engine has only due or not; varicella "apply the same
/// hold".

const _cdsi =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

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

ForecastResult _forecast(
  String assessmentDate,
  List<Map<String, dynamic>> records, {
  String birthDate = '2020-01-01',
}) => evaluateForForecast(
  Parameters.fromJson(<String, dynamic>{
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': assessmentDate},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': '1',
          'birthDate': birthDate,
          'gender': 'female',
        },
      },
      ...records,
    ],
  }),
);

bool _blocked(ForecastResult r, String antigen) =>
    r.agMap[antigen]?.contraindication ?? false;

Set<String> _notes(ForecastResult r) =>
    r.patient.clinicalNotes.map((n) => n.code).toSet();

void main() {
  for (final code in ['158', '159']) {
    group('therapy $code', () {
      // Abatement 2026-01-01: the last day on therapy is 2025-12-31.
      final ended = [
        _condition('t', code, onset: '2025-06-01', abatement: '2026-01-01'),
      ];

      test('blocks MMR until 3 months after it ends', () {
        expect(_blocked(_forecast('2026-03-30', ended), 'Measles'), isTrue);
        expect(_blocked(_forecast('2026-03-31', ended), 'Measles'), isFalse);
      });

      test('blocks MMR in the 14 days before it starts, with a caution in '
          'the 2 weeks before that', () {
        final planned = [_condition('t', code, onset: '2026-03-15')];
        expect(_blocked(_forecast('2026-03-01', planned), 'Measles'), isTrue);
        final early = _forecast('2026-02-20', planned);
        expect(_blocked(early, 'Measles'), isFalse);
        expect(_notes(early), contains('therapy-starting-soon'));
        expect(
          _notes(_forecast('2026-02-10', planned)),
          isNot(contains('therapy-starting-soon')),
        );
      });
    });
  }

  test('3 to 6 months after immunosuppressive therapy: the anti-B-cell '
      'note', () {
    final ended = [
      _condition('t', '158', onset: '2025-06-01', abatement: '2026-01-01'),
    ];
    expect(
      _notes(_forecast('2026-05-01', ended)),
      contains('anti-b-cell-wait'),
    );
    expect(
      _notes(_forecast('2026-07-01', ended)),
      isNot(contains('anti-b-cell-wait')),
    );
  });

  group('HIV infection with no CD4 result', () {
    final hiv = [_condition('h', '186', onset: '2020-06-01')];

    test('holds MMR and varicella, with a note', () {
      final r = _forecast('2026-03-01', hiv);
      for (final antigen in ['Measles', 'Mumps', 'Rubella', 'Varicella']) {
        expect(_blocked(r, antigen), isTrue, reason: antigen);
      }
      expect(_notes(r), contains('hiv-cd4-unconfirmed'));
    });

    test('not when the record says not severely immunocompromised', () {
      final r = _forecast('2026-03-01', [
        ...hiv,
        _condition('s', '155', onset: '2025-06-01'),
      ]);
      expect(_blocked(r, 'Measles'), isFalse);
      expect(_notes(r), isNot(contains('hiv-cd4-unconfirmed')));
    });

    test('nothing without HIV', () {
      final r = _forecast('2026-03-01', const []);
      expect(_blocked(r, 'Measles'), isFalse);
      expect(_notes(r), isNot(contains('hiv-cd4-unconfirmed')));
    });
  });
}

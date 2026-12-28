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

  test('boundaries: the caution starts 28 days before, the note stops at '
      '6 months', () {
    final planned = [_condition('t', '158', onset: '2026-03-15')];
    expect(
      _notes(_forecast('2026-02-15', planned)),
      contains('therapy-starting-soon'),
    );
    expect(
      _notes(_forecast('2026-02-14', planned)),
      isNot(contains('therapy-starting-soon')),
    );
    // Abatement 2026-01-01: last day on therapy 2025-12-31.
    final ended = [
      _condition('t', '158', onset: '2025-06-01', abatement: '2026-01-01'),
    ];
    // 2025-12-31 + 6 months is 2026-07-01: CDSi date arithmetic rolls a
    // day the month lacks to the first of the next month.
    expect(
      _notes(_forecast('2026-06-30', ended)),
      contains('anti-b-cell-wait'),
    );
    expect(
      _notes(_forecast('2026-07-01', ended)),
      isNot(contains('anti-b-cell-wait')),
    );
  });

  test('radiation recorded as a Procedure on one day blocks MMR for 3 months '
      'after it', () {
    final procedure = [
      {
        'name': 'procedure',
        'resource': {
          'resourceType': 'Procedure',
          'id': 'p',
          'status': 'completed',
          'code': {
            'coding': [
              {'system': _cdsi, 'code': '159'},
            ],
          },
          'subject': {'reference': 'Patient/1'},
          'performedDateTime': '2026-01-10',
        },
      },
    ];
    expect(_blocked(_forecast('2026-04-09', procedure), 'Measles'), isTrue);
    expect(_blocked(_forecast('2026-04-10', procedure), 'Measles'), isFalse);
  });

  group('HIV infection with no CD4 result', () {
    final hiv = [_condition('h', '186', onset: '2020-06-01')];

    SeriesStatus? status(ForecastResult r, String group) =>
        r.vaccineGroupForecasts[group]?.first.status;
    ForecastReason? reason(ForecastResult r, String group) =>
        r.vaccineGroupForecasts[group]?.first.forecastReason;

    test('MMR and varicella needed, on hold, with no dates', () {
      final r = _forecast('2026-03-01', hiv);
      for (final group in ['MMR', 'Varicella']) {
        final f = r.vaccineGroupForecasts[group]!.single;
        expect(f.status, SeriesStatus.notComplete, reason: group);
        expect(f.forecastReason, ForecastReason.cd4ResultNeeded, reason: group);
        expect(f.earliestDate, isNull, reason: group);
        expect(f.recommendedDate, isNull, reason: group);
        expect(f.pastDueDate, isNull, reason: group);
      }
      expect(_notes(r), contains('hiv-cd4-unconfirmed'));
    });

    test('the same through a SNOMED CT HIV code', () {
      final r = _forecast('2026-03-01', [
        {
          'name': 'condition',
          'resource': {
            ...(hiv.single['resource']! as Map<String, dynamic>),
            'code': {
              'coding': [
                {'system': 'http://snomed.info/sct', 'code': '86406008'},
              ],
            },
          },
        },
      ]);
      expect(reason(r, 'MMR'), ForecastReason.cd4ResultNeeded);
    });

    test('the ImmDS recommendation is conditional, with the reason and no '
        'dates', () {
      final out = buildImmdsResponse(_forecast('2026-03-01', hiv));
      final recs = [
        for (final p in out.parameter ?? const <ParametersParameter>[])
          if (p.resource case final ImmunizationRecommendation ir)
            ...ir.recommendation,
      ];
      final mmr = recs.where(
        (r) =>
            r.vaccineCode?.any(
              (c) => c.coding?.any((x) => x.code.toString() == '03') ?? false,
            ) ??
            false,
      );
      expect(mmr, hasLength(1));
      final rec = mmr.single;
      expect(rec.forecastStatus.coding!.first.code.toString(), 'conditional');
      expect(
        rec.forecastReason!.first.coding!.map((c) => c.code.toString()),
        contains('cd4-result-needed'),
      );
      expect(rec.dateCriterion ?? const [], isEmpty);
    });

    test('one antigen immune: the others are still held', () {
      final r = _forecast('2026-03-01', [
        ...hiv,
        _condition('i', '020', onset: '2025-01-01'),
      ]);
      final f = r.vaccineGroupForecasts['MMR']!.single;
      expect(f.status, SeriesStatus.notComplete);
      expect(f.forecastReason, ForecastReason.cd4ResultNeeded);
      expect(f.antigensNeedingDose, containsAll(['Mumps', 'Rubella']));
    });

    test('a risk series still needing a dose is held', () {
      final r = _forecast('2026-03-01', [
        ...hiv,
        _condition('hcp', '055', onset: '2020-01-01'),
        {
          'name': 'immunization',
          'resource': {
            'resourceType': 'Immunization',
            'id': 'm1',
            'status': 'completed',
            'vaccineCode': {
              'coding': [
                {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '03'},
              ],
            },
            'patient': {'reference': 'Patient/1'},
            'occurrenceDateTime': '1991-06-01',
          },
        },
      ], birthDate: '1990-01-01');
      final risk = r.vaccineGroupForecasts['MMR']!.where(
        (f) => f.isRiskForecast,
      );
      expect(risk, hasLength(1));
      expect(risk.single.status, SeriesStatus.notComplete);
      expect(risk.single.forecastReason, ForecastReason.cd4ResultNeeded);
    });

    test('an immune adult stays immune', () {
      final r = _forecast('2026-03-01', hiv, birthDate: '1950-01-01');
      expect(status(r, 'MMR'), SeriesStatus.immune);
    });

    test('a complete series stays complete', () {
      Map<String, dynamic> dose(String id, String cvx, String date) => {
        'name': 'immunization',
        'resource': {
          'resourceType': 'Immunization',
          'id': id,
          'status': 'completed',
          'vaccineCode': {
            'coding': [
              {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
            ],
          },
          'patient': {'reference': 'Patient/1'},
          'occurrenceDateTime': date,
        },
      };
      final r = _forecast('2026-03-01', [
        ...hiv,
        dose('m1', '03', '2021-01-05'),
        dose('m2', '03', '2024-01-05'),
        dose('v1', '21', '2021-01-05'),
        dose('v2', '21', '2024-01-05'),
      ]);
      expect(status(r, 'MMR'), SeriesStatus.complete);
      expect(status(r, 'Varicella'), SeriesStatus.complete);
    });

    test('not when the record says not severely immunocompromised', () {
      final r = _forecast('2026-03-01', [
        ...hiv,
        _condition('s', '155', onset: '2025-06-01'),
      ]);
      expect(reason(r, 'MMR'), isNot(ForecastReason.cd4ResultNeeded));
      expect(_notes(r), isNot(contains('hiv-cd4-unconfirmed')));
    });

    test('not in WHO mode', () {
      final p = Parameters.fromJson(<String, dynamic>{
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
          ...hiv,
        ],
      });
      final r = evaluateForForecast(p, mode: ForecastMode.who);
      for (final list in r.vaccineGroupForecasts.values) {
        for (final f in list) {
          expect(f.forecastReason, isNot(ForecastReason.cd4ResultNeeded));
        }
      }
    });

    test('nothing without HIV', () {
      final r = _forecast('2026-03-01', const []);
      expect(reason(r, 'MMR'), isNot(ForecastReason.cd4ResultNeeded));
      expect(_notes(r), isNot(contains('hiv-cd4-unconfirmed')));
    });
  });
}

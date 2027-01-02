// WHO mode: what must never be given, what must not count, and what must not
// come due. Each patient here showed the fault on 2026-12-31
// (WHO-DATA-AUDIT.md). Sources: WHO summary Tables 2 and 3 (December 2026),
// WHO position papers, and WHO "Immunization in practice: a guide for health
// workers" (2025), whose Module 1 has a contraindications row per vaccine.
import 'package:cicada/cicada.dart';
import 'package:cicada/generated_files/who/who_observation_codes.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

const _snomed = 'http://snomed.info/sct';
const _icd = 'http://hl7.org/fhir/sid/icd-10-cm';
const _own =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

Map<String, dynamic> _condition(
  String system,
  String code, {
  String? onset,
}) => {
  'resourceType': 'Condition',
  'id': 'c$code'.replaceAll('.', '-'),
  'clinicalStatus': {
    'coding': [
      {
        'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
        'code': 'active',
      },
    ],
  },
  'code': {
    'coding': [
      {'system': system, 'code': code},
    ],
  },
  'subject': {'reference': 'Patient/p'},
  'onsetDateTime': ?onset,
};

Map<String, dynamic> _procedure(String code, String performed) => {
  'resourceType': 'Procedure',
  'id': 'x$code',
  'status': 'completed',
  'code': {
    'coding': [
      {'system': _snomed, 'code': code},
    ],
  },
  'subject': {'reference': 'Patient/p'},
  'performedDateTime': performed,
};

ForecastResult _who(
  String born,
  String assessed, {
  List<(String, String)> given = const [],
  List<Map<String, dynamic>> chart = const [],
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
      for (final (i, (cvx, date)) in given.indexed)
        {
          'name': 'immunization',
          'resource': {
            'resourceType': 'Immunization',
            'id': 'd${i + 1}',
            'status': 'completed',
            'vaccineCode': {
              'coding': [
                {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
              ],
            },
            'patient': {'reference': 'Patient/p'},
            'occurrenceDateTime': date,
          },
        },
      for (final r in chart)
        {
          'name': r['resourceType'] == 'Procedure' ? 'procedure' : 'condition',
          'resource': r,
        },
    ],
  }),
  mode: ForecastMode.who,
);

VaccineGroupForecast _one(ForecastResult r, String group) =>
    r.vaccineGroupForecasts[group]!.single;

SeriesStatus? _status(ForecastResult r, String group) =>
    r.vaccineGroupForecasts[group]?.single.status;

EvalStatus? _dose(ForecastResult r, String antigen, int index) =>
    r.bestPatientSeries[antigen]!.first.doses[index].evalStatus;

void main() {
  tearDown(() => setForecastMode(ForecastMode.cdc));

  group('contraindications from chart codes', () {
    test('a pregnant woman is not due MR, MMR, BCG or HPV vaccine', () {
      final r = _who(
        '2000-01-01',
        '2026-06-01',
        chart: [_condition(_snomed, '77386006', onset: '2026-03-01')],
      );
      for (final g in ['MR', 'MMR', 'BCG', 'HPV']) {
        expect(_status(r, g), SeriesStatus.contraindicated, reason: g);
      }
      expect(_status(r, 'DTP'), isNot(SeriesStatus.contraindicated));
      expect(_status(r, 'HepB'), isNot(SeriesStatus.contraindicated));
    });

    test('severe combined immunodeficiency blocks the live vaccines and '
        'leaves injected polio vaccine', () {
      final r = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_snomed, '31323000')],
      );
      for (final g in ['MR', 'MMR', 'BCG', 'Rotavirus']) {
        expect(_status(r, g), SeriesStatus.contraindicated, reason: g);
      }
      final polio = _one(r, 'Polio');
      expect(polio.status, SeriesStatus.notComplete);
      expect(polio.contraindicatedCvxCodes, containsAll(['178', '2']));
      expect(polio.forecastCvxCodes, contains('10'));
      expect(polio.forecastCvxCodes, isNot(contains('178')));
    });

    test('AIDS blocks MR and BCG; asymptomatic HIV infection does not block '
        'MR', () {
      for (final c in [(_icd, 'B20'), (_snomed, '62479008')]) {
        final r = _who(
          '2025-01-01',
          '2026-01-10',
          chart: [_condition(c.$1, c.$2)],
        );
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: c.$2);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated, reason: c.$2);
      }
      final r = _who(
        '2025-01-01',
        '2026-01-10',
        chart: [_condition(_icd, 'Z21')],
      );
      expect(_status(r, 'MR'), SeriesStatus.notComplete);
    });

    test('intussusception blocks rotavirus vaccine only', () {
      final r = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_snomed, '49723003')],
      );
      expect(_status(r, 'Rotavirus'), SeriesStatus.contraindicated);
      expect(_status(r, 'DTP'), SeriesStatus.notComplete);
    });

    test('a severe reaction after hepatitis B vaccine also rules out the '
        'pentavalent vaccine for the DTP group', () {
      final r = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_own, '097')],
      );
      expect(_status(r, 'HepB'), SeriesStatus.contraindicated);
      final dtp = _one(r, 'DTP');
      expect(dtp.status, SeriesStatus.notComplete);
      expect(dtp.contraindicatedCvxCodes, contains('198'));
    });
  });

  test('rubella-containing vaccine waits 3 months after a blood product', () {
    for (final (given, expected) in [
      ('2024-09-15', SeriesStatus.contraindicated),
      ('2024-06-15', SeriesStatus.notComplete),
    ]) {
      final r = _who(
        '2023-10-01',
        '2024-11-15',
        chart: [_condition(_own, '135', onset: given)],
      );
      expect(_status(r, 'MR'), expected, reason: given);
    }
  });

  test('a severe allergy to streptomycin rules out both polio vaccines', () {
    final r = _who(
      '2026-01-01',
      '2026-04-20',
      chart: [_condition(_own, '108')],
    );
    expect(_status(r, 'Polio'), SeriesStatus.contraindicated);
    expect(_status(r, 'HepB'), SeriesStatus.notComplete);
  });

  group('chart codes mean what SNOMED says', () {
    test('"Finding of immune status" is not immunity', () {
      final r = _who(
        '2023-01-01',
        '2024-02-10',
        chart: [_condition(_snomed, '365861007')],
      );
      expect(_status(r, 'HepB'), SeriesStatus.notComplete);
    });
    test('"Hepatitis B immune" is', () {
      final r = _who(
        '2023-01-01',
        '2024-02-10',
        chart: [_condition(_snomed, '271511000')],
      );
      expect(_status(r, 'HepB'), SeriesStatus.immune);
    });
    test('"Social problem" and "Isolation because of infection" make no area '
        'vaccine due; the area observation does', () {
      const area = [
        'JE',
        'Meningococcal',
        'Cholera',
        'Typhoid',
        'Yellow Fever',
        'Rabies', //
      ];
      final r = _who(
        '2020-01-01',
        '2024-02-10',
        chart: [
          _condition(_snomed, '161152002'),
          _condition(_snomed, '170497006'),
        ],
      );
      for (final g in area) {
        expect(
          r.vaccineGroupForecasts[g] ?? const <Object>[],
          isEmpty,
          reason: g,
        );
      }
      final own = _who(
        '2020-01-01',
        '2024-02-10',
        chart: [
          for (final c in ['1010', '1011', '1012', '1013', '1014', '1015'])
            _condition(_own, c),
        ],
      );
      for (final g in area) {
        expect(_status(own, g), SeriesStatus.notComplete, reason: g);
      }
    });
  });

  group('doses', () {
    test('a measles dose before 9 months is MCV0: two more are due', () {
      final r = _who(
        '2024-01-01',
        '2025-06-01',
        given: [('04', '2024-07-01'), ('04', '2024-11-15')],
      );
      expect(_dose(r, 'Measles', 0), EvalStatus.notValid);
      expect(_dose(r, 'Measles', 1), EvalStatus.valid);
      expect(_status(r, 'MR'), SeriesStatus.notComplete);
      expect(_one(r, 'MR').doseNumber, 2);
    });

    test('hepatitis B at birth, 6, 10 and 14 weeks is complete, and so is '
        'birth, 6 and 14 weeks', () {
      for (final given in [
        [
          ('08', '2024-01-01'),
          ('198', '2024-02-12'),
          ('198', '2024-03-11'),
          ('198', '2024-04-08'),
        ],
        [('08', '2024-01-01'), ('198', '2024-02-12'), ('198', '2024-04-08')],
      ]) {
        final r = _who('2024-01-01', '2024-04-20', given: given);
        expect(_status(r, 'HepB'), SeriesStatus.complete);
      }
    });

    test(
      'hepatitis B started in an adult is recommended at 0, 1, 6 months',
      () {
        final r = _who(
          '1990-01-01',
          '2024-03-01',
          given: [('43', '2024-01-01'), ('43', '2024-02-01')],
        );
        expect(
          _one(r, 'HepB').recommendedDate,
          VaxDate.fromString('2024/07/01'),
        );
      },
    );

    test('oral polio vaccine a week before measles-rubella or with rotavirus '
        'vaccine is no conflict', () {
      final r = _who(
        '2024-01-01',
        '2025-01-10',
        given: [
          ('178', '2024-02-20'),
          ('119', '2024-02-27'),
          ('178', '2024-10-08'),
          ('04', '2024-10-15'),
        ],
      );
      expect(_dose(r, 'Measles', 0), EvalStatus.valid);
      expect(_dose(r, 'Rotavirus', 0), EvalStatus.valid);
    });

    test('yellow fever vaccine 2 weeks after any measles vaccine is a '
        'conflict, at 26 days too, and not at 4 weeks', () {
      for (final (measles, yf, expected) in [
        ('04', '2024-10-29', EvalStatus.notValid),
        ('05', '2024-10-29', EvalStatus.notValid),
        ('94', '2024-11-10', EvalStatus.notValid),
        ('04', '2024-11-12', EvalStatus.valid),
      ]) {
        final r = _who(
          '2023-10-01',
          '2025-01-10',
          given: [(measles, '2024-10-15'), ('37', yf)],
          chart: [_condition(_own, '1012')],
        );
        expect(_dose(r, 'Yellow Fever', 0), expected, reason: '$measles $yf');
      }
    });
  });

  group('influenza', () {
    test('an adult with a chronic condition is due once a year', () {
      final r = _who(
        '1980-01-01',
        '2024-03-01',
        given: [('150', '2024-01-10')],
        chart: [_condition(_snomed, '73211009')],
      );
      expect(_status(r, 'Influenza'), SeriesStatus.notComplete);
      expect(
        _one(r, 'Influenza').recommendedDate,
        VaxDate.fromString('2025/01/10'),
      );
    });

    test('a child of 3 with a first dose is due the second at 4 weeks, then '
        'yearly', () {
      final chart = [_condition(_snomed, '73211009')];
      final first = _who(
        '2021-01-01',
        '2024-01-20',
        given: [('150', '2024-01-10')],
        chart: chart,
      );
      expect(
        _one(first, 'Influenza').recommendedDate,
        VaxDate.fromString('2024/02/07'),
      );
      final second = _who(
        '2021-01-01',
        '2024-03-20',
        given: [('150', '2024-01-10'), ('150', '2024-02-07')],
        chart: chart,
      );
      expect(
        _one(second, 'Influenza').recommendedDate,
        VaxDate.fromString('2025/02/07'),
      );
    });
  });

  group('vaccine codes', () {
    test('Bexsero (163) is no meningococcal A dose; PCV10 (177) counts; '
        'hexavalent (146) counts for polio and hepatitis B', () {
      final men = _who(
        '2020-01-01',
        '2024-02-10',
        given: [('163', '2022-01-01')],
        chart: [_condition(_own, '1010')],
      );
      expect(_status(men, 'Meningococcal'), SeriesStatus.notComplete);
      final pcv = _who(
        '2026-01-01',
        '2026-06-01',
        given: [
          ('177', '2026-02-19'),
          ('177', '2026-03-19'),
          ('177', '2026-04-16'),
        ],
      );
      expect(_status(pcv, 'PCV'), SeriesStatus.complete);
      final hexa = _who(
        '2026-01-01',
        '2026-06-01',
        given: [('146', '2026-02-19')],
      );
      for (final a in [
        'Polio',
        'HepB',
        'Hib',
        'Diphtheria',
        'Tetanus',
        'Pertussis',
      ]) {
        expect(_dose(hexa, a, 0), EvalStatus.valid, reason: a);
      }
    });

    test(
      'every vaccine of a WHO series is in the code map for its disease',
      () {
        final map = {
          for (final m in whoScheduleSupportingData.cvxToAntigenMap!.cvxMap!)
            int.parse(m.cvx!): {for (final a in m.association!) a.antigen},
        };
        for (final e in whoAntigenSupportingDataMap.entries) {
          for (final s in e.value.series!) {
            for (final d in s.seriesDose!) {
              for (final v in [
                ...?d.preferableVaccine,
                ...?d.allowableVaccine,
              ]) {
                expect(
                  map[v.cvxAsInt],
                  contains(e.key),
                  reason: '${s.seriesName} ${v.cvx}',
                );
              }
            }
          }
        }
      },
    );

    test('every observation a WHO series or contraindication names is in the '
        'WHO observation list', () {
      final listed = {
        for (final o in whoScheduleSupportingData.observations!.observation!)
          o.observationCode,
      };
      for (final d in whoAntigenSupportingDataMap.values) {
        final named = {
          for (final c
              in d.contraindications?.vaccineGroup?.contraindication ??
                  const <GroupContraindication>[])
            c.observationCode,
          for (final c
              in d.contraindications?.vaccine?.contraindication ??
                  const <VaccineContraindication>[])
            c.observationCode,
          for (final s in d.series!)
            for (final i in s.indication ?? const <Indication>[])
              i.observationCode?.code,
          for (final c
              in d.immunity?.clinicalHistory ?? const <ClinicalHistory>[])
            c.guidelineCode,
        };
        expect(named, isNotEmpty, reason: d.targetDisease);
        expect(listed, containsAll(named), reason: d.targetDisease);
      }
    });
  });

  // Found by outside review of the first version of this change, 2027-01-01.
  group('reviewed', () {
    List<Map<String, dynamic>> icd(String c) => [_condition(_icd, c)];
    List<Map<String, dynamic>> sct(String c) => [_condition(_snomed, c)];
    Iterable<VaccineGroupForecast> due(ForecastResult r, String group) =>
        (r.vaccineGroupForecasts[group] ?? const []).where(
          (f) => f.status == SeriesStatus.notComplete,
        );

    test('three oral polio doses do not complete polio for a child who must '
        'not have more', () {
      const opv = [
        ('178', '2025-02-15'),
        ('178', '2025-03-15'),
        ('178', '2025-04-15'),
      ];
      for (final chart in [
        sct('31323000'),
        icd('Z79.52'),
        icd('D80.2'),
        icd('B20'),
      ]) {
        final r = _who('2025-01-01', '2026-04-20', given: opv, chart: chart);
        final polio = due(r, 'Polio');
        expect(polio, hasLength(1), reason: '$chart');
        expect(polio.single.forecastCvxCodes, ['10']);
      }
      // Asymptomatic HIV: "OPV Vaccinate" (Immunization in practice 5.1).
      final hiv = _who('2026-01-01', '2026-04-20', chart: icd('Z21'));
      expect(_one(hiv, 'Polio').forecastCvxCodes, contains('178'));
    });

    test('one HPV dose is not enough with HIV or a transplant', () {
      for (final chart in [sct('86406008'), icd('Z21'), icd('Z94.0')]) {
        final r = _who(
          '2013-01-01',
          '2026-04-20',
          given: [('165', '2025-10-01')],
          chart: chart,
        );
        expect(due(r, 'HPV').single.doseNumber, 2, reason: '$chart');
      }
      final healthy = _who(
        '2013-01-01',
        '2026-04-20',
        given: [('165', '2025-10-01')],
      );
      expect(_status(healthy, 'HPV'), SeriesStatus.complete);
    });

    test('live vaccines are ruled out by every severe immunodeficiency WHO '
        'names, however it is coded', () {
      for (final chart in [
        sct('420721002'), // AIDS-associated disorder
        sct('420403001'), // Pneumocystosis with AIDS
        icd('C91.00'), // acute lymphoblastic leukaemia
        sct('91857003'),
        icd('C83.50'), // lymphoma
        icd('C79.9'), // metastatic cancer
        sct('94222008'), // metastasis to bone
        icd('Z94.84'), // stem cell transplant, no date
        sct('234336002'),
        icd('D89.810'), // graft-versus-host disease
        icd('D81.9'), // combined immunodeficiency
      ]) {
        final r = _who(
          '2025-10-01',
          '2026-04-20',
          chart: [...chart, _condition(_own, '1012')],
        );
        for (final g in ['MR', 'MMR', 'BCG', 'Yellow Fever', 'Rotavirus']) {
          final f = r.vaccineGroupForecasts[g]!;
          expect(
            f.map((x) => x.status),
            everyElement(SeriesStatus.contraindicated),
            reason: '$g $chart',
          );
        }
        for (final f in r.vaccineGroupForecasts['Polio']!) {
          expect(f.forecastCvxCodes, isNot(contains('178')), reason: '$chart');
        }
        expect(_one(r, 'DTP').status, SeriesStatus.notComplete);
      }
    });

    test(
      'remission, a past cancer and an old transplant do not rule out MR',
      () {
        for (final chart in [
          icd('C91.01'),
          sct('91856007'),
          icd('Z85.6'),
          [_condition(_icd, 'Z94.84', onset: '2022-01-10')],
        ]) {
          final r = _who('2018-01-01', '2026-04-20', chart: chart);
          expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: '$chart');
        }
        final recent = _who(
          '2018-01-01',
          '2026-04-20',
          chart: [_condition(_icd, 'Z94.84', onset: '2025-01-10')],
        );
        expect(_status(recent, 'MR'), SeriesStatus.contraindicated);
      },
    );

    test('a thymus disorder rules out yellow fever and oral polio vaccine', () {
      final r = _who(
        '2026-01-01',
        '2026-10-20',
        chart: [...icd('E32.9'), _condition(_own, '1012')],
      );
      expect(_status(r, 'Yellow Fever'), SeriesStatus.contraindicated);
      expect(_one(r, 'Polio').forecastCvxCodes, ['10']);
      expect(_status(r, 'MR'), SeriesStatus.notComplete);
    });

    test('toxoid allergies rule out the conjugates that carry the toxoid', () {
      final d = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_own, '117')],
      );
      expect(_status(d, 'PCV'), SeriesStatus.contraindicated);
      final t = _who(
        '2024-01-01',
        '2026-04-20',
        chart: [_condition(_own, '118'), _condition(_own, '1014')],
      );
      for (final f in t.vaccineGroupForecasts['Typhoid']!) {
        expect(f.forecastCvxCodes, isNot(contains('190')));
      }
      for (final f in t.vaccineGroupForecasts['Hib']!) {
        expect(f.forecastCvxCodes, isNot(contains('48')));
      }
    });

    test('hepatitis B from 12 months: dose 3 not 8 weeks after dose 1', () {
      for (final third in ['2024-02-26', '2024-03-05']) {
        final r = _who(
          '1990-01-01',
          '2024-04-01',
          given: [('43', '2024-01-01'), ('43', '2024-02-01'), ('43', third)],
        );
        expect(_status(r, 'HepB'), SeriesStatus.notComplete, reason: third);
      }
      final done = _who(
        '1990-01-01',
        '2024-08-01',
        given: [
          ('43', '2024-01-01'),
          ('43', '2024-02-01'),
          ('43', '2024-07-01'),
        ],
      );
      expect(_status(done, 'HepB'), SeriesStatus.complete);
    });

    test('no one over 7 years is recommended the infant pentavalent for '
        'hepatitis B', () {
      for (final given in [
        <(String, String)>[],
        [('08', '1996-01-01')],
        [('08', '1996-01-01'), ('198', '1996-02-20')],
      ]) {
        final r = _who('1996-01-01', '2026-04-20', given: given);
        final f = _one(r, 'HepB');
        expect(f.status, SeriesStatus.notComplete);
        // Vaccines are named by age on the forecast date, which for a series
        // begun in childhood is a date in childhood (CDC-REPORT.md finding 22).
        expect(f.forecastCvxCodes, [
          if (given.isEmpty) '43' else '08',
        ], reason: '$given');
      }
    });

    test('measles-rubella 9 days after varicella or dengue vaccine does not '
        'count', () {
      for (final cvx in ['21', '56']) {
        final r = _who(
          '2024-06-01',
          '2025-06-10',
          given: [(cvx, '2025-04-01'), ('04', '2025-04-10')],
        );
        expect(_dose(r, 'Measles', 0), EvalStatus.notValid, reason: cvx);
      }
    });

    test('a hepatitis B, Hib or yeast allergy leaves DTP and Hib a vaccine '
        'to give', () {
      for (final (code, group, cvx) in [
        ('097', 'DTP', '01'),
        ('098', 'DTP', '01'),
        ('110', 'DTP', '01'),
        ('097', 'Hib', '48'),
        ('086', 'Hib', '48'),
        ('118', 'Hib', '49'),
        ('091', 'MMR', '07'),
      ]) {
        final r = _who(
          '2026-01-01',
          '2026-04-20',
          chart: [_condition(_own, code)],
        );
        final named = _one(r, group).forecastCvxCodes;
        expect(named, contains(cvx), reason: code);
        // The pentavalent holds all of them.
        expect(named, isNot(contains('198')), reason: code);
      }
    });

    test('no polio vaccine left is Contraindicated, not due', () {
      final r = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [...sct('31323000'), _condition(_own, '111')],
      );
      expect(due(r, 'Polio'), isEmpty);
    });

    test('monovalent oral polio vaccine is not a routine dose', () {
      final r = _who(
        '2025-01-01',
        '2026-04-20',
        given: [('179', '2025-02-15')],
      );
      expect(_one(r, 'Polio').doseNumber, 1);
    });

    test('the observation codes WHO mode had before still work', () {
      for (final code in ['1020', '1022', '1023', '1024']) {
        final r = _who(
          '1990-01-01',
          '2026-04-20',
          chart: [_condition(_own, code)],
        );
        expect(due(r, 'Influenza'), isNotEmpty, reason: code);
      }
      final r = _who(
        '1990-01-01',
        '2026-04-20',
        chart: [_condition(_own, '1023')],
      );
      expect(_status(r, 'MR'), SeriesStatus.contraindicated);
      for (final (code, group) in [('1070', 'HepB')]) {
        final r = _who(
          '2023-01-01',
          '2024-02-10',
          chart: [_condition(_own, code)],
        );
        expect(_status(r, group), SeriesStatus.immune);
      }
    });

    test('a yeast allergy leaves HPV vaccine CVX 118', () {
      final r = _who(
        '2014-01-01',
        '2026-04-20',
        chart: [_condition(_own, '110')],
      );
      expect(_one(r, 'HPV').status, SeriesStatus.notComplete);
      expect(_one(r, 'HPV').forecastCvxCodes, ['118']);
    });
  });

  // Found by the second outside review, 2027-01-01.
  group('reviewed again', () {
    Map<String, dynamic> coded(String c) =>
        _condition(RegExp('^[0-9]').hasMatch(c) ? _snomed : _icd, c);
    final area = _condition(_own, '1012');

    test('oral polio and every live vaccine are ruled out by these codes', () {
      for (final code in [
        'D80.1', 'D80.9', 'D84.8', 'D84.81', 'D84.89', 'D89.82', 'D76.1',
        'E70.330', 'T86.92', 'D47.Z1', 'C90.30', 'C96.0', 'C86.00', 'C86.10',
        'C88.40', 'C88.00', 'D71.1', 'Z48.290', //
        '370388006', '81000119104', '230598008', '48794007', '234532001',
        '58606001', '82286005', '161665007', '161666008', '737295003',
        '190995003', '24181002', '91918005', '1003550007', '702623002',
        '2631000119108',
      ]) {
        final r = _who('2025-07-10', '2026-04-20', chart: [coded(code), area]);
        for (final g in ['MR', 'Rotavirus', 'Yellow Fever', 'BCG']) {
          // A leukocyte adhesion defect does not rule out rotavirus vaccine
          // (WHO-DATA-AUDIT.md, our readings).
          if (code == 'D71.1' && g == 'Rotavirus') continue;
          expect(
            r.vaccineGroupForecasts[g]!.map((f) => f.status),
            everyElement(SeriesStatus.contraindicated),
            reason: '$code $g',
          );
        }
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
      final direct = _who(
        '2025-07-10',
        '2026-04-20',
        chart: [_condition(_own, '003'), area],
      );
      expect(_status(direct, 'MR'), SeriesStatus.contraindicated);
      expect(_one(direct, 'Polio').forecastCvxCodes, ['10']);
    });

    test('a mild primary immunodeficiency rules out oral polio, BCG and yellow '
        'fever vaccines, not measles', () {
      for (final code in [
        'D80.2',
        'D70.0',
        'D71.9',
        '190979003',
        '387759001',
      ]) {
        final r = _who('2025-07-10', '2026-04-20', chart: [coded(code), area]);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated, reason: code);
        expect(
          _status(r, 'Yellow Fever'),
          SeriesStatus.contraindicated,
          reason: code,
        );
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
      }
    });

    test('these rule out nothing', () {
      for (final code in [
        '165517008', // Neutropenia
        '1148847004', // follicular lymphoma in situ
        '262779007', // hematoma of thymus
        'C50.911', // breast cancer
      ]) {
        final r = _who('2018-07-10', '2026-04-20', chart: [coded(code), area]);
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
        expect(
          _one(r, 'Polio').forecastCvxCodes,
          contains('178'),
          reason: code,
        );
      }
    });

    test('leukemia stated in remission is not current', () {
      for (final code in ['C91.00', '91857003']) {
        final c = coded(code);
        final r = _who(
          '2018-07-10',
          '2026-04-20',
          chart: [
            {
              ...c,
              'clinicalStatus': {
                'coding': [
                  {
                    'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
                    'code': 'remission',
                  },
                ],
              },
            },
          ],
        );
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
      }
    });

    test('graft-versus-host disease that ended in 2021 no longer counts', () {
      final r = _who(
        '2016-07-10',
        '2026-04-20',
        chart: [
          {
            ..._condition(_icd, 'D89.811', onset: '2020-03-01'),
            'clinicalStatus': {
              'coding': [
                {
                  'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
                  'code': 'inactive',
                },
              ],
            },
            'abatementDateTime': '2021-01-15',
          },
        ],
      );
      expect(_status(r, 'MR'), SeriesStatus.notComplete);
    });

    test(
      'four oral polio doses do not answer for an immunodeficient child',
      () {
        final r = _who(
          '2024-01-01',
          '2026-04-20',
          given: [
            for (final d in [
              '2024-02-15',
              '2024-03-15',
              '2024-04-15',
              '2024-11-15',
            ])
              ('178', d),
          ],
          chart: [coded('31323000')],
        );
        final due = r.vaccineGroupForecasts['Polio']!.where(
          (f) => f.status == SeriesStatus.notComplete,
        );
        expect(due.single.forecastCvxCodes, ['10']);
        expect(due.single.doseNumber, 1);
      },
    );

    test(
      'an oral dose the same day or later does not move an injected one',
      () {
        final days = ['2025-02-15', '2025-03-15', '2025-04-15'];
        for (final pair in [
          ['178', '146'],
          ['146', '178'],
        ]) {
          final r = _who(
            '2025-01-01',
            '2026-04-20',
            given: [
              for (final d in days)
                for (final cvx in pair) (cvx, d),
            ],
            chart: [coded('31323000')],
          );
          expect(
            r.vaccineGroupForecasts['Polio']!.map((f) => f.status),
            everyElement(SeriesStatus.complete),
            reason: '$pair',
          );
        }
        final late = _who(
          '2025-01-01',
          '2026-04-20',
          given: [
            ('10', '2025-02-15'),
            ('10', '2025-03-15'),
            ('178', '2026-04-19'),
          ],
          chart: [coded('31323000')],
        );
        final f = _one(late, 'Polio');
        expect(f.doseNumber, 3);
        // Overdue: not before the last dose on record, nor after today.
        expect(f.recommendedDate.toString(), '2026/04/19');
      },
    );

    test('hepatitis B from 12 months: child strength under 15 years, adult '
        'from 15', () {
      for (final (born, cvx) in [
        ('2024-04-01', '08'),
        ('2011-06-01', '08'),
        ('2011-03-01', '43'),
        ('1985-01-01', '43'),
      ]) {
        final r = _who(born, '2026-04-20');
        final named = _one(r, 'HepB').forecastCvxCodes;
        expect(named, contains(cvx), reason: born);
        expect(named, hasLength(1), reason: born);
      }
    });

    test('with HIV, one HPV dose is a complete routine schedule and an '
        'unfinished risk one (Table 8-14)', () {
      final r = _who(
        '2013-01-01',
        '2026-04-20',
        given: [('165', '2025-10-01')],
        chart: [coded('Z21')],
      );
      expect(
        {
          for (final f in r.vaccineGroupForecasts['HPV']!)
            f.isRiskForecast: f.status,
        },
        {false: SeriesStatus.complete, true: SeriesStatus.notComplete},
      );
    });

    test('a PEG allergy leaves the protein COVID-19 vaccine, and the WHO '
        'immunocompromised code the injected polio vaccine', () {
      final peg = _who(
        '1990-01-01',
        '2026-04-20',
        chart: [_condition(_own, '188'), _condition(_own, '1020')],
      );
      expect(_one(peg, 'COVID-19').forecastCvxCodes, ['313']);
      final own = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_own, '1022')],
      );
      expect(_one(own, 'Polio').forecastCvxCodes, ['10']);
    });

    test('a pertussis reaction: tetanus and diphtheria stay needed', () {
      final r = _who(
        '2026-01-01',
        '2026-04-20',
        chart: [_condition(_own, '086')],
      );
      expect(
        _one(r, 'DTP').antigensNeedingDose,
        unorderedEquals(['Diphtheria', 'Tetanus']),
      );
    });
  });

  // Found by the third outside review, 2027-01-01. SNOMED files these outside
  // the trees their names suggest (who_snomed_word_search.tsv).
  group('reviewed a third time', () {
    Map<String, dynamic> coded(String c) =>
        _condition(RegExp('^[0-9]').hasMatch(c) ? _snomed : _icd, c);
    final area = _condition(_own, '1012');

    test('measles and oral polio vaccines are ruled out by these codes', () {
      for (final code in [
        '161671001', // H/O: liver recipient
        '737381004', '737380003', '1003684003', // HIV stages 4, 3 and CDC 3
        '697904001', '281388009', '866044006', // due to HIV
        'D46.0', 'D46.1', 'D46.20', 'D46.21', 'D46.4', 'D46.A', 'D46.B',
        'D46.C', '109995007', '398623004', '415283002', '415284008',
        '705061009', '702476004', // myelodysplastic
        '420890002', '277545003', '738770003', '448212009', '762315004',
        '766045006', // leukemia and lymphoma
        '710159007', '12240661000119103', // immunosuppressive drugs
        '767658000', '350691000119103', '328301000119102', '1177084005',
        '119250001', '119249001', '267460002', '398293003', '103075007',
        '190991007', // immunodeficiency
        '714153000', '234519006', '431506006', '737294004', 'Z94.9',
        '16894711000119103', '16318001000119107', // due to myeloma
        'C86.0', 'C86.6', 'C88.0', 'C88.4', 'C88.9', 'D81.3', 'D76.2',
      ]) {
        final r = _who('2025-07-10', '2026-04-20', chart: [coded(code), area]);
        for (final g in ['MR', 'Yellow Fever']) {
          expect(
            r.vaccineGroupForecasts[g]!.map((f) => f.status),
            everyElement(SeriesStatus.contraindicated),
            reason: '$code $g',
          );
        }
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
    });

    test('a procedure that treats with radiation or a stem cell transplant '
        'rules out measles vaccine', () {
      for (final code in ['33195004', '1269349006']) {
        final r = _who(
          '2016-07-10',
          '2026-04-20',
          chart: [_procedure(code, '2026-04-01')],
        );
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
      }
    });

    test('BCG is ruled out by any HIV infection', () {
      for (final code in ['737381004', '737379001', '699433000', '86406008']) {
        final r = _who('2026-01-01', '2026-04-20', chart: [coded(code)]);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated, reason: code);
      }
    });

    test('a heart valve recipient is refused nothing', () {
      final r = _who(
        '2018-07-10',
        '2026-04-20',
        chart: [coded('161667004'), area],
      );
      expect(_status(r, 'MR'), SeriesStatus.notComplete);
      expect(_one(r, 'Polio').forecastCvxCodes, contains('178'));
    });

    test('chronic granulomatous disease under its retired code, and Fanconi '
        'anemia: no oral polio, BCG or live typhoid vaccine', () {
      for (final code in ['D71', '30575002']) {
        final r = _who('2025-07-10', '2026-04-20', chart: [coded(code), area]);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated, reason: code);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
      }
    });

    test(
      'immunosuppression that has ended leaves the routine polio schedule',
      () {
        final r = _who(
          '2025-01-01',
          '2026-04-20',
          given: [
            ('178', '2025-02-15'),
            ('178', '2025-03-15'),
            ('178', '2025-04-15'),
            ('10', '2025-10-20'),
          ],
          chart: [
            {
              ..._condition(_icd, 'Z79.52', onset: '2025-11-01'),
              'clinicalStatus': {
                'coding': [
                  {
                    'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
                    'code': 'resolved',
                  },
                ],
              },
              'abatementDateTime': '2025-11-22',
            },
          ],
        );
        expect(
          r.vaccineGroupForecasts['Polio']!.map((f) => f.status),
          everyElement(SeriesStatus.complete),
        );
      },
    );
  });

  // Found by the fourth outside review, 2027-01-01.
  group('reviewed a fourth time', () {
    Map<String, dynamic> coded(String c, {String? onset}) => _condition(
      RegExp('^[0-9]').hasMatch(c) ? _snomed : _icd,
      c,
      onset: onset,
    );
    final area = _condition(_own, '1012');
    Map<String, dynamic> ended(String code, String from, String to) => {
      ...coded(code, onset: from),
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'inactive',
          },
        ],
      },
      'abatementDateTime': to,
    };

    test('a trip or a job that starts next month is vaccinated for now', () {
      for (final (code, group) in [
        ('1012', 'Yellow Fever'),
        ('1013', 'Cholera'),
        ('1014', 'Typhoid'),
        ('1010', 'Meningococcal'),
        ('1015', 'Rabies'),
        ('060', 'Rabies'),
        ('1027', 'HepA'),
        ('1020', 'Influenza'),
      ]) {
        final r = _who(
          '2000-03-10',
          '2026-04-20',
          chart: [_condition(_own, code, onset: '2026-05-20')],
        );
        expect(
          r.vaccineGroupForecasts[group]?.map((f) => f.status),
          contains(SeriesStatus.notComplete),
          reason: '$code $group',
        );
      }
    });

    test('a named immunosuppressive drug therapy rules out measles and oral '
        'polio vaccines', () {
      for (final code in [
        '713517003', '722334000', '713549003', '713551004', '724153004',
        '713518008', '717837005', '1287685000', '713550003', '724160005',
        '723945004', '726599006', '724159000', '724164001', '782710000',
        '860788002', '724165000', '156827081000119105', '581000119100',
        '1156961008', '870253002', //
      ]) {
        for (final chart in [
          [coded(code, onset: '2026-03-10'), area],
          [_procedure(code, '2026-04-10'), area],
        ]) {
          final r = _who('2025-07-10', '2026-04-20', chart: chart);
          expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
          expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        }
      }
    });

    test('more diagnoses that rule out oral polio vaccine, and those that '
        'rule out measles vaccine too', () {
      for (final (code, measles) in [
        ('D61.03', false),
        ('D61.02', false),
        ('190986006', false),
        ('D15.0', false),
        ('406565005', true),
        ('413587002', true),
        ('441313008', true),
        ('430338009', true),
        ('127221002', true),
      ]) {
        final r = _who('2025-07-10', '2026-04-20', chart: [coded(code), area]);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        expect(
          _status(r, 'MR'),
          measles ? SeriesStatus.contraindicated : SeriesStatus.notComplete,
          reason: code,
        );
      }
    });

    test('an end date does not put a child with a lifelong immunodeficiency '
        'back on oral polio vaccine', () {
      for (final code in ['D82.0', 'D82.1', 'D83.9', 'D71.9', 'B20']) {
        final r = _who(
          '2025-07-10',
          '2026-04-20',
          chart: [ended(code, '2025-09-10', '2026-01-10')],
        );
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
      final transient = _who(
        '2025-07-10',
        '2026-04-20',
        chart: [ended('D80.7', '2025-09-10', '2026-01-10')],
      );
      expect(_one(transient, 'Polio').forecastCvxCodes, contains('178'));
    });

    test('graft-versus-host disease waits the same under either code', () {
      for (final code in ['234646005', 'D89.813']) {
        final r = _who(
          '2018-07-10',
          '2026-04-20',
          chart: [ended(code, '2025-12-01', '2026-04-01')],
        );
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
      }
    });
  });

  // Found by the fifth outside review, 2027-01-02.
  group('reviewed a fifth time', () {
    final area = _condition(_own, '1012');
    String system(String code) =>
        RegExp('^[0-9]').hasMatch(code) ? _snomed : _icd;
    Map<String, dynamic> ended(String code, {String to = '2026-01-10'}) => {
      ..._condition(system(code), code, onset: '2025-09-10'),
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'inactive',
          },
        ],
      },
      'abatementDateTime': to,
    };
    ForecastResult child(List<Map<String, dynamic>> chart) =>
        _who('2025-07-10', '2026-04-20', chart: [...chart, area]);

    test('an end date ends no lifelong immunodeficiency, for any vaccine '
        'it rules out, in either code system', () {
      for (final (code, measles) in [
        ('D83.9', true), ('191010004', true), //
        ('D81.7', true), ('191002000', true),
        ('82286005', true), ('191009009', true),
        ('D82.0', true), ('B20', true), ('62479008', true),
        ('D71.9', false), ('D89.82', true), ('E70.330', true),
        // Found unmarked by the sixth review.
        ('276665006', true), ('236406007', true), ('445945000', true),
        ('10746341000119109', true), ('116133005', true),
        ('60743005', true), ('24181002', true), ('191008001', true),
        ('191018006', true), ('763065008', true), ('36138009', true),
        ('737307003', true), ('234619000', false), ('1184703009', false),
        ('442537007', true),
        // One ICD-10-CM code for a lifelong disease and for ones that end
        // (D80.1 holds common variable agammaglobulinemia, D76.1 familial
        // hemophagocytic reticulosis): kept, with the note (seventh review).
        ('D76.1', true), ('D80.1', true), ('D80.8', true), ('D80.9', true),
        ('D84.89', true),
      ]) {
        final current = child([
          _condition(system(code), code, onset: '2025-09-10'),
        ]);
        final r = child([ended(code)]);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        if (measles) {
          expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
        }
        for (final group in ['MR', 'BCG', 'Yellow Fever', 'Rotavirus']) {
          expect(
            _status(r, group),
            _status(current, group),
            reason: '$code $group: ended and current answer the same',
          );
        }
        expect(
          r.patient.clinicalNotes.map((n) => n.code),
          contains('ended-record-still-counts'),
          reason: code,
        );
      }
    });

    test('a transient or acquired one does end', () {
      for (final code in [
        'D80.7', '88714009', '234643002', // of infancy
        'D84.821', // due to drugs
        // Until the sixth review these were held to last. IgA deficiency
        // resolves in some children (PubMed 30269248, 31129864) and IgG
        // subclass deficiency in most (41229043); the others take in
        // secondary or unspecified conditions.
        'D80.2', '190979003', '29260007', 'D80.3', '234546001', //
        'D80.6', '234556002', '234437005', '119250001',
        '763713000', '129643009',
      ]) {
        expect(
          _one(child([ended(code)]), 'Polio').forecastCvxCodes,
          contains('178'),
          reason: code,
        );
      }
      expect(
        _one(
          child([ended('D80.7'), ended('88714009')]),
          'Polio',
        ).forecastCvxCodes,
        contains('178'),
      );
    });

    test('a cancer recorded as occurring with HIV ends; the HIV does not', () {
      // 713718006 Diffuse non-Hodgkin immunoblastic lymphoma with HIV.
      final r = child([ended('713718006')]);
      final on = VaxDate.fromString('2026-04-20');
      bool now(String code) => r.patient.observations.observation!.any(
        (o) => o.observationCode == code && o.isCurrentOn(on),
      );
      expect(now('1072'), isTrue);
      expect(now('1073'), isFalse);
    });

    test('the US Edition of SNOMED is read too, and more drug treatments', () {
      for (final code in [
        '122951000119108', '122901000119109', '123781000119107', //
        '452291000124109', '457721000124104', '128631000119109',
        '456911000124108', // cancers in relapse or spread
        '711131000124107', '455291000124101', '461391000124102', //
        '711121000124109', '140541000119101', // drug treatments
        '1179723002', '1179729003', '1344960004', '72255009',
        '415125002', '1230414002', 'T80.82XA', '472973001',
      ]) {
        final r = child([_condition(system(code), code, onset: '2026-03-10')]);
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
      for (final code in [
        '444231005', '230685009', '267524009', '28975000', //
      ]) {
        final r = child([_condition(system(code), code)]);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
      }
      for (final code in ['50050151000188103', '307762000']) {
        final r = child([_condition(system(code), code)]);
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
      }
    });
  });

  // Found by the sixth outside review, 2027-01-02.
  group('reviewed a sixth time', () {
    final area = _condition(_own, '1012');
    ForecastResult child(List<Map<String, dynamic>> chart) =>
        _who('2025-07-10', '2026-04-20', chart: [...chart, area]);
    String system(String code) => RegExp('^[0-9]{5}').hasMatch(code)
        ? _snomed
        : RegExp('^[0-9]').hasMatch(code)
        ? _own
        : _icd;
    Map<String, dynamic> coding(String code) => {
      'coding': [
        {'system': system(code), 'code': code},
      ],
    };
    const period = {'start': '2025-09-10', 'end': '2026-01-10'};
    Map<String, dynamic> observation(
      Map<String, dynamic> code, {
      Map<String, dynamic>? value,
      Map<String, dynamic> effective = period,
    }) => {
      'resourceType': 'Observation',
      'id': 'o1',
      'status': 'final',
      'code': code,
      'subject': {'reference': 'Patient/p'},
      'effectivePeriod': effective,
      'valueCodeableConcept': ?value,
    };
    Map<String, dynamic> ended(List<String> codes) => {
      ..._condition(_icd, codes.first, onset: '2025-09-10'),
      'code': {
        'coding': [
          for (final c in codes) {'system': system(c), 'code': c},
        ],
      },
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'inactive',
          },
        ],
      },
      'abatementDateTime': '2026-01-10',
    };
    Iterable<String> notes(ForecastResult r) =>
        r.patient.clinicalNotes.map((n) => n.code);

    test('an Observation or Procedure with an end does not end a lifelong '
        'condition either', () {
      for (final code in [
        'B20', 'D83.9', '65880007', '86406008', '62479008', //
        '147', '186', '1072',
      ]) {
        for (final record in [
          observation(coding(code)),
          observation(
            coding(code),
            effective: {'start': '2026-03-10', 'end': '2026-03-10'},
          ),
          {
            'resourceType': 'Procedure',
            'id': 'x1',
            'status': 'completed',
            'code': coding(code),
            'subject': {'reference': 'Patient/p'},
            'performedPeriod': period,
          },
        ]) {
          final r = child([record]);
          final reason = '$code ${record['resourceType']}';
          // HIV infection with no symptoms does not rule out oral polio
          // vaccine; the open record is the comparison.
          final open = child([
            _condition(system(code), code, onset: '2025-09-10'),
          ]);
          for (final group in ['Polio', 'BCG', 'MR', 'Influenza']) {
            expect(
              [_one(r, group).forecastCvxCodes, _status(r, group)],
              [_one(open, group).forecastCvxCodes, _status(open, group)],
              reason: '$reason $group',
            );
          }
          if (!const {'86406008', '186'}.contains(code)) {
            expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: reason);
          }
          expect(
            _status(r, 'BCG'),
            SeriesStatus.contraindicated,
            reason: reason,
          );
          expect(
            notes(r),
            contains('ended-record-still-counts'),
            reason: reason,
          );
        }
      }
      for (final code in ['D80.7', 'D84.821']) {
        final r = child([observation(coding(code))]);
        expect(
          _one(r, 'Polio').forecastCvxCodes,
          contains('178'),
          reason: code,
        );
        expect(notes(r), isNot(contains('ended-record-still-counts')));
      }
    });

    test('each code of a Condition speaks only for itself', () {
      // D71.9 lasts and rules out no measles vaccine; D84.821 does not last.
      final drug = child([
        ended(['D84.821']),
      ]);
      final both = child([
        ended(['D71.9', 'D84.821']),
      ]);
      final alone = child([
        ended(['D71.9']),
      ]);
      expect(_status(drug, 'MR'), SeriesStatus.notComplete);
      expect(_status(alone, 'MR'), SeriesStatus.notComplete);
      expect(_status(both, 'MR'), SeriesStatus.notComplete);
      expect(_one(both, 'Polio').forecastCvxCodes, ['10']);
      // The engine's own code beside a chart code that lasts.
      for (final own in ['003', '1074', '246']) {
        final r = child([
          ended([own, 'D83.9']),
        ]);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: own);
        expect(notes(r), contains('ended-record-still-counts'), reason: own);
      }
    });

    test("the mother's HIV infection is not the child's", () {
      final r = _who(
        '2026-04-10',
        '2026-04-20',
        chart: [_condition(_snomed, '428571000124107')],
      );
      expect(_status(r, 'BCG'), SeriesStatus.notComplete);
      expect(r.vaccineGroupForecasts['Influenza'] ?? const [], isEmpty);
    });

    test('no closed-record note without an ignored end date, or in CDC '
        'mode', () {
      for (final onset in ['2025-09-10', '2026-12-01']) {
        final r = child([_condition(_icd, 'D83.9', onset: onset)]);
        expect(notes(r), isNot(contains('ended-record-still-counts')));
      }
      final cdc = evaluateForForecast(
        Parameters.fromJson({
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p',
                'birthDate': '2025-07-10',
                'gender': 'female',
              },
            },
            {
              'name': 'condition',
              'resource': ended(['D83.9']),
            },
          ],
        }),
      );
      expect(notes(cdc), isNot(contains('ended-record-still-counts')));
    });
  });

  // Found by the seventh outside review, 2027-01-02.
  group('reviewed a seventh time', () {
    final area = _condition(_own, '1012');
    ForecastResult child(List<Map<String, dynamic>> chart) =>
        _who('2025-07-10', '2026-04-20', chart: [...chart, area]);
    Map<String, dynamic> coded(String system, String code) => {
      'coding': [
        {'system': system, 'code': code},
      ],
    };
    const interpretation =
        'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation';
    Map<String, dynamic> observation(
      String system,
      String code, {
      Map<String, dynamic> more = const {},
      String status = 'final',
      String? end = '2026-01-10',
    }) => {
      'resourceType': 'Observation',
      'id': 'o1',
      'status': status,
      'code': coded(system, code),
      'subject': {'reference': 'Patient/p'},
      'effectivePeriod': {'start': '2025-09-10', 'end': ?end},
      ...more,
    };

    test('an Observation answered no asserts nothing, in either mode', () {
      for (final (system, code) in [
        (_snomed, '86406008'), (_icd, 'B20'), (_icd, 'D83.9'), //
        (_own, '186'), (_own, '1072'),
      ]) {
        for (final no in <Map<String, dynamic>>[
          {'valueCodeableConcept': coded(_snomed, '260385009')},
          {'valueCodeableConcept': coded('http://loinc.org', 'LA32-8')},
          {
            'valueCodeableConcept': coded(
              'http://terminology.hl7.org/CodeSystem/v2-0136',
              'N',
            ),
          },
          {'valueBoolean': false},
          {
            'interpretation': [coded(interpretation, 'NEG')],
          },
        ]) {
          for (final end in ['2026-01-10', null]) {
            final r = child([observation(system, code, more: no, end: end)]);
            final reason = '$code $no $end';
            expect(_status(r, 'BCG'), SeriesStatus.notComplete, reason: reason);
            expect(
              _one(r, 'Polio').forecastCvxCodes,
              contains('178'),
              reason: reason,
            );
          }
        }
        final yes = child([
          observation(system, code, more: {'valueBoolean': true}),
        ]);
        expect(_status(yes, 'BCG'), SeriesStatus.contraindicated, reason: code);
      }
      List<String?> cdc(Map<String, dynamic> more) {
        setForecastMode(ForecastMode.cdc);
        return [
          for (final o in evaluateForForecast(
            Parameters.fromJson({
              'resourceType': 'Parameters',
              'parameter': [
                {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
                {
                  'name': 'patient',
                  'resource': {
                    'resourceType': 'Patient',
                    'id': 'p',
                    'birthDate': '2025-07-10',
                    'gender': 'female',
                  },
                },
                {
                  'name': 'observation',
                  'resource': observation(_snomed, '86406008', more: more),
                },
              ],
            }),
          ).patient.observations.observation!)
            o.observationCode,
        ];
      }

      expect(cdc({'valueBoolean': true}), contains('186'));
      expect(cdc({'valueBoolean': false}), isNot(contains('186')));
    });

    test("an infant's positive HIV test ends with its record", () {
      final r = child([
        observation(
          'http://loinc.org',
          '75325-1',
          more: {'valueCodeableConcept': coded(_snomed, '165816005')},
        ),
      ]);
      expect(_status(r, 'BCG'), SeriesStatus.notComplete);
      final current = child([
        observation(
          'http://loinc.org',
          '75325-1',
          more: {'valueCodeableConcept': coded(_snomed, '165816005')},
          end: null,
        ),
      ]);
      expect(_status(current, 'BCG'), SeriesStatus.contraindicated);
    });

    test('a value that names a lifelong condition lasts; a preliminary '
        'record does not outlast its end', () {
      final value = {'valueCodeableConcept': coded(_snomed, '65880007')};
      final r = child([
        observation('http://loinc.org', '75325-1', more: value),
      ]);
      expect(_status(r, 'MR'), SeriesStatus.contraindicated);
      final preliminary = child([
        observation(_icd, 'B20', status: 'preliminary'),
      ]);
      expect(_status(preliminary, 'MR'), SeriesStatus.notComplete);
    });

    test("a lifelong chart code stands beside the engine's own code, and "
        'only for what it names', () {
      Map<String, dynamic> pair(String own, String code) => {
        ..._condition(_icd, code, onset: '2025-09-10'),
        'code': {
          'coding': [
            {'system': _own, 'code': own},
            {'system': _icd, 'code': code},
          ],
        },
        'clinicalStatus': coded(
          'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'inactive',
        ),
        'abatementDateTime': '2026-01-10',
      };
      for (final own in ['003', '146', '246', '1022', '1073', '1074', '1075']) {
        final r = child([pair(own, 'D83.9')]);
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: own);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: own);
      }
      // 155 says the HIV is not severe (CDC's case 2024-UC-0013 pairs them).
      expect(
        _status(child([pair('155', 'B20')]), 'MR'),
        SeriesStatus.notComplete,
      );
      for (final own in ['003', '246', '1074']) {
        final r = child([pair(own, 'Z21')]);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated, reason: own);
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: own);
      }
    });

    test('an ended record beside an open one shows no note', () {
      final r = child([
        observation(_icd, 'D83.9'),
        _condition(_icd, 'D83.9', onset: '2025-09-10'),
      ]);
      expect(
        r.patient.clinicalNotes.map((n) => n.code),
        isNot(contains('ended-record-still-counts')),
      );
      expect(_status(r, 'MR'), SeriesStatus.contraindicated);
    });
  });

  // Found by the eighth outside review, 2027-01-02.
  group('reviewed an eighth time', () {
    final area = _condition(_own, '1012');
    Map<String, dynamic> coded(String? system, String code, [String? text]) => {
      'coding': [
        {'system': ?system, 'code': code, 'display': ?text},
      ],
    };
    const flag =
        'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation';
    Map<String, dynamic> observation(
      String system,
      String code, [
      Map<String, dynamic> more = const {},
      Map<String, dynamic> effective = const {
        'effectiveDateTime': '2026-02-10',
      },
    ]) => {
      'resourceType': 'Observation',
      'id': 'o$code',
      'status': 'final',
      'code': coded(system, code),
      'subject': {'reference': 'Patient/p'},
      ...effective,
      ...more,
    };
    const closed = {
      'effectivePeriod': {'start': '2025-09-10', 'end': '2026-01-10'},
    };
    final negativeFlag = {
      'interpretation': [coded(flag, 'NEG')],
    };
    Set<String?> asserted(
      Map<String, dynamic> record, {
      ForecastMode mode = ForecastMode.cdc,
    }) {
      setForecastMode(mode);
      return {
        for (final o in evaluateForForecast(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p',
                  'birthDate': '1996-07-10',
                  'gender': 'female',
                },
              },
              {'name': 'observation', 'resource': record},
            ],
          }),
          mode: mode,
        ).patient.observations.observation!)
          o.observationCode,
      };
    }

    test('a positive HIV test lasts unless made before 18 months', () {
      final positive = {'valueCodeableConcept': coded(_snomed, '165816005')};
      for (final (born, status) in [
        ('2025-07-10', SeriesStatus.notComplete), // 2 months at the test
        // The Observation ends 2026-01-10; the Condition is over that day,
        // so its last day is the 9th.
        ('2024-07-11', SeriesStatus.notComplete), // one day under 18 months
        ('2024-07-09', SeriesStatus.contraindicated), // 18 months
        ('2012-07-10', SeriesStatus.contraindicated),
      ]) {
        for (final record in [
          observation('http://loinc.org', '75325-1', positive, closed),
          {
            ..._condition(_snomed, '165816005', onset: '2025-09-10'),
            'clinicalStatus': coded(
              'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'inactive',
            ),
            'abatementDateTime': '2026-01-10',
          },
        ]) {
          final r = _who(born, '2026-04-20', chart: [record, area]);
          expect(
            _status(r, 'BCG'),
            status,
            reason: '$born ${record['resourceType']}',
          );
        }
      }
    });

    test('an own code that states the severity is not widened, and lasts '
        'with the chart code beside it', () {
      for (final (own, code) in [
        ('146', 'D80.1'), ('146', 'D80.9'), ('149', 'D84.89'), //
        ('151', 'D84.89'), ('152', 'D84.89'),
      ]) {
        for (final ended in [false, true]) {
          final r = _who(
            '2025-07-10',
            '2026-04-20',
            chart: [
              {
                ..._condition(_icd, code, onset: '2025-09-10'),
                'code': {
                  'coding': [
                    {'system': _own, 'code': own},
                    {'system': _icd, 'code': code},
                  ],
                },
                if (ended) ...{
                  'clinicalStatus': coded(
                    'http://terminology.hl7.org/CodeSystem/condition-clinical',
                    'inactive',
                  ),
                  'abatementDateTime': '2026-01-10',
                },
              },
              area,
            ],
          );
          final reason = '$own $code ended: $ended';
          expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: reason);
          expect(
            _status(r, 'Rotavirus'),
            isNot(SeriesStatus.contraindicated),
            reason: reason,
          );
          expect(
            _status(r, 'BCG'),
            SeriesStatus.contraindicated,
            reason: reason,
          );
          expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: reason);
        }
      }
    });

    test('every way of saying no is read, in both modes', () {
      const loinc = 'http://loinc.org';
      final noes = <Map<String, dynamic>>[
        for (final c in [
          '260385009', '260415000', '131194007', '2667000', //
          '410516002', '410594000', '373067005', '60001007', '165815009',
        ])
          {'valueCodeableConcept': coded(_snomed, c)},
        for (final c in [
          'LA32-8', 'LA6577-6', 'LA11883-8', 'LA9634-2', //
          'LA15256-3', 'LA26683-5',
        ])
          {'valueCodeableConcept': coded(loinc, c)},
        for (final (system, c) in [
          ('http://terminology.hl7.org/CodeSystem/v2-0136', 'N'),
          ('http://terminology.hl7.org/CodeSystem/v2-0532', 'NP'),
          ('urn:oid:2.16.840.1.113883.12.136', 'N'),
          (null, 'N'),
        ])
          {'valueCodeableConcept': coded(system, c)},
        {'valueCodeableConcept': coded('http://local', 'X1', 'No')},
        for (final t in [
          'No',
          'Negative',
          'not detected',
          'Non-reactive',
          'N',
        ]) ...[
          {'valueString': t},
          {
            'valueCodeableConcept': {'text': t},
          },
        ],
        {'valueBoolean': false},
        for (final (system, c) in [
          (flag, 'NEG'), (flag, 'ND'), (flag, 'NR'), //
          ('urn:oid:2.16.840.1.113883.5.83', 'NEG'),
          ('urn:oid:2.16.840.1.113883.12.78', 'NEG'),
        ])
          {
            'interpretation': [coded(system, c)],
          },
      ];
      for (final no in noes) {
        for (final mode in ForecastMode.values) {
          expect(
            asserted(observation(_snomed, '86406008', no), mode: mode),
            isNot(contains('186')),
            reason: '$mode $no',
          );
        }
        expect(
          asserted(observation(_snomed, '77386006', no)),
          isNot(contains('007')),
          reason: 'pregnancy $no',
        );
      }
    });

    test('a yes, an unknown or a sentence is not a no, and a negative flag '
        'does not undo a yes', () {
      final answers = <Map<String, dynamic>>[
        {},
        {'valueBoolean': true},
        {'valueCodeableConcept': coded(_snomed, '10828004')},
        {
          'valueCodeableConcept': coded(
            'http://terminology.hl7.org/CodeSystem/v2-0532',
            'Y',
          ),
        },
        {
          'valueCodeableConcept': coded(
            'http://terminology.hl7.org/CodeSystem/v2-0532',
            'UNK',
          ),
        },
        {'valueString': 'Yes'},
      ];
      for (final answer in answers) {
        for (final mode in ForecastMode.values) {
          for (final more in [
            answer,
            // Unknown with a negative result is a no (ninth review).
            if (answer.isNotEmpty && !'$answer'.contains('UNK'))
              {...answer, ...negativeFlag},
          ]) {
            expect(
              asserted(observation(_snomed, '86406008', more), mode: mode),
              contains('186'),
              reason: '$mode $more',
            );
          }
        }
      }
      expect(
        asserted(
          observation(_snomed, '86406008', {
            'valueString': 'No change since the last visit',
          }),
        ),
        contains('186'),
      );
    });

    test('a negative test is what 243 and 074 state; only a plain no denies '
        'them', () {
      for (final own in ['243', '074']) {
        for (final (more, holds) in [
          (negativeFlag, true),
          ({'valueCodeableConcept': coded(_snomed, '260415000')}, true),
          ({'valueString': 'Negative'}, true),
          ({'valueString': 'No'}, false),
          ({'valueBoolean': false}, false),
          ({'valueCodeableConcept': coded(_snomed, '373067005')}, false),
        ]) {
          expect(
            asserted(observation(_own, own, more)).contains(own),
            holds,
            reason: '$own $more',
          );
        }
      }
    });

    test('a transplant date answered no is still a transplant date record', () {
      expect(
        asserted(observation(_own, '171', {'valueBoolean': false})),
        contains('171'),
      );
    });
  });

  // Found by the ninth outside review, 2027-01-02.
  group('reviewed a ninth time', () {
    final area = _condition(_own, '1012');
    const flag =
        'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation';
    Map<String, dynamic> concept(
      String? system,
      String? code, [
      String? display,
    ]) => {
      'coding': [
        {'system': ?system, 'code': ?code, 'display': ?display},
      ],
    };
    Set<String?> asserted(
      String system,
      String code,
      Map<String, dynamic> more, {
      ForecastMode mode = ForecastMode.cdc,
    }) {
      setForecastMode(mode);
      return {
        for (final o in evaluateForForecast(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p',
                  'birthDate': '1996-07-10',
                  'gender': 'female',
                },
              },
              {
                'name': 'observation',
                'resource': {
                  'resourceType': 'Observation',
                  'id': 'o',
                  'status': 'final',
                  'code': concept(system, code),
                  'subject': {'reference': 'Patient/p'},
                  'effectiveDateTime': '2026-02-10',
                  ...more,
                },
              },
            ],
          }),
          mode: mode,
        ).patient.observations.observation!)
          o.observationCode,
      };
    }

    void expectPregnantAndHiv(
      Map<String, dynamic> more, {
      required bool holds,
    }) {
      for (final mode in ForecastMode.values) {
        for (final (code, own) in [('77386006', '007'), ('86406008', '186')]) {
          expect(
            asserted(_snomed, code, more, mode: mode).contains(own),
            holds,
            reason: '$mode $code $more',
          );
        }
      }
    }

    Map<String, dynamic> both(String own, String system, String code) => {
      ..._condition(system, code, onset: '2026-02-01'),
      'code': {
        'coding': [
          {'system': _own, 'code': own},
          {'system': system, 'code': code},
        ],
      },
    };

    test('no own code makes a record less safe than its chart code alone', () {
      const groups = ['MR', 'Rotavirus', 'BCG', 'Polio'];
      for (final (system, code) in [
        (_snomed, '31323000'), // severe combined immunodeficiency
        (_snomed, '111584000'), // reticular dysgenesis
        (_icd, 'D82.1'), (_icd, 'D83.9'), (_icd, 'D81.9'), (_icd, 'B20'), //
      ]) {
        ForecastResult on(Map<String, dynamic> record) =>
            _who('2026-01-25', '2026-04-20', chart: [record, area]);
        final alone = on(_condition(system, code, onset: '2026-02-01'));
        for (final own in [
          '145', '146', '147', '148', '149', //
          '150', '151', '152', '153', '1076',
        ]) {
          final r = on(both(own, system, code));
          for (final group in groups) {
            if (_status(alone, group) == SeriesStatus.contraindicated) {
              expect(
                _status(r, group),
                SeriesStatus.contraindicated,
                reason: '$own beside $code, $group',
              );
            }
          }
          if (_one(alone, 'Polio').forecastCvxCodes.join() == '10') {
            expect(_one(r, 'Polio').forecastCvxCodes, [
              '10',
            ], reason: '$own beside $code');
          }
        }
      }
    });

    test('155 is not overruled by an AIDS code, but is by severe combined '
        'immunodeficiency', () {
      ForecastResult on(Map<String, dynamic> record) =>
          _who('2025-07-10', '2026-04-20', chart: [record, area]);
      for (final (system, code) in [(_snomed, '62479008'), (_icd, 'B20')]) {
        expect(
          _status(on(both('155', system, code)), 'MR'),
          SeriesStatus.notComplete,
          reason: code,
        );
      }
      expect(
        _status(on(both('155', _snomed, '31323000')), 'MR'),
        SeriesStatus.contraindicated,
      );
    });

    test('BCG is withheld for HIV called not severe, alone or with an AIDS '
        'code', () {
      // IIP Table 1.20 allows BCG on treatment, clinically well AND stable;
      // 155 says only the last.
      for (final record in [
        _condition(_own, '155', onset: '2026-02-01'),
        both('155', _snomed, '62479008'),
      ]) {
        final r = _who('2025-07-10', '2026-04-20', chart: [record, area]);
        expect(_status(r, 'BCG'), SeriesStatus.contraindicated);
        expect(_status(r, 'MR'), SeriesStatus.notComplete);
      }
    });

    test('an interpretation of N is Normal, not no', () {
      for (final more in <Map<String, dynamic>>[
        {
          'interpretation': [
            {'text': 'N'},
          ],
        },
        {
          'interpretation': [concept(null, 'N')],
        },
        {
          'interpretation': [concept(null, 'N', 'Normal')],
        },
        {
          'interpretation': [concept(flag, 'N', 'N')],
        },
        {
          'valueString': 'Pregnant 12 weeks',
          'interpretation': [concept(null, 'N')],
        },
      ]) {
        expectPregnantAndHiv(more, holds: true);
      }
    });

    test('a value that says neither yes nor no leaves it to the flag', () {
      for (final value in <Map<String, dynamic>>[
        {'valueCodeableConcept': concept('http://local', 'X', 'Qual result')},
        {'valueCodeableConcept': concept('http://loinc.org', 'LA4489-6')},
        {
          'valueCodeableConcept': {'text': 'Negative for antibodies'},
        },
        {'valueString': 'NEG (-)'},
        {
          'valueQuantity': {'value': 0.1},
        },
      ]) {
        expectPregnantAndHiv(value, holds: true);
        for (final negative in [
          concept(flag, 'NEG'),
          concept(null, 'NEG'),
          {'text': 'Negative'},
        ]) {
          expectPregnantAndHiv({
            ...value,
            'interpretation': [negative],
          }, holds: false);
        }
      }
      expectPregnantAndHiv({
        'valueCodeableConcept': {'text': 'None detected'},
      }, holds: false);
      expectPregnantAndHiv({'valueString': 'Not-detected'}, holds: false);
    });

    test('where the parts of a value disagree, the condition stands', () {
      for (final value in <Map<String, dynamic>>[
        {
          'coding': [
            {'system': _snomed, 'code': '10828004'},
            {'code': 'N'},
          ],
        },
        {
          'coding': [
            {'system': _snomed, 'code': '10828004'},
          ],
          'text': 'No',
        },
        {
          'coding': [
            {'code': 'N'},
          ],
          'text': 'Yes',
        },
      ]) {
        expectPregnantAndHiv({'valueCodeableConcept': value}, holds: true);
      }
      expect(
        asserted('http://loinc.org', '82810-3', {
          'valueCodeableConcept': {
            'coding': [
              {'system': _snomed, 'code': '77386006'},
              {'code': 'N'},
            ],
          },
        }),
        contains('007'),
      );
    });

    test('the last day of a positive HIV record decides the 18 months', () {
      for (final (born, onset, end, recorded, status) in [
        // 2 months to 30 months of age: it stood past 18 months.
        (
          '2023-07-10',
          '2023-09-10',
          '2026-01-10',
          null,
          SeriesStatus.contraindicated,
        ),
        // Over at 16 months, entered at 18.
        (
          '2024-03-10',
          null,
          '2025-07-10',
          '2025-10-01',
          SeriesStatus.notComplete,
        ),
        // A year alone may be past 18 months.
        ('2023-07-20', '2025', '2025', null, SeriesStatus.contraindicated),
      ]) {
        final record = {
          ..._condition(_snomed, '165816005'),
          'onsetDateTime': ?onset,
          'recordedDate': ?recorded,
          'abatementDateTime': end,
          'clinicalStatus': concept(
            'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'inactive',
          ),
        };
        if (onset == null) record.remove('onsetDateTime');
        expect(
          _status(_who(born, '2026-04-20', chart: [record, area]), 'BCG'),
          status,
          reason: '$born $onset $end $recorded',
        );
      }
    });
  });

  // Found by the tenth outside review, 2027-01-02.
  group('reviewed a tenth time', () {
    final area = _condition(_own, '1012');
    const flag =
        'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation';
    const loinc = 'http://loinc.org';
    Map<String, dynamic> coding(
      String? system,
      String? code, [
      String? display,
    ]) => {'system': ?system, 'code': ?code, 'display': ?display};
    Map<String, dynamic> concept(
      String? system,
      String? code, [
      String? display,
    ]) => {
      'coding': [coding(system, code, display)],
    };
    Set<String?> asserted(
      String system,
      String code,
      Map<String, dynamic> more,
      ForecastMode mode,
    ) {
      setForecastMode(mode);
      return {
        for (final o in evaluateForForecast(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p',
                  'birthDate': '1996-07-10',
                  'gender': 'female',
                },
              },
              {
                'name': 'observation',
                'resource': {
                  'resourceType': 'Observation',
                  'id': 'o',
                  'status': 'final',
                  'code': concept(system, code),
                  'subject': {'reference': 'Patient/p'},
                  'effectiveDateTime': '2026-02-10',
                  ...more,
                },
              },
            ],
          }),
          mode: mode,
        ).patient.observations.observation!)
          o.observationCode,
      };
    }

    ForecastResult on(Map<String, dynamic> record) =>
        _who('2026-01-25', '2026-04-20', chart: [record, area]);
    Map<String, dynamic> both(
      String own,
      String system,
      String code, {
      String? end,
    }) => {
      ..._condition(system, code, onset: '2026-02-01'),
      'code': {
        'coding': [coding(_own, own), coding(system, code)],
      },
      if (end != null) ...{
        'clinicalStatus': concept(
          'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'inactive',
        ),
        'abatementDateTime': end,
      },
    };

    test('pregnancy status answered Pregnant is a pregnancy', () {
      for (final mode in ForecastMode.values) {
        for (final (value, holds) in <(Map<String, dynamic>, bool)>[
          // The answer list IPS binds (LL4129-4).
          ({'valueCodeableConcept': concept(loinc, 'LA15173-0')}, true),
          ({'valueCodeableConcept': concept(loinc, 'LA26683-5')}, false),
          ({'valueCodeableConcept': concept(loinc, 'LA4489-6')}, false),
          ({'valueCodeableConcept': concept(_snomed, '77386006')}, true),
          (
            {
              'valueCodeableConcept': {'text': 'Pregnant'},
            },
            true,
          ),
          ({'valueString': 'Pregnant'}, true),
          ({'valueBoolean': true}, true),
          ({'valueBoolean': false}, false),
          ({}, false),
        ]) {
          expect(
            asserted(loinc, '82810-3', value, mode).contains('007'),
            holds,
            reason: '$mode $value',
          );
        }
      }
    });

    test('every published yes beats a negative flag; N shown as Normal is '
        'not no', () {
      final negative = {
        'interpretation': [concept(flag, 'NEG')],
      };
      for (final mode in ForecastMode.values) {
        for (final c in [
          for (final code in ['POS', 'DET', 'RR']) coding(flag, code),
          for (final code in ['POS', 'DET', 'RR'])
            coding('http://terminology.hl7.org/CodeSystem/v2-0078', code),
          for (final code in [
            '10828004', '260373001', '11214006', '52101004', //
            '410515003', '410605003', '410592001', '373066001',
          ])
            coding(_snomed, code),
          for (final code in [
            'LA33-6', 'LA6576-8', 'LA11882-0', 'LA9633-4', 'LA15255-5', //
          ])
            coding(loinc, code),
        ]) {
          expect(
            asserted(_snomed, '86406008', {
              'valueCodeableConcept': {
                'coding': [
                  c,
                  {'code': 'N'},
                ],
              },
              ...negative,
            }, mode),
            contains('186'),
            reason: '$mode $c',
          );
        }
        for (final c in [
          coding(null, 'N', 'Normal'), coding(null, 'N', 'Not known'), //
          coding('http://local', 'N'),
        ]) {
          expect(
            asserted(_snomed, '86406008', {
              'valueCodeableConcept': {
                'coding': [c],
              },
            }, mode),
            contains('186'),
            reason: '$mode $c',
          );
        }
      }
    });

    test('more ways of saying no', () {
      for (final mode in ForecastMode.values) {
        for (final more in <Map<String, dynamic>>[
          {'valueCodeableConcept': concept('http://local', 'NEG')},
          {'valueCodeableConcept': concept(_snomed, '260413007')},
          {'valueCodeableConcept': concept(loinc, 'LA137-2')},
          for (final i in [
            {'text': 'No'},
            concept(null, 'X', 'No'),
            concept(null, 'ND'),
            concept(null, 'NR'),
          ])
            {
              'interpretation': [i],
            },
        ]) {
          expect(
            asserted(_snomed, '86406008', more, mode),
            isNot(contains('186')),
            reason: '$mode $more',
          );
        }
      }
    });

    test('which codes give way to an own code', () {
      for (final (system, code) in [
        (_icd, 'D80.1'), (_icd, 'D80.8'), (_icd, 'D80.9'), //
        (_icd, 'D84.8'), (_icd, 'D84.89'), (_icd, 'D84.9'),
        (_snomed, '58606001'), (_snomed, '36138009'),
        (_snomed, '267460002'), (_snomed, '363265005'),
        (_snomed, '363040003'), (_snomed, '119250001'),
        (_snomed, '103075007'), (_snomed, '402791005'),
        (_snomed, '234532001'), (_snomed, '71922006'),
        (_snomed, '370388006'),
      ]) {
        final r = on(both('146', system, code));
        expect(_status(r, 'MR'), SeriesStatus.notComplete, reason: code);
        expect(
          _status(r, 'Rotavirus'),
          isNot(SeriesStatus.contraindicated),
          reason: code,
        );
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
      // Combined and cellular defects do not.
      for (final (system, code) in [
        (_icd, 'D82.9'), (_icd, 'D81.30'), (_icd, 'D81.9'), //
        (_snomed, '442459007'),
      ]) {
        final alone = on(_condition(system, code, onset: '2026-02-01'));
        final r = on(both('146', system, code));
        for (final group in ['MR', 'Rotavirus']) {
          if (_status(alone, group) == SeriesStatus.contraindicated) {
            expect(
              _status(r, group),
              SeriesStatus.contraindicated,
              reason: '$code $group',
            );
          }
        }
      }
    });

    test('155 beside a general code: an antibody deficiency is a second '
        'disease, immunodeficiency is not', () {
      for (final code in ['D80.1', 'D80.8', 'D80.9', 'D84.8', 'D84.89']) {
        final r = on(both('155', _icd, code));
        expect(_status(r, 'MR'), SeriesStatus.contraindicated, reason: code);
        expect(_one(r, 'Polio').forecastCvxCodes, ['10'], reason: code);
      }
      for (final (system, code) in [
        (_icd, 'D84.9'), (_snomed, '234532001'), //
        (_snomed, '370388006'), (_snomed, '71922006'),
      ]) {
        expect(
          _status(on(both('155', system, code)), 'MR'),
          SeriesStatus.notComplete,
          reason: code,
        );
      }
    });

    test('a leukemia beside the own code for cancer still counts', () {
      for (final own in ['198', '189', '186', '155']) {
        expect(
          _status(on(both(own, _snomed, '93143009')), 'MR'),
          SeriesStatus.contraindicated,
          reason: own,
        );
      }
    });

    test('HIV beside 146 does not make the antibody deficiency last', () {
      for (final code in ['O98.711', 'B97.35']) {
        expect(
          _one(
            on(both('146', _icd, code, end: '2026-03-10')),
            'Polio',
          ).forecastCvxCodes,
          isNot(['10']),
          reason: code,
        );
      }
    });
  });

  // Found by the eleventh outside review, 2027-01-02.
  group('reviewed an eleventh time', () {
    final area = _condition(_own, '1012');
    Map<String, dynamic> concept(List<(String?, String, String?)> codings) => {
      'coding': [
        for (final (system, code, display) in codings)
          {'system': ?system, 'code': code, 'display': ?display},
      ],
    };
    Map<String, dynamic> allergy(
      List<(String?, String, String?)> codings, {
      bool rash = false,
    }) => {
      'resourceType': 'AllergyIntolerance',
      'id': 'a',
      'clinicalStatus': concept([
        (
          'http://terminology.hl7.org/CodeSystem/allergyintolerance-clinical',
          'active',
          null,
        ),
      ]),
      'code': concept(codings),
      'patient': {'reference': 'Patient/p'},
      if (rash)
        'reaction': [
          {
            'manifestation': [
              concept([(_snomed, '271807003', null)]),
            ],
            'severity': 'mild',
          },
        ],
    };
    Map<String, dynamic> condition(
      List<(String?, String, String?)> codings, {
      String? status,
      String? end,
    }) => {
      ..._condition(_snomed, '1', onset: '2026-02-01'),
      'code': concept(codings),
      if (status != null)
        'clinicalStatus': concept([
          (
            'http://terminology.hl7.org/CodeSystem/condition-clinical',
            status,
            null,
          ),
        ]),
      'abatementDateTime': ?end,
    };
    const groups = ['MR', 'MMR', 'Rotavirus', 'BCG', 'HepB', 'Yellow Fever'];
    Set<String> blocked(Map<String, dynamic> record, {String? born}) {
      final r = _who(born ?? '2025-07-10', '2026-04-20', chart: [record, area]);
      return {
        for (final g in groups)
          if ((r.vaccineGroupForecasts[g] ?? const []).any(
            (f) => f.status == SeriesStatus.contraindicated,
          ))
            g,
      };
    }

    test('an own code does not lift the allergy severity rules for the chart '
        'code beside it', () {
      for (final (own, system, code) in [
        ('101', _snomed, '294468006'), ('101', _snomed, '294847001'), //
        ('110', 'http://hl7.org/fhir/sid/cvx', '03'),
      ]) {
        final a = (_own, own, null);
        final b = (system, code, null);
        for (final make in [
          allergy,
          (List<(String?, String, String?)> c) => allergy(c, rash: true),
          condition,
        ]) {
          expect(blocked(make([a, b])), {
            ...blocked(make([a])),
            ...blocked(make([b])),
          }, reason: '$own beside $code');
        }
      }
    });

    test('a leukemia in remission is not current beside an own code', () {
      for (final own in ['198', '186', '189']) {
        for (final (system, code) in [
          (_snomed, '93143009'),
          (_icd, 'C81.90'),
        ]) {
          final r = blocked(
            condition([
              (_own, own, null),
              (system, code, null),
            ], status: 'remission'),
            born: '2020-07-10',
          );
          expect(r, isNot(contains('MR')), reason: '$own $code');
        }
      }
    });

    test('an own code for a vaccine reaction counts beside the vaccine', () {
      final r = blocked({
        'resourceType': 'Observation',
        'id': 'o',
        'status': 'final',
        'code': concept([
          (_own, '091', null),
          ('http://hl7.org/fhir/sid/cvx', '04', null),
        ]),
        'subject': {'reference': 'Patient/p'},
        'effectiveDateTime': '2026-02-10',
      });
      expect(r, contains('MR'));
    });

    test('a code that says no denies when its display says neither', () {
      for (final mode in ForecastMode.values) {
        setForecastMode(mode);
        for (final (code, display, no) in [
          ('NEG', 'Negative (qualifier value)', true),
          ('NEG', 'HIV negative', true),
          ('NO', 'No HIV infection', true),
          ('N', 'Normal', false),
          ('NEG', 'Positive', false),
        ]) {
          expect(
            observationSaysNo(
              Observation.fromJson({
                'resourceType': 'Observation',
                'status': 'final',
                'code': concept([(_snomed, '86406008', null)]),
                'valueCodeableConcept': concept([(null, code, display)]),
              }),
            ),
            no,
            reason: '$mode $code $display',
          );
        }
      }
    });

    // The rule itself, for every pair: a record with an own code and a chart
    // code says what the two say in records of their own, less the exceptions
    // recordParts names.
    test('every own code beside every kind of chart code reads as two '
        'records', () {
      setForecastMode(ForecastMode.who);
      final birth = VaxDate(2025, 7, 10);
      const severity = {
        '145', '146', '147', '148', '149', //
        '150', '151', '152', '153', '1076',
      };
      const primary = {
        'D80.1', 'D80.8', 'D80.9', 'D84.8', 'D84.89', '58606001', //
        '36138009', '363040003', '267460002', '119250001', '363265005',
        '103075007', '402791005',
      };
      const any = {'D84.9', '234532001', '71922006', '370388006'};
      final own = [
        for (final o in activeScheduleData.observations!.observation!)
          o.observationCode!,
      ];
      // One chart code for each set of observations a code asserts, by system.
      final kinds = <String, (String, String)>{};
      for (final map in [
        for (final e in observationConceptMap.entries) (e.key, e.value.keys),
        for (final e in whoObservationCodes.entries) (e.key, e.value.keys),
        for (final e in whoLastingCodes.entries) (e.key, e.value),
      ]) {
        for (final code in map.$2) {
          final found = observationsFromCodeableConcept(
            CodeableConcept(
              coding: [Coding(system: FhirUri(map.$1), code: FhirCode(code))],
            ),
          );
          if (found.isEmpty) continue;
          final lasting = found.any((o) => o.endIgnored);
          final key = [
            map.$1,
            lasting,
            for (final o in found) o.observationCode,
            if (primary.contains(code) || any.contains(code)) code,
          ].join('|');
          kinds.putIfAbsent(key, () => (map.$1, code));
        }
      }
      expect(own, contains('101'));
      expect(kinds.length, greaterThan(150));

      var compared = 0;
      for (final o in own) {
        for (final (system, code) in kinds.values) {
          final a = (_own, o, null);
          final b = (system, code, null);
          final drop =
              severity.contains(o) &&
                  (primary.contains(code) || any.contains(code)) ||
              o == '155' && any.contains(code);
          final without = o == '155' ? {'154', '1072'} : <String>{};
          Set<String> ofCondition(Map<String, dynamic> json) => {
            for (final v in conditionObservationVerdicts(
              Condition.fromJson(json),
              birth,
            ))
              '${v.observation.observationCode} ${v.assertion}',
          };
          Set<String> ofAllergy(Map<String, dynamic> json) => {
            for (final v in allergyObservationVerdicts(
              AllergyIntolerance.fromJson(json),
            ))
              '${v.observation.observationCode} ${v.assertion}',
          };
          // An observation met in either record is met.
          Set<String> settle(Set<String> verdicts) => {
            for (final v in verdicts)
              if (!v.endsWith('verify') ||
                  !verdicts.contains(
                    '${v.split(' ').first} ${AllergyAssertion.met}',
                  ))
                v,
          };
          for (final (read, make) in [
            (ofCondition, condition),
            (
              ofCondition,
              (List<(String?, String, String?)> c) =>
                  condition(c, status: 'remission'),
            ),
            (
              ofAllergy,
              (List<(String?, String, String?)> c) => allergy(c, rash: true),
            ),
          ]) {
            final expected = {
              ...read(make([a])),
              if (!drop)
                for (final v in read(make([b])))
                  if (!without.contains(v.split(' ').first)) v,
            };
            final got = read(make([a, b]));
            if (settle(got).length != settle(expected).length ||
                !settle(got).containsAll(settle(expected))) {
              fail('$o beside $system $code: $got, apart: $expected');
            }
            compared++;
          }
        }
      }
      expect(compared, greaterThan(40000));
    });
  });

  // Found by the twelfth outside review, 2027-01-02.
  group('reviewed a twelfth time', () {
    Map<String, dynamic> concept(List<(String?, String, String?)> codings) => {
      'coding': [
        for (final (system, code, display) in codings)
          {'system': ?system, 'code': code, 'display': ?display},
      ],
    };
    const cvx = 'http://hl7.org/fhir/sid/cvx';
    const phin = 'urn:oid:2.16.840.1.114222.4.5.274';
    ForecastResult run(
      ForecastMode mode,
      List<Map<String, dynamic>> chart, {
      String born = '1998-01-01',
    }) {
      setForecastMode(mode);
      return evaluateForForecast(
        Parameters.fromJson({
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p',
                'birthDate': born,
                'gender': 'female',
              },
            },
            for (final r in chart)
              {
                'name': (r['resourceType']! as String).toLowerCase(),
                'resource': r,
              },
          ],
        }),
        mode: mode,
      );
    }

    Set<String?> observed(ForecastResult r) => {
      for (final o in r.patient.observations.observation!) o.observationCode,
    };
    Map<String, dynamic> record(
      String type,
      List<(String?, String, String?)> codings, [
      Map<String, dynamic> more = const {},
    ]) => {
      'resourceType': type,
      'id': 'r',
      'status': type == 'Procedure' ? 'completed' : 'final',
      'code': concept(codings),
      'subject': {'reference': 'Patient/p'},
      if (type == 'Procedure')
        'performedDateTime': '2026-02-10'
      else
        'effectiveDateTime': '2026-02-10',
      ...more,
    };

    test('a dose given is no reaction beside an own code the mode does not '
        'list', () {
      for (final type in ['Procedure', 'Observation']) {
        for (final own in ['1012', '1072', '999', '91']) {
          for (final vaccine in ['03', '94', '20', '08', '133']) {
            final r = run(ForecastMode.cdc, [
              record(type, [(_own, own, null), (cvx, vaccine, null)]),
            ], born: '2025-01-10');
            expect(observed(r), isEmpty, reason: '$type $own $vaccine');
          }
        }
        // 091 is the reaction itself.
        for (final mode in ForecastMode.values) {
          expect(
            observed(
              run(mode, [
                record(type, [(_own, '091', null), (cvx, '03', null)]),
              ], born: '2025-01-10'),
            ),
            {'091'},
            reason: '$mode $type',
          );
        }
      }
    });

    test('a passing fever in the record does not date the other codes', () {
      for (final mode in ForecastMode.values) {
        for (final (system, code, expected) in [
          (_own, '154', '154'), (_own, '145', '145'), (_icd, 'B20', '186'), //
        ]) {
          final r = run(mode, [
            {
              ..._condition(system, code, onset: '2026-03-01'),
              'code': concept([(system, code, null), (phin, 'VXC23', null)]),
            },
          ]);
          final o = r.patient.observations.observation!.singleWhere(
            (o) => o.observationCode == expected,
            orElse: () => fail('$mode $code: no $expected'),
          );
          expect(o.period?.end, isNull, reason: '$mode $code');
        }
      }
      expect(
        _status(
          run(ForecastMode.cdc, [
            {
              ..._condition(_own, '154', onset: '2026-03-01'),
              'code': concept([(_own, '154', null), (phin, 'VXC23', null)]),
            },
          ]),
          'MMR',
        ),
        SeriesStatus.contraindicated,
      );
    });

    test('a pregnancy code beside an unanswered pregnancy question stands', () {
      for (final mode in ForecastMode.values) {
        for (final (system, code) in [(_own, '007'), (_snomed, '77386006')]) {
          final codes = [
            (system, code, null),
            ('http://loinc.org', '82810-3', null),
          ];
          expect(
            observed(run(mode, [record('Observation', codes)])),
            contains('007'),
            reason: '$mode $code',
          );
          expect(
            observed(
              run(mode, [
                record('Observation', codes, {'valueBoolean': false}),
              ]),
            ),
            isNot(contains('007')),
            reason: '$mode $code, no',
          );
        }
      }
    });

    test('a code of no with words that contradict it is not a no', () {
      for (final (code, display) in [
        ('NEG', 'HIV positive'), ('NO', 'Not obtained'), //
      ]) {
        expect(
          observed(
            run(ForecastMode.cdc, [
              record(
                'Observation',
                [(_snomed, '86406008', null)],
                {
                  'valueCodeableConcept': concept([(null, code, display)]),
                },
              ),
            ]),
          ),
          contains('186'),
          reason: '$code $display',
        );
      }
    });

    test('the reply lists a record once, met by one code and left to verify '
        'for the other', () {
      final r = run(ForecastMode.who, [
        {
          ..._condition(_own, '145', onset: '2026-02-01'),
          'id': 'r',
          'code': concept([(_own, '145', null), (_snomed, '294468006', null)]),
        },
      ], born: '2025-07-10');
      var listed = 0;
      for (final p in buildImmdsResponse(r).parameter!) {
        final resource = p.resource;
        if (resource is! ImmunizationRecommendation) continue;
        for (final rec in resource.recommendation) {
          final refs = [
            for (final s
                in rec.supportingPatientInformation ?? const <Reference>[])
              s.reference?.valueString,
          ];
          expect(refs.toSet().length, refs.length, reason: '$refs');
          listed += refs.length;
        }
      }
      expect(listed, greaterThan(0));
    });
  });

  // Found by the thirteenth outside review, 2027-01-02.
  group('reviewed a thirteenth time', () {
    Map<String, dynamic> concept(List<(String?, String, String?)> codings) => {
      'coding': [
        for (final (system, code, display) in codings)
          {'system': ?system, 'code': code, 'display': ?display},
      ],
    };
    const loinc = 'http://loinc.org';
    Set<String?> observed(
      ForecastMode mode,
      List<(String?, String, String?)> codes,
      Map<String, dynamic> more,
    ) {
      setForecastMode(mode);
      return {
        for (final o in evaluateForForecast(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p',
                  'birthDate': '1998-01-01',
                  'gender': 'female',
                },
              },
              {
                'name': 'observation',
                'resource': {
                  'resourceType': 'Observation',
                  'id': 'o',
                  'status': 'final',
                  'code': concept(codes),
                  'subject': {'reference': 'Patient/p'},
                  'effectiveDateTime': '2026-02-10',
                  ...more,
                },
              },
            ],
          }),
          mode: mode,
        ).patient.observations.observation!)
          o.observationCode,
      };
    }

    test('a code of yes stands whatever its words; a code of no gives way '
        'only to words that say yes or give no answer', () {
      for (final mode in ForecastMode.values) {
        for (final system in [null, 'http://local']) {
          for (final (code, display, yes) in [
            ('Y', 'Yes, pregnant', true),
            ('Y', 'Yes, currently pregnant', true),
            ('POS', 'Pregnancy test positive', true),
            ('yes', 'Yes - 12 weeks', true),
            ('Y', 'Ja', true),
            ('NO', 'Denies', false),
            ('NO', 'Never', false),
            ('NO', 'Not currently pregnant', false),
            ('NO', 'Non', false),
            ('NEG', 'False positive', false),
            ('NEG', 'HIV-1 Ab not positive', false),
            ('NEG', 'HIV positive', true),
            ('NO', 'Not obtained', true),
            ('NEG', 'Result pending', true),
            ('NO', 'Not collected', true),
            // Fourteenth review: a no with a comment after it is a no.
            ('NEG', 'Negative, confirmation pending', false),
            ('NEG', 'Negative; confirmation not performed', false),
            ('NEG', 'HIV antibody negative, RNA not done', false),
            ('NO', 'No, LMP unknown', false),
            ('NO', 'No - not known to be pregnant', false),
            ('NEG', 'No evidence of HIV, prior status unknown', false),
          ]) {
            final value = {
              'valueCodeableConcept': concept([(system, code, display)]),
            };
            for (final (codes, own) in [
              ([(_snomed, '77386006', null)], '007'),
              ([(_snomed, '86406008', null)], '186'),
            ]) {
              expect(
                observed(mode, codes, value).contains(own),
                yes,
                reason: '$mode $own $system $code $display',
              );
            }
            if (const {'Y', 'POS', 'yes'}.contains(code)) {
              expect(
                observed(mode, [(loinc, '82810-3', null)], value),
                contains('007'),
                reason: '$mode 82810-3 $system $code $display',
              );
              expect(
                observed(
                  mode,
                  [(_snomed, '86406008', null)],
                  {
                    ...value,
                    'interpretation': [
                      concept([(null, 'NEG', null)]),
                    ],
                  },
                ),
                contains('186'),
                reason: '$mode $code $display with a negative flag',
              );
            }
          }
        }
      }
    });

    test('any answer to a LOINC question is the answer', () {
      for (final mode in ForecastMode.values) {
        for (final value in [
          concept([
            (_snomed, '152231000119106', 'Pregnancy not yet confirmed'),
          ]),
          concept([(_snomed, '86569001', 'Postpartum state')]),
          concept([(loinc, 'LA4489-6', 'Unknown')]),
        ]) {
          expect(
            observed(
              mode,
              [(loinc, '82810-3', null), (_snomed, '77386006', null)],
              {'valueCodeableConcept': value},
            ),
            isNot(contains('007')),
            reason: '$mode $value',
          );
        }
      }
      for (final mode in ForecastMode.values) {
        final codes = [(loinc, '82810-3', null), (_snomed, '77386006', null)];
        for (final (more, holds) in <(Map<String, dynamic>, bool)>[
          ({}, true),
          ({'valueString': 'Yes, 12 weeks'}, true),
          ({'valueString': 'Currently pregnant'}, true),
          ({'valueString': 'Yes, negative'}, false),
          (
            {
              'dataAbsentReason': concept([
                (
                  'http://terminology.hl7.org/CodeSystem/data-absent-reason',
                  'asked-declined',
                  null,
                ),
              ]),
            },
            false,
          ),
        ]) {
          expect(
            observed(mode, codes, more).contains('007'),
            holds,
            reason: '$mode $more',
          );
        }
        expect(
          observed(
            mode,
            [(loinc, '82810-3', null)],
            {
              'valueCodeableConcept': {'text': 'Yes, pregnant'},
            },
          ),
          contains('007'),
        );
      }
      for (final yes in <Map<String, dynamic>>[
        {'valueBoolean': true},
        {'valueString': 'Yes'},
      ]) {
        expect(
          observed(ForecastMode.cdc, [
            (loinc, '72166-2', null),
            (_snomed, '77176002', null),
          ], yes),
          isNotEmpty,
          reason: '$yes',
        );
      }
      for (final value in ['266919005', '8517006']) {
        expect(
          observed(
            ForecastMode.cdc,
            [(loinc, '72166-2', null), (_snomed, '77176002', null)],
            {
              'valueCodeableConcept': concept([(_snomed, value, null)]),
            },
          ),
          isEmpty,
          reason: value,
        );
      }
    });
  });

  // Found by the fifteenth outside review, 2027-01-02.
  group('reviewed a fifteenth time', () {
    Set<String?> observed(
      ForecastMode mode,
      List<(String, String)> codes,
      Map<String, dynamic> value,
    ) {
      setForecastMode(mode);
      return {
        for (final o in evaluateForForecast(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p',
                  'birthDate': '1998-01-01',
                  'gender': 'female',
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
                      for (final (system, code) in codes)
                        {'system': system, 'code': code},
                    ],
                  },
                  'subject': {'reference': 'Patient/p'},
                  'effectiveDateTime': '2026-02-10',
                  ...value,
                },
              },
            ],
          }),
          mode: mode,
        ).patient.observations.observation!)
          o.observationCode,
      };
    }

    const question = ('http://loinc.org', '82810-3');

    test('free text that opens with a yes is one, unless it is denied', () {
      for (final mode in ForecastMode.values) {
        for (final (text, pregnant) in [
          ('Yes, no complications', true),
          ('Yes, not high risk', true),
          ('Yes, history of miscarriage', true),
          ('Yes, delivery due 2026-08', true),
          ('Pregnant, 12 weeks', true),
          ('Pregnant - 2nd trimester', true),
          ('Pregnant, no complications', true),
          ('Patient is pregnant', true),
          ('Currently pregnant, 12 weeks', true),
          // Eighteenth review: a delivery or a loss after a yes may be history
          // ("Yes, miscarriage 2019"), so the yes stands.
          ('Yes, miscarriage 2019', true),
          ('Yes, miscarriage 2 years ago', true),
          ('Yes, terminated 2015', true),
          ('Positive, no complications', true),
          ('hCG positive, EDD not known', true),
          ('Pregnancy test positive', true),
          ('Positive pregnancy test', true),
          ('Positive - 8 weeks', true),
          ('Positive (urine)', true),
          ('Positive; EDD 2026-10-01', true),
          ('UPT positive', true),
          ('Negative, repeat positive', true),
          ('Negative (home), positive in clinic', true),
          ('No, UPT positive', true),
          ('No - UPT positive', true),
          ('On birth control but UPT positive', true),
          ('Test and control lines positive', true),
          ('Pregnant (control positive)', true),
          ('Negative (control positive)', false),
          ('Negative, O Rh(D) positive', false),
          ('Negative (internal control positive)', false),
          ('Negative. Call if positive', false),
          ('UPT positive, O Rh(D) positive', true),
          ('UPT positive 2026-02-10', true),
          ('Flu and UPT positive', true),
          ('A positive pregnancy test', true),
          ('Pregnancy test positive, O positive', true),
          ('hCG positive, GBS positive', true),
          ('hCG positive, GBS negative', true),
          ('Positive, partner HIV positive', true),
          ('Partner present, UPT positive', true),
          ('Flu vaccine given today, UPT positive', true),
          ('Yes, no. 2', true),
          ('Yes (no. 3)', true),
          ('Yes, not pregnant 03/01/2026', false),
          ('Home pregnancy test positive', true),
          ('Pregnancy test is positive', true),
          ('Pregnancy status: positive', true),
          ('AB positive', false),
          ('Tubal ligation, O positive', false),
          ('Yes, no longer pregnant 2026-03-01', false),
          ('O positive', false),
          ('Rh positive', false),
          ('GBS positive', false),
          ('Partner positive', false),
          ('Positive for chlamydia', false),
          ('Yes, delivered 2026-03-01', true),
          ('Yes, miscarried 2026-02-01', true),
          ('Yes, postpartum', true),
          // Sixteenth review: a comment does not take a yes back, and someone
          // breastfeeding can be pregnant.
          ('Yes, breastfeeding', true),
          ('Yes, breastfeeding toddler', true),
          ('Yes, unknown EDD', true),
          ('Yes, unknown LMP', true),
          ('Yes, previous C-section', true),
          ('Yes, previous miscarriage', true),
          ('Yes, former smoker', true),
          ('Yes, quit smoking', true),
          ('Yes, stopped OCP in January', true),
          ('Yes, in 2026', true),
          ('Yes, postpartum depression in 2019', true),
          ('Yes, denies bleeding', true),
          ('Yes, not sure how far along', true),
          ('Pregnant, unknown EDD', true),
          ('Pregnant, previous C-section', true),
          ('Pregnant: Yes, 12 weeks', true),
          ('Pregnant at 12 weeks', true),
          ('Pregnant: No, LMP 2026-04-01', false),
          ('Pregnant? No - tubal ligation', false),
          ('Pregnant: No. Breastfeeding: No', false),
          ('Pregnant or breastfeeding: No', false),
          ('Pregnant, breastfeeding: No', false),
          ('Pregnant: N/A', false),
          ('Pregnant: not applicable', false),
          ('Pregnant: None', false),
          ('Pregnant - not at this time', false),
          ('Pregnant, not at this time', false),
          ('Pregnant: declined', false),
          ('Pregnant: pending', false),
          ('Pregnant, no', false),
          ('Pregnant partner', false),
          // Seventeenth review.
          ('Yes, delivered on 2026-03-01', true),
          ('Yes, delivered March 2026', true),
          ('Yes, terminated 2026-02-20', true),
          ('Yes, miscarriage 2026-02-20', true),
          ('Yes, no longer pregnant', false),
          ('Yes, not anymore', false),
          ('Yes, no', false),
          ('Pregnant, negative test', false),
          ('Pregnant, no longer', false),
          ('Pregnant 12w3d', true),
          ('Pregnant - 12w3d', true),
          ('Pregnant - 12.5 weeks', true),
          ('Pregnant - 2nd tri', true),
          ('Pregnant, EDD: 2026-08-01', true),
          ('Pregnant, not high risk', true),
          ('Pregnant, denies bleeding', true),
          ('Pregnant - EDD 2026-08-01', true),
          ('Pregnant (EDD 2026-08-01)', true),
          ('Pregnant - twins', true),
          ('Pregnant - Yes, 12 weeks', true),
          ('Yes, but not pregnant', false),
          ('Yes, negative', false),
          ('Pregnant: no', false),
          ('Pregnant? Unknown', false),
          ('Pregnant in 2019', false),
          ('Pregnancy status unknown', false),
        ]) {
          for (final value in <Map<String, dynamic>>[
            {'valueString': text},
            {
              'valueCodeableConcept': {'text': text},
            },
            if (text.startsWith('Yes'))
              {
                'valueCodeableConcept': {
                  'coding': [
                    {'system': 'http://local', 'code': 'Y', 'display': text},
                  ],
                },
              },
          ]) {
            expect(
              observed(mode, [question], value).contains('007'),
              pregnant,
              reason: '$mode $value',
            );
          }
        }
      }
    });

    test('a smoker who quit is not a smoker', () {
      for (final (text, smoker) in [
        ('Yes', true), ('Yes, quit 2019', false), //
        ('Yes, former smoker', false), ('Yes, 1 pack a day', true), //
        ('Yes, trying to quit', true), ('Yes, has not quit', true), //
        ('Yes, not ready to quit', true),
        ('Yes, stopped then restarted', true),
        ('Yes, previous attempts to quit', true),
        ("Yes, hasn't quit", true), ('Yes, never quit', true), //
        ('Yes, has not yet quit', true), ('Yes, cannot quit', true), //
        ('Yes, quit attempt 2025', true),
        ('Yes, previously 2 ppd, now 1 ppd', true),
        ('Yes, quit 2019, has not restarted', false),
        ('Yes, was able to quit 2019', false),
        ('Yes, former smoker, currently abstinent', false),
        ('Yes, quit, currently using nicotine gum', false),
        ('Yes, quit smoking, works as a nurse', false),
        ('Yes, quit smoking, now on the patch', false),
        ('Yes, quit 2019, now on 5 cigarettes a day', true),
        ('Yes, former smoker, currently using cigarettes', true),
      ]) {
        expect(
          observed(
            ForecastMode.cdc,
            [('http://loinc.org', '72166-2'), (_snomed, '77176002')],
            {'valueString': text},
          ).isNotEmpty,
          smoker,
          reason: text,
        );
      }
    });

    test('a code of no with words that say unknown is not a no, unless they '
        'say no first', () {
      for (final mode in ForecastMode.values) {
        for (final (code, display, stands) in [
          ('NO', 'Pregnancy status unknown', true),
          ('NO', 'Pregnancy test not done', true),
          ('NO', 'Results pending', true),
          ('NO', 'Patient declined', true),
          ('NEG', 'HIV status unknown', true),
          ('NEG', 'HIV test not done', true),
          ('NEG', 'Negative, confirmation pending', false),
          ('NEG', 'Neg, viral load pending', false),
          ('NEG', 'Nonreactive, confirmation not performed', false),
          ('NO', 'No, LMP unknown', false),
          ('NO', 'LMP unknown, not pregnant', true),
          ('NO', 'Pregnant: No, per patient', false),
          ('NO', 'No - negative test', false),
          ('NO', 'No - test done 2026-02-01', false),
          ('NO', 'No - information per patient', false),
          ('NO', 'No - declined test', true),
          ('NO', 'No pregnancy test done, tubal ligation', true),
          ('NEG', 'No test evidence of HIV', true),
          // Nineteenth review. In doubt the condition stays, so "No test
          // evidence of HIV" counts too.
          for (final dash in [' - ', ', ', '; ', ' (', ': ', ' \u2013 '])
            for (final first in [
              'No pregnancy test performed', 'No HIV test on file', //
              'No results', 'No information', 'No results available', //
            ])
              for (final then in [
                'not indicated', 'status unknown', 'pending', //
                'not asked', 'patient declined', 'awaiting lab', //
              ])
                ('NO', '$first$dash$then', true),
          ('NO', 'No results available at this time', true),
          ('NEG', 'No information provided by patient', true),
          ('NO', 'No sample received by lab', true),
          ('NO', 'No test performed today', true),
          ('NO', 'No testing done', true),
          // Twentieth review.
          ('NO', 'No - test not performed', true),
          ('NO', 'No -test not done', true),
          ('NO', 'No - not tested', true),
          ('NO', 'No - awaiting results', true),
          ('NO', 'No \u2013 unknown', true),
          ('NO', 'No - IUD', false),
          ('NEG', 'HIV negative, no further testing', false),
          ('NEG', 'Negative no further testing required', false),
          ('NEG', 'Pregnancy test negative, no other information', false),
          ('NO', 'Not tested, no sample', true),
          // Twenty-first review.
          ('NO', 'Sample not received, no result', true),
          ('NO', 'Specimen not received', true),
          ('NEG', 'Never tested, no results on file', true),
          ('NO', 'Test not ordered, no result', true),
          ('NO', 'Lab not drawn, no result', true),
          ('NO', 'Patient not seen, no data', true),
          ('NO', 'Could not obtain sample, no result', true),
          ('NO', 'No - patient declined', true),
          ('NO', 'No - patient refused', true),
          ('NO', 'No - declined to answer', true),
          ('NO', 'No - not tested yet', true),
          ('NO', 'No - test not done today', true),
          ('NO', 'No, no test done', true),
          ('NO', 'No - urine pregnancy test not done', true),
          ('NO', 'No - unable to obtain', true),
          ('NO', 'No recent HIV test', true),
          ('NEG', 'Test not done - prior negative', true),
          ('NO', 'Not pregnant (test not done)', false),
          ('NO', 'Not pregnant, not tested', false),
          ('NO', 'Patient denies, test not done', false),
          ('NO', 'No, hysterectomy', false),
          ('NO', 'No history of HIV', false),
          // Twenty-second review: a denial counts only as a clause of its own.
          for (final words in [
            'Pending, previous test negative',
            'Not tested today, last HIV test negative 2023',
            'Test not done - negative last month',
            'Not tested, partner negative',
            'HIV not tested, hepatitis B negative',
            'Test not done, Rh negative',
            'Test not done, patient was not present',
            'Not tested, denies risk factors',
            'Not known to have been tested',
            'Unknown, no history of testing',
            'Test not done, insurance denied',
            'Unclear',
            'Prefer not to say',
            'TBD',
            'No status recorded',
            'No - patient left before test',
            'Words nobody has listed',
            // Twenty-third review: only the opening clause can deny.
            'Test not done - patient absent',
            'Patient absent',
            'Patient currently not present',
            'Unknown, no previous pregnancies',
            'Test not done, never pregnant',
            'HIV: not tested; HBV: negative',
            'Not tested, partner: negative',
            'Pending. Last test (2023): negative',
            'Pregnancy test not done; HIV negative',
            'Undetectable viral load, not pregnant',
            'HIV-1 RNA: Not detected',
            'No, waiting for results',
            'No - patient left',
            // Twenty-fourth review: a comment after "No" must be a listed one.
            'No, pregnancy cannot be excluded',
            'No, cannot be ruled out',
            'No - cannot be confirmed',
            'No - left AMA',
            'No - she left',
            'No, a comment nobody listed',
            'Pregnancy test: none',
            'HIV test: No',
            'UPT: none',
            'HIV-2 antibody: negative',
            'No, too early to tell',
            'No, but possible',
            'No documented HIV test',
            'No - denied test',
            'No AIDS',
            'Denies pregnancy test, unknown',
            'Possibly pregnant, denies test',
            'No - UPT positive',
            'No - result to follow',
            'No - patient denied testing',
            'Ab nonreactive, RNA detected',
            'Viral load: not detected',
          ])
            ('NO', words, true),
          ('NO', 'No known history of HIV', false),
          ('NO', 'No, unsure of LMP', false),
          ('NO', 'No, LMP: unknown', false),
          ('NO', 'No (LMP: unknown)', false),
          ('NO', 'No - left salpingectomy', false),
          ('NO', 'No, cannot be pregnant', false),
          ('NEG', 'HIV test: negative', false),
          ('NEG', 'HIV antibody: negative', false),
          ('NEG', 'HIV-1/2 Ag/Ab: Non-Reactive', false),
          ('NO', "No, can't be pregnant", false),
          ('NO', 'No - IUD in place', false),
          ('NO', 'No, on birth control', false),
          ('NO', 'No, patient denies', false),
          ('NO', 'No - not sexually active', false),
          ('NO', 'No - delivered 2026-01-10', false),
          (
            'NEG',
            'HIV-1/2 Ag/Ab 4th gen nonreactive; no further testing needed',
            false,
          ),
          ('NO', 'No, declined birth control', false),
          ('NO', 'No, unable to conceive', false),
          ('NO', 'No, postmenopausal, test not needed', false),
          ('NO', 'Not pregnant per patient', false),
          ('NEG', 'HIV Ab negative, RNA not detected', false),
          ('NO', 'Not pregnant, on treatment for acne', false),
          (
            'NEG',
            'HIV-1/2 antibody nonreactive, HIV-1 RNA not detected',
            false,
          ),
          ('NO', 'No - patient unsure', true),
          ('NO', 'No - insufficient sample', true),
          ('NO', 'No - N/A', true),
          ('NO', 'None done', true),
          ('NO', 'No UPT done', true),
          ('NO', 'Denies testing, no results', true),
          ('NEG', 'Undetectable viral load', true),
          ('NEG', 'Repeatedly reactive', true),
          ('NO', 'No, EDD not known', false),
          ('NEG', 'Negative (low risk)', false),
          ('NO', 'No specimen received', true),
          ('NO', 'No test performed', true),
          ('NO', 'No pregnancy test done', true),
          ('NO', 'No HIV test results available', true),
          ('NO', 'No results found', true),
          ('NO', 'No results', true),
          ('NO', 'No data', true),
          ('NO', 'No sample', true),
          ('NO', 'No information, test not done', true),
          ('NO', 'No data to suggest infection', true),
          ('NO', 'No positive test', false),
          ('NEG', 'Pending, prior negative', true),
          ('NEG', 'No result available, pending', true),
          ('NEG', 'No HIV test on file, status unknown', true),
        ]) {
          for (final (asked, own) in [
            ('77386006', '007'), ('86406008', '186'), //
          ]) {
            expect(
              observed(
                mode,
                [(_snomed, asked)],
                {
                  'valueCodeableConcept': {
                    'coding': [
                      {
                        'system': 'http://local',
                        'code': code,
                        'display': display,
                      },
                    ],
                  },
                },
              ).contains(own),
              stands,
              reason: '$mode $asked $code $display',
            );
          }
        }
      }
    });

    test('an occupation answered yes stands, unless it is over', () {
      for (final text in [
        'Yes, former EMT, now RN', 'Yes, former EMT, currently RN', //
        'Yes, former military, works as nurse', //
        'Yes, previously in billing, now on the nursing staff', //
        'Yes, former smoker, works as nurse', 'Yes, previously vaccinated', //
      ]) {
        expect(
          observed(
            ForecastMode.cdc,
            [('http://loinc.org', '11341-5'), (_snomed, '223366009')],
            {'valueString': text},
          ),
          contains('055'),
          reason: text,
        );
      }
      for (final text in [
        'Yes, former nurse, no longer working', 'Yes, quit working', //
        'Yes, former nurse', 'Yes, former nurse, currently retired', //
      ]) {
        expect(
          observed(
            ForecastMode.cdc,
            [('http://loinc.org', '11341-5'), (_snomed, '223366009')],
            {'valueString': text},
          ),
          isNot(contains('055')),
          reason: text,
        );
      }
    });

    test('words that say positive beat a negative flag', () {
      for (final mode in ForecastMode.values) {
        for (final (text, hiv) in [
          ('HIV positive', true), ('Positive, on ART', true), //
          ('Confirmed positive', true), ('Positive on ART', true), //
          ('HIV and hepatitis B positive', true), //
          ('HIV 1/2 Ag/Ab positive', true), //
          ('Nonreactive; HIV-1 RNA positive', true),
          ('Viral load undetectable. Hepatitis C: negative', true),
          ('Undetectable viral load, not immunocompromised', true),
          ('On ART. Syphilis screen: nonreactive', true),
          ('HIV-1 RNA: Not detected', true),
          ('On ART; CMV antibody negative', true),
          ('HIV-1 RNA not detected, HIV-2 antibody negative', true),
          ('Not on ART', true),
          ('Not detected (HIV-1 RNA)', true),
          ('HIV-1 RNA non-reactive', true),
          ('On cART', true),
          ('HIV-1 RNA below limit of quantification', true),
          ('HIV-1 RNA, PCR: Not Detected', true),
          ('HIV-1 viral load, 2026-02-10: not detected', true),
          ('Target not detected', true), ('Virally suppressed', true), //
          ('HIV-1/2 antibody nonreactive, HIV-1 RNA not detected', false),
          ('Undetectable viral load', true), ('HCV/HIV positive', true), //
          ('Positive for HIV', true), ('HIV-1 Ab positive', true), //
          ('Not positive', false), ('False positive', false), //
          ('Uninfected, mother HIV positive', false), //
          ('Mother HIV positive', false), //
        ]) {
          expect(
            observed(
              mode,
              [(_snomed, '86406008')],
              {
                'valueString': text,
                'interpretation': [
                  {
                    'coding': [
                      {'code': 'NEG'},
                    ],
                  },
                ],
              },
            ).contains('186'),
            hiv,
            reason: '$mode $text',
          );
        }
      }
    });

    test('a very long answer does not hold the forecast', () {
      for (final text in [
        'Former smoker. ${'Quit in 2019 after counselling. ' * 2000}',
        'quit ${'smoking ' * 8000}',
      ]) {
        final clock = Stopwatch()..start();
        observed(
          ForecastMode.cdc,
          [('http://loinc.org', '72166-2'), (_snomed, '77176002')],
          {'valueString': text},
        );
        expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      }
      for (final text in [
        'Positive, ${'seen in clinic today ' * 3000}',
        'pregnant, ${'?' * 65000}',
        'pregnant, ${': ' * 32000}',
      ]) {
        final clock = Stopwatch()..start();
        expect(
          observed(ForecastMode.cdc, [question], {'valueString': text}),
          contains('007'),
        );
        expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      }
    });

    test('a coded no with a treated viral load in its text is no denial', () {
      for (final mode in ForecastMode.values) {
        for (final (text, hiv) in [
          ('Viral load undetectable', true),
          ('HIV test not done', true),
          ('HIV-1/2 Ag/Ab 4th gen nonreactive', false),
          ('Negative', false),
        ]) {
          expect(
            observed(
              mode,
              [(_snomed, '86406008')],
              {
                'valueCodeableConcept': {
                  'text': text,
                  'coding': [
                    {'system': _snomed, 'code': '260385009'},
                  ],
                },
              },
            ).contains('186'),
            hiv,
            reason: '$mode $text',
          );
        }
      }
    });

    test('a published no code displayed as a treated viral load is no '
        'denial', () {
      for (final mode in ForecastMode.values) {
        for (final (codings, hiv) in [
          ([(_snomed, '260415000', 'Undetectable')], true),
          ([(_snomed, '260415000', 'Target not detected')], true),
          ([(_snomed, '260415000', 'Not detected')], false),
          (
            [
              (_snomed, '260415000', null),
              ('http://local', 'X1', 'Undetectable'),
            ],
            true,
          ),
        ]) {
          expect(
            observed(
              mode,
              [(_snomed, '86406008')],
              {
                'valueCodeableConcept': {
                  'coding': [
                    for (final (system, code, display) in codings)
                      {'system': system, 'code': code, 'display': ?display},
                  ],
                },
              },
            ).contains('186'),
            hiv,
            reason: '$mode $codings',
          );
        }
      }
    });

    // Twenty-fifth review: until then only a local code's display was held to
    // the list.
    test('every word beside a coded no must deny, in the text and in a '
        'published display too', () {
      const hl7No = 'http://terminology.hl7.org/CodeSystem/v2-0136';
      for (final mode in ForecastMode.values) {
        for (final (words, stands) in [
          ('No - left AMA', true),
          ('No, pregnancy cannot be excluded', true),
          ('No, pregnancy not excluded', true),
          ('No, results not back', true),
          ('No, period 3 weeks late', true),
          ('Pregnancy test: none', true),
          ('Pregnancy test: denied', true),
          ('Pregnancy test: patient denied', true),
          ('No, EDD 2026-10-01', true),
          ('No - UPT done, results not back', true),
          ('No, UPT done, faint line', true),
          ('No, LMP 1/2026, pregnancy suspected', true),
          ('No, tubal pregnancy', true),
          ('No, patient denies, UPT pos', true),
          ('Words nobody has listed', true),
          ('No', false),
          ('No (qualifier value)', false),
          ('Negative', false),
          ('Not pregnant', false),
          ('Pregnant: No', false),
          ('No - IUD in place', false),
          ('No, LMP 2026-01-20', false),
          ('No, UPT negative', false),
          ('No, hysterectomy 2015', false),
          ('No, per patient, IUD', false),
        ]) {
          for (final value in [
            {
              'text': words,
              'coding': [
                {'system': _snomed, 'code': '373067005'},
              ],
            },
            {
              'text': words,
              'coding': [
                {'system': hl7No, 'code': 'N', 'display': 'No'},
              ],
            },
            {
              'text': words,
              'coding': [
                {'code': 'NO'},
              ],
            },
            {
              'coding': [
                {'system': hl7No, 'code': 'N', 'display': words},
              ],
            },
            {
              'coding': [
                {'system': 'http://local', 'code': 'NO', 'display': words},
              ],
            },
          ]) {
            expect(
              observed(
                mode,
                [(_snomed, '77386006')],
                {'valueCodeableConcept': value},
              ).contains('007'),
              stands,
              reason: '$mode $value',
            );
          }
        }
        for (final (words, stands) in [
          ('HIV-1/2 Ab nonreactive, HIV-1 RNA detected', true),
          ('HIV-1/2 Ag/Ab: nonreactive, HIV-1 NAT: detected', true),
          ('HIV antibody: negative, NAT reactive', true),
          ('HIV antibody: negative, acute infection suspected', true),
          ('Test: HIV-2 negative', true),
          ('HIV antibody: HIV-2 negative', true),
          ('Rapid HIV-2 antibody: negative', true),
          ('HIV screening: patient denied', true),
          ('HIV test: none reported', true),
          ('No HIV-1 RNA detected', true),
          ('HIV-1 RNA: none detected', true),
          ('HIV-1 RNA <20', true),
          ('HIV-1 NAT not detected', true),
          ('Below detectable limits', true),
          ('TND', true),
          ('On Biktarvy', true),
          ('On HIV treatment', true),
          ('No, patient denies; on Biktarvy', true),
          ('No, per patient, HIV+ per chart', true),
          ('HIV-1/2 antibody: negative', false),
          ('HIV-1/HIV-2 antibody negative', false),
          ('HIV antibody negative, RNA not done', false),
          ('Human immunodeficiency virus not detected (finding)', false),
          ('Known absent', false),
          ('Definitely not present', false),
        ]) {
          for (final coding in [
            {'system': _snomed, 'code': '260385009', 'display': words},
            {'system': 'http://local', 'code': 'NEG', 'display': words},
          ]) {
            expect(
              observed(
                mode,
                [(_snomed, '86406008')],
                {
                  'valueCodeableConcept': {
                    'coding': [coding],
                  },
                },
              ).contains('186'),
              stands,
              reason: '$mode $coding',
            );
          }
        }
      }
    });
  });
}

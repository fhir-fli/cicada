// WHO mode: what must never be given, what must not count, and what must not
// come due. Each patient here showed the fault on 2026-12-31
// (WHO-DATA-AUDIT.md). Sources: WHO summary Tables 2 and 3 (December 2026),
// WHO position papers, and WHO "Immunization in practice: a guide for health
// workers" (2025), whose Module 1 has a contraindications row per vaccine.
import 'package:cicada/cicada.dart';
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
      for (final r in chart) {'name': 'condition', 'resource': r},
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
        expect(f.forecastCvxCodes, isNot(contains('198')), reason: '$given');
        expect(f.forecastCvxCodes, contains('43'), reason: '$given');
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
}

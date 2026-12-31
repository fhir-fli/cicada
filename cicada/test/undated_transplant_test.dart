import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-29 (cicada_generator/lib/crosswalk/oe_answers/
/// undated-transplant-hib-2026-12-29.md). A stem cell transplant recorded
/// with no transplant date: "Count none of the doses on record unless one can
/// be shown to fall at least 6 months after the transplant"; "The transplant
/// happened between birth and the date a 'transplant status' code was first
/// recorded"; a dose "At least 6 months after the code was first recorded"
/// counts; "Code first recorded 6 or more months ago: dose 1 is due now";
/// "Code recorded less than 6 months ago, or its date is unknown: give no
/// firm due date"; "Any recent uncounted dose: still keep at least 4 weeks
/// before the next one"; a note "in every undated case, until a date is
/// entered or three doses are proven valid".

const _cdsi =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';
const _icd = 'http://hl7.org/fhir/sid/icd-10-cm';

Map<String, dynamic> _condition(
  String id,
  String code, {
  String system = _cdsi,
  String? onset,
  String? recorded,
}) => {
  'name': 'condition',
  'resource': {
    'resourceType': 'Condition',
    'id': id,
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
    'subject': {'reference': 'Patient/1'},
    'onsetDateTime': ?onset,
    'recordedDate': ?recorded,
  },
};

Map<String, dynamic> _dose(String id, String date) => {
  'name': 'immunization',
  'resource': {
    'resourceType': 'Immunization',
    'id': id,
    'status': 'completed',
    'patient': {'reference': 'Patient/1'},
    'vaccineCode': {
      'coding': [
        {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '48'},
      ],
    },
    'occurrenceDateTime': date,
  },
};

ForecastResult _forecast(
  String birthDate,
  String assessmentDate,
  List<Map<String, dynamic>> records,
) => evaluateForForecast(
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

/// The forecast of the transplant series. CDSi Chapter 9 gives a patient
/// with a risk and a standard best series one forecast for each.
VaccineGroupForecast _hib(ForecastResult r) =>
    r.vaccineGroupForecasts['Hib']!.singleWhere((f) => f.isRiskForecast);

/// The transplant series as the engine evaluated it.
VaxSeries _series(ForecastResult r) => [
  for (final group in r.agMap['Hib']!.groups.values)
    for (final s in group.series)
      if (s.series.seriesName == 'Hib risk 3-dose series') s,
].single;

int _valid(ForecastResult r) =>
    _series(r).evaluatedDoses
        .where((d) => d.evalStatus == EvalStatus.valid)
        .length;

List<ClinicalNote> _note(ForecastResult r) => r.patient.clinicalNotes
    .where((n) => n.code == 'transplant-date-needed')
    .toList();

void main() {
  test("CDC's data times exactly one series from the transplant date", () {
    // The note (forecast.dart, _undatedTransplantNote) reads the one series
    // timed from observation 171. A second one in a new CDSi release needs a
    // decision there, not a silent first-in-the-list.
    expect(
      [
        for (final entry in antigenSupportingDataMap.entries)
          for (final s in entry.value.series ?? const <Series>[])
            if (intervalFromTransplantDate(s) != null)
              '${entry.key}: ${s.seriesName}',
      ],
      ['Hib: Hib risk 3-dose series'],
    );
  });

  group("OpenEvidence's infant: 11 weeks old, doses at 7 and 11 weeks", () {
    for (final recorded in [null, '2026-03-19']) {
      test('neither dose counts and no date is forecast '
          '(code recorded: $recorded)', () {
        final r = _forecast('2026-01-01', '2026-03-19', [
          _dose('h1', '2026-02-19'),
          _dose('h2', '2026-03-19'),
          _condition('t', '004', recorded: recorded),
        ]);
        expect(_valid(r), 0);
        final f = _hib(r);
        expect(f.status, SeriesStatus.notComplete);
        expect(f.forecastReason, ForecastReason.transplantDateNeeded);
        expect(f.earliestDate, isNull);
        expect(f.recommendedDate, isNull);
        expect(f.pastDueDate, isNull);
        // Dose 1 of the transplant series: the two doses the routine series
        // counts are not counted here.
        expect(f.doseNumber, 1);
        final text = _note(r).single.text;
        expect(text, contains('2 Hib doses on record were not counted'));
        expect(
          text,
          contains(
            'No post-transplant Hib dose can be due before 6 months of age',
          ),
        );
        expect(text, isNot(contains('dose 1 is due now')));
        if (recorded != null) expect(text, contains('2026/09/19'));
        // The routine series is not forecast beside it. Every standard Hib
        // series names series group 2 (increased risk) as its equivalent
        // series group, so Table 8-14 rule 3 drops a standard series while a
        // risk prioritized series stands there; and OpenEvidence 2026-12-29:
        // "Do not default to the routine schedule. It credits earlier doses".
        // Until 2026-12-30 this asserted a routine third dose at 6 months,
        // from the engine's misreading of Equivalent Series Groups
        // (forecast.dart, _equivalentSeriesGroups).
        expect(
          r.vaccineGroupForecasts['Hib']!.where((f) => !f.isRiskForecast),
          isEmpty,
        );
      });
    }
  });

  test('an adult with childhood doses: none count, dose 1 is due, timed from '
      'the date the code was first recorded', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _dose('h1', '1980-03-01'),
      _dose('h2', '1980-05-01'),
      _dose('h3', '1981-03-01'),
      _condition('t', 'Z94.84', system: _icd, recorded: '2020-05-01'),
    ]);
    expect(_valid(r), 0);
    final f = _hib(r);
    expect(f.status, SeriesStatus.notComplete);
    expect(f.forecastReason, isNot(ForecastReason.transplantDateNeeded));
    expect(f.earliestDate, VaxDate(2020, 11, 1));
    final text = _note(r).single.text;
    expect(text, contains('3 Hib doses on record were not counted'));
    expect(text, contains('dose 1 is due now'));
  });

  test('the onset is used before the recorded date, and the earliest record '
      'is the first', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _condition(
        'a',
        'Z94.84',
        system: _icd,
        onset: '2019-02-01',
        recorded: '2024-06-01',
      ),
      _condition('b', 'Z94.84', system: _icd, recorded: '2022-01-01'),
    ]);
    expect(_hib(r).earliestDate, VaxDate(2019, 8, 1));
  });

  test('a dose 6 months or more after the code was first recorded counts', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _dose('h1', '2026-05-31'),
      _dose('h2', '2026-06-01'),
      _condition('t', '004', onset: '2025-12-01'),
    ]);
    // 2026-05-31 is a day short; 2026-06-01 is 6 months after.
    expect(_valid(r), 1);
    expect(_series(r).doses.first.evalStatus, EvalStatus.notValid);
    // Dose 2 is 4 weeks after the counted dose.
    expect(_hib(r).earliestDate, VaxDate(2026, 6, 29));
    expect(
      _note(r).single.text,
      contains('1 Hib dose on record was not counted'),
    );
  });

  test('code first recorded under 6 months ago: no date, and the note gives '
      'the latest date dose 1 could fall due', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _condition('t', '004', onset: '2026-10-29'),
    ]);
    final f = _hib(r);
    expect(f.status, SeriesStatus.notComplete);
    expect(f.forecastReason, ForecastReason.transplantDateNeeded);
    expect(f.earliestDate, isNull);
    final text = _note(r).single.text;
    expect(text, contains('2027/04/29'));
    expect(text, isNot(contains('were not counted')));
  });

  test('exactly 6 months after the code was first recorded, dose 1 is due', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _condition('t', '004', onset: '2026-06-29'),
    ]);
    expect(_hib(r).forecastReason, isNot(ForecastReason.transplantDateNeeded));
    expect(_hib(r).earliestDate, VaxDate(2026, 12, 29));
  });

  test('a recent dose that did not count still puts the next one 4 weeks '
      'later', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _dose('h1', '2026-12-10'),
      _condition('t', '004', onset: '2026-06-20'),
    ]);
    expect(_valid(r), 0);
    expect(_hib(r).earliestDate, VaxDate(2027, 1, 7));
    expect(_hib(r).recommendedDate, VaxDate(2027, 1, 7));
  });

  test('three doses shown to be after the transplant: complete, no note', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _dose('h1', '2026-01-10'),
      _dose('h2', '2026-02-10'),
      _dose('h3', '2026-03-10'),
      _condition('t', '004', onset: '2025-06-01'),
    ]);
    expect(_valid(r), 3);
    expect(_hib(r).status, SeriesStatus.complete);
    expect(_note(r), isEmpty);
  });

  test('a dated transplant is read as before: no note, CDSi intervals', () {
    final r = _forecast('1980-01-01', '2026-12-29', [
      _dose('h0', '1980-03-01'),
      _dose('h1', '2026-08-01'),
      _condition('t', '004'),
      _condition('d', '171', onset: '2026-01-15'),
    ]);
    expect(_valid(r), 1);
    expect(_hib(r).earliestDate, VaxDate(2026, 8, 29));
    expect(_note(r), isEmpty);
  });

  group(
    'a completed transplant Procedure with a date dates the transplant',
    () {
      Map<String, dynamic> procedure(
        String id, {
        String? performed,
        String status = 'completed',
      }) => {
        'name': 'procedure',
        'resource': {
          'resourceType': 'Procedure',
          'id': id,
          'status': status,
          'code': {
            'coding': [
              {'system': 'http://snomed.info/sct', 'code': '234336002'},
            ],
          },
          'subject': {'reference': 'Patient/1'},
          'performedDateTime': ?performed,
        },
      };

      test('the later of two transplants is the one doses count from', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2020-06-01'),
          _dose('h2', '2020-07-01'),
          _dose('h3', '2020-08-01'),
          procedure('p1', performed: '2019-02-01'),
          procedure('p2', performed: '2024-03-01'),
        ]);
        expect(
          observationEventDate(r.patient.observations.observation, '171'),
          VaxDate(2024, 3, 1),
        );
        expect(_valid(r), 0);
        expect(_hib(r).status, SeriesStatus.notComplete);
        expect(_hib(r).earliestDate, VaxDate(2024, 9, 1));
        // Dated: CDSi's own rules, no note.
        expect(_note(r), isEmpty);
      });

      test('with no date it is a transplant with no date', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2020-06-01'),
          procedure('p1'),
        ]);
        expect(_valid(r), 0);
        expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
        expect(_note(r), hasLength(1));
      });
    },
  );

  group('review of 2026-12-29', () {
    Map<String, dynamic> procedure(String id, Map<String, dynamic> performed) =>
        {
          'name': 'procedure',
          'resource': {
            'resourceType': 'Procedure',
            'id': id,
            'status': 'completed',
            'code': {
              'coding': [
                {'system': 'http://snomed.info/sct', 'code': '234336002'},
              ],
            },
            'subject': {'reference': 'Patient/1'},
            ...performed,
          },
        };

    test('a year-only recorded date is the last day of its year', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2024-07-01'),
        _dose('h2', '2024-08-01'),
        _dose('h3', '2024-09-01'),
        _condition('t', 'Z94.84', system: _icd, recorded: '2024'),
      ]);
      expect(_valid(r), 0);
      // 2024-12-31 plus 6 months: there is no 31 June, so 1 July.
      expect(_hib(r).earliestDate, VaxDate(2025, 7, 1));
      expect(_note(r), hasLength(1));
    });

    test('a month-only onset is the last day of its month', () {
      final r = _forecast('1980-01-01', '2026-12-01', [
        _condition('t', '004', onset: '2026-06'),
      ]);
      expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
      expect(_note(r).single.text, contains('2026/12/30'));
    });

    test('a year-only Procedure date is the last day of its year', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2024-07-01'),
        _dose('h2', '2024-08-01'),
        _dose('h3', '2024-09-01'),
        procedure('p', {'performedDateTime': '2024'}),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).status, SeriesStatus.notComplete);
    });

    test('a record dated before birth counts no dose given before 6 months '
        'of age', () {
      for (final onset in ['1900-01-01', '2025-08-15']) {
        final r = _forecast('2026-01-01', '2026-06-01', [
          _dose('h1', '2026-03-01'),
          _dose('h2', '2026-04-01'),
          _dose('h3', '2026-05-01'),
          _condition('t', 'Z94.84', system: _icd, onset: onset),
        ]);
        expect(_valid(r), 0, reason: onset);
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: onset,
        );
        expect(_note(r), hasLength(1), reason: onset);
      }
    });

    test('a Procedure dated before birth does not date the transplant', () {
      final r = _forecast('2026-01-01', '2026-06-01', [
        _dose('h1', '2026-03-01'),
        procedure('p', {'performedDateTime': '2020-01-01'}),
      ]);
      expect(_valid(r), 0);
      expect(_note(r), hasLength(1));
    });

    test('a Procedure over a period is dated by its end', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2019-05-01'),
        procedure('p', {
          'performedPeriod': {'start': '2019-02-01', 'end': '2019-06-01'},
        }),
      ]);
      // A latest date, not the transplant's date (fourth review).
      expect(
        undatedTransplant(
          r.patient.observations.observation,
          VaxDate(1980, 1, 1),
        )?.noLaterThan,
        VaxDate(2019, 6, 1),
      );
      expect(_valid(r), 0);
      final endOnly = _forecast('1980-01-01', '2026-12-29', [
        procedure('p', {
          'performedPeriod': {'end': '2019-06-01'},
        }),
      ]);
      expect(
        undatedTransplant(
          endOnly.patient.observations.observation,
          VaxDate(1980, 1, 1),
        )?.noLaterThan,
        VaxDate(2019, 6, 1),
      );
    });

    test('after a dated transplant the forecast is for the transplant '
        "series' own dose, not one after the childhood doses", () {
      final r = _forecast('2023-06-01', '2026-12-29', [
        _dose('h1', '2023-08-01'),
        _dose('h2', '2023-10-01'),
        _dose('h3', '2023-12-01'),
        _dose('h4', '2024-09-01'),
        _condition('t', '004'),
        _condition('d', '171', onset: '2025-12-01'),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).doseNumber, 1);
    });

    test('a patient too young for the series still gets the note', () {
      final r = _forecast('2026-12-01', '2026-12-29', [
        _condition('t', 'Z94.84', system: _icd),
      ]);
      expect(
        _note(r).single.text,
        contains('No post-transplant Hib dose can be due before 6 months'),
      );
    });
  });

  group('second review of 2026-12-29: every form a record can date itself '
      'in', () {
    const adultDoses = ['2024-07-05', '2024-08-05', '2024-09-05'];
    Map<String, dynamic> withOnset(
      String id,
      String code,
      Map<String, dynamic> onset,
    ) {
      final c = _condition(id, code);
      return {
        'name': 'condition',
        'resource': <String, dynamic>{
          ...c['resource'] as Map<String, dynamic>,
          ...onset,
        },
      };
    }

    Map<String, dynamic> observation(String id, Map<String, dynamic> when) => {
      'name': 'observation',
      'resource': {
        'resourceType': 'Observation',
        'id': id,
        'status': 'final',
        'code': {
          'coding': [
            {'system': _cdsi, 'code': '171'},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };

    ForecastResult adult(List<Map<String, dynamic>> records) => _forecast(
      '1980-01-01',
      '2026-12-29',
      [for (final (i, d) in adultDoses.indexed) _dose('h$i', d), ...records],
    );

    test('an onset given as an age is the last day of that age', () {
      final r = adult([
        withOnset('t', '004', {
          'onsetAge': {
            'value': 44,
            'unit': 'years',
            'system': 'http://unitsofmeasure.org',
            'code': 'a',
          },
        }),
      ]);
      // Aged 44 until 2024-12-31; 6 months on, with no 31 June, is 1 July.
      expect(_valid(r), 0);
      expect(_hib(r).earliestDate, VaxDate(2025, 7, 1));
      expect(_note(r), hasLength(1));
    });

    test('an onset given as an age range is the last day of its upper '
        'age', () {
      final r = adult([
        withOnset('t', '004', {
          'onsetRange': {
            'low': {'value': 43, 'unit': 'years'},
            'high': {'value': 44, 'unit': 'years'},
          },
        }),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).earliestDate, VaxDate(2025, 7, 1));
    });

    test('an onset given as text for a year is the last day of the year', () {
      final r = adult([
        withOnset('t', '004', {'onsetString': '2024'}),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).earliestDate, VaxDate(2025, 7, 1));
    });

    test('an onset given as a period is its end', () {
      final r = adult([
        withOnset('t', '004', {
          'onsetPeriod': {'start': '2023-01-01', 'end': '2024-12-31'},
        }),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).earliestDate, VaxDate(2025, 7, 1));
    });

    test('a transplant date sent as a Condition for a year is the last day '
        'of the year', () {
      final r = adult([
        _condition('t', '004'),
        _condition('d', '171', onset: '2024'),
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        VaxDate(2024, 12, 31),
      );
      expect(_valid(r), 0);
    });

    test('a transplant date sent over a period is its end', () {
      final r = adult([
        _condition('t', '004'),
        observation('d', {
          'effectivePeriod': {'start': '2024-01-01', 'end': '2024-08-20'},
        }),
      ]);
      // A latest date, not the transplant's date (fourth review): doses
      // count from 2025-02-20.
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        isNull,
      );
      expect(
        undatedTransplant(
          r.patient.observations.observation,
          VaxDate(1980, 1, 1),
        )?.noLaterThan,
        VaxDate(2024, 8, 20),
      );
      expect(_valid(r), 0);
    });

    test('a transplant date before birth is no transplant date', () {
      for (final sent in [
        _condition('d', '171', onset: '2025-08-15'),
        observation('d', {'effectiveDateTime': '2025-08-15'}),
      ]) {
        final r = _forecast('2026-01-01', '2026-06-01', [
          _dose('h1', '2026-03-01'),
          _dose('h2', '2026-04-01'),
          _dose('h3', '2026-05-01'),
          _condition('t', '004'),
          sent,
        ]);
        expect(_valid(r), 0);
        expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
        expect(_note(r), hasLength(1));
      }
    });

    test('an onset given as an age is that age, not the birth date', () {
      final c = Condition.fromJson(
        withOnset('t', '007', {
              'onsetAge': {'value': 44, 'unit': 'years'},
            })['resource']
            as Map<String, dynamic>,
      );
      expect(
        VaxDate.tryFhir(periodOfCondition(c, VaxDate(1980, 1, 1)).start),
        VaxDate(2024, 1, 1),
      );
    });

    test('CDSi as published: with a dated transplant a dose on the day of '
        'the transplant counts (absolute minimum interval 0 days)', () {
      for (final given in ['2026-01-15', '2026-01-16', '2026-02-15']) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', given),
          _condition('t', '004'),
          _condition('d', '171', onset: '2026-01-15'),
        ]);
        expect(_valid(r), 1, reason: given);
      }
    });
  });

  group('third review of 2026-12-29', () {
    const adultDoses = ['2024-07-05', '2024-08-05', '2024-09-05'];
    Map<String, dynamic> withFields(
      String id,
      String code,
      Map<String, dynamic> fields,
    ) => {
      'name': 'condition',
      'resource': <String, dynamic>{
        ..._condition(id, code)['resource'] as Map<String, dynamic>,
        ...fields,
      },
    };
    const resolved = {
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'resolved',
          },
        ],
      },
    };
    Map<String, dynamic> dateObservation(Map<String, dynamic> when) => {
      'name': 'observation',
      'resource': {
        'resourceType': 'Observation',
        'id': 'd',
        'status': 'final',
        'code': {
          'coding': [
            {'system': _cdsi, 'code': '171'},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };
    ForecastResult adult(List<Map<String, dynamic>> records) => _forecast(
      '1980-01-01',
      '2026-12-29',
      [for (final (i, d) in adultDoses.indexed) _dose('h$i', d), ...records],
    );

    test('a transplant date known only by an end is a latest date: doses '
        'count from 6 months after it and the forecast is held', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2026-11-01'),
        _dose('h2', '2026-11-29'),
        _dose('h3', '2026-12-27'),
        _condition('t', '004'),
        withFields('d', '171', {
          ...resolved,
          'abatementDateTime': '2026-10-29',
        }),
      ]);
      expect(_valid(r), 0);
      expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
      expect(_note(r).single.text, contains('2027/04/29'));
      final period = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2026-11-01'),
        _condition('t', '004'),
        dateObservation({
          'effectivePeriod': {'end': '2026-10-29'},
        }),
      ]);
      expect(_valid(period), 0);
      expect(_hib(period).forecastReason, ForecastReason.transplantDateNeeded);
    });

    test('a transplant date begun before birth and ended after it counts no '
        'dose before 6 months after its end', () {
      final r = _forecast('2026-01-01', '2026-07-15', [
        _dose('h1', '2026-03-01'),
        _dose('h2', '2026-05-01'),
        _dose('h3', '2026-07-01'),
        _condition('t', '004'),
        withFields('d', '171', {
          ...resolved,
          'onsetDateTime': '2025-08-15',
          'abatementDateTime': '2026-02-01',
        }),
      ]);
      expect(_valid(r), 0);
      expect(_note(r), hasLength(1));
    });

    test('a transplant date sent as the value of an Observation is read', () {
      for (final value in [
        {'valueDateTime': '2024-08-20'},
        {'valueDateTime': '2024-08-20', 'effectiveDateTime': '2026-12-01'},
      ]) {
        final r = adult([
          _condition('t', '004', recorded: '2020-01-01'),
          dateObservation(value),
        ]);
        expect(
          observationEventDate(r.patient.observations.observation, '171'),
          VaxDate(2024, 8, 20),
          reason: '$value',
        );
        expect(_valid(r), 1, reason: '$value');
      }
    });

    test('an onset with no upper bound dates nothing', () {
      for (final onset in [
        {
          'onsetRange': {
            'low': {'value': 40, 'unit': 'years'},
          },
        },
        {
          'onsetPeriod': {'start': '2020-01-01'},
        },
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2021-07-05'),
          _dose('h2', '2021-08-05'),
          _dose('h3', '2021-09-05'),
          withFields('t', '004', onset),
        ]);
        expect(_valid(r), 0, reason: '$onset');
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: '$onset',
        );
        final dated = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2021-07-05'),
          _condition('t', '004'),
          withFields('d', '171', onset),
        ]);
        expect(_valid(dated), 0, reason: '171 $onset');
      }
    });

    test('a transplant date Condition with an onset and an end is its '
        'end', () {
      final r = adult([
        _condition('t', '004'),
        withFields('d', '171', {
          ...resolved,
          'onsetDateTime': '2024-01-01',
          'abatementDateTime': '2024-08-20',
        }),
      ]);
      expect(
        undatedTransplant(
          r.patient.observations.observation,
          VaxDate(1980, 1, 1),
        )?.noLaterThan,
        VaxDate(2024, 8, 20),
      );
      expect(_valid(r), 0);
    });

    test('an age with a part of a year, or with only a UCUM code, is '
        'read', () {
      VaxDate? start(Map<String, dynamic> age) => VaxDate.tryFhir(
        periodOfCondition(
          Condition.fromJson(
            withFields('p', '007', {'onsetAge': age})['resource']
                as Map<String, dynamic>,
          ),
          VaxDate(2001, 6, 15),
        ).start,
      );
      expect(start({'value': 20.5, 'unit': 'years'}), VaxDate(2021, 12, 15));
      expect(
        start({
          'value': 20,
          'system': 'http://unitsofmeasure.org',
          'code': 'a',
        }),
        VaxDate(2021, 6, 15),
      );
      expect(
        start({
          'value': 3,
          'system': 'http://unitsofmeasure.org',
          'code': 'mo',
        }),
        VaxDate(2001, 9, 15),
      );
      expect(start({'value': 2, 'unit': 'wk'}), VaxDate(2001, 6, 29));
      expect(start({'value': 20, 'unit': 'furlongs'}), isNull);
    });
  });

  group('fourth review of 2026-12-29: only a single date dates a '
      'transplant', () {
    Map<String, dynamic> withFields(
      String id,
      String code,
      Map<String, dynamic> fields,
    ) => {
      'name': 'condition',
      'resource': <String, dynamic>{
        ..._condition(id, code)['resource'] as Map<String, dynamic>,
        ...fields,
      },
    };
    const resolved = {
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'resolved',
          },
        ],
      },
    };
    Map<String, dynamic> resource(
      String type,
      String system,
      String code,
      Map<String, dynamic> when,
    ) => {
      'name': type.toLowerCase(),
      'resource': {
        'resourceType': type,
        'id': 'x',
        'status': type == 'Procedure' ? 'completed' : 'final',
        'code': {
          'coding': [
            {'system': system, 'code': code},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };
    const sct = 'http://snomed.info/sct';

    test('a recipient record dated before birth shows nothing', () {
      for (final fields in [
        {'onsetDateTime': '1979-06-01'},
        {'recordedDate': '1924-08-20'},
        {'onsetDateTime': '0820'},
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2024-07-05'),
          _dose('h2', '2024-08-05'),
          _dose('h3', '2024-09-05'),
          withFields('t', '004', fields),
        ]);
        expect(_valid(r), 0, reason: '$fields');
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: '$fields',
        );
      }
    });

    test('a transplant no later than 2024-06-30, however it is recorded, '
        'counts no dose before 2024-12-30', () {
      const range = {'start': '2020-01-01', 'end': '2024-06-30'};
      final shapes = <String, List<Map<String, dynamic>>>{
        'date observation over a period': [
          _condition('t', '004'),
          resource('Observation', _cdsi, '171', {'effectivePeriod': range}),
        ],
        'date observation, value over a period': [
          _condition('t', '004'),
          resource('Observation', _cdsi, '171', {'valuePeriod': range}),
        ],
        'date condition with onset and abatement': [
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'onsetDateTime': '2020-01-01',
            'abatementDateTime': '2024-06-30',
          }),
        ],
        'procedure over a period': [
          resource('Procedure', sct, '234336002', {'performedPeriod': range}),
        ],
        'procedure with only an end': [
          resource('Procedure', sct, '234336002', {
            'performedPeriod': {'end': '2024-06-30'},
          }),
        ],
        'date condition ended at an age': [
          // Aged 44 until 2024-12-31, so nothing counts before 2025-06-30.
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'abatementAge': {'value': 44, 'unit': 'years'},
          }),
        ],
        'date condition ended in an age range': [
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'abatementRange': {
              'low': {'value': 40, 'unit': 'years'},
              'high': {'value': 44, 'unit': 'years'},
            },
          }),
        ],
      };
      for (final MapEntry(key: shape, value: records) in shapes.entries) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2024-07-01'),
          _dose('h2', '2024-07-29'),
          _dose('h3', '2024-08-26'),
          ...records,
        ]);
        expect(_valid(r), 0, reason: shape);
        expect(_note(r), hasLength(1), reason: shape);
        expect(
          observationEventDate(r.patient.observations.observation, '171'),
          isNull,
          reason: shape,
        );
      }
    });

    test('a period that starts and ends on one day is that day', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2024-07-01'),
        resource('Procedure', sct, '234336002', {
          'performedPeriod': {
            'start': '2024-06-30T08:00:00Z',
            'end': '2024-06-30T15:00:00Z',
          },
        }),
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        VaxDate(2024, 6, 30),
      );
    });

    test('a transplant date given as text is read before the date the '
        'observation was made', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _condition('t', '004'),
        resource('Observation', _cdsi, '171', {
          'valueString': '2024-08-20',
          'effectiveDateTime': '2020-01-01',
        }),
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        VaxDate(2024, 8, 20),
      );
    });

    test('an age no person reaches gives no date and no error', () {
      for (final years in [9000, 1000000, 1e20]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          withFields('t', '004', {
            'onsetAge': {'value': years, 'unit': 'years'},
          }),
        ]);
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: '$years',
        );
      }
    });

    test('an age whose code is not a length of time in years, months, '
        'weeks or days gives no date', () {
      VaxDate? start(Map<String, dynamic> age) => VaxDate.tryFhir(
        periodOfCondition(
          Condition.fromJson(
            withFields('p', '007', {'onsetAge': age})['resource']
                as Map<String, dynamic>,
          ),
          VaxDate(2001, 6, 15),
        ).start,
      );
      expect(start({'value': 90, 'unit': 'm', 'code': 'min'}), isNull);
      expect(start({'value': 20, 'unit': ' Years '}), VaxDate(2021, 6, 15));
    });
  });

  group('fifth review of 2026-12-29', () {
    Map<String, dynamic> withFields(
      String id,
      String code,
      Map<String, dynamic> fields,
    ) => {
      'name': 'condition',
      'resource': <String, dynamic>{
        ..._condition(id, code)['resource'] as Map<String, dynamic>,
        ...fields,
      },
    };
    const resolved = {
      'clinicalStatus': {
        'coding': [
          {
            'system':
                'http://terminology.hl7.org/CodeSystem/condition-clinical',
            'code': 'resolved',
          },
        ],
      },
    };
    Map<String, dynamic> resource(
      String id,
      String type,
      String system,
      String code,
      Map<String, dynamic> when,
    ) => {
      'name': type.toLowerCase(),
      'resource': {
        'resourceType': type,
        'id': id,
        'status': type == 'Procedure' ? 'completed' : 'final',
        'code': {
          'coding': [
            {'system': system, 'code': code},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };
    const sct = 'http://snomed.info/sct';
    const later = {
      'performedPeriod': {'start': '2024-03-01', 'end': '2024-03-05'},
    };
    List<Map<String, dynamic>> doses(List<String> dates) => [
      for (final (i, d) in dates.indexed) _dose('h$i', d),
    ];

    test('a later transplant recorded over a period outranks an earlier '
        'dated one: "If there was more than one transplant, time from the '
        'most recent" (OpenEvidence 2026-12-27)', () {
      final earlier = <String, List<Map<String, dynamic>>>{
        'procedure': [
          resource('a', 'Procedure', sct, '234336002', {
            'performedDateTime': '2015-03-01',
          }),
        ],
        'date observation': [
          _condition('t', '004'),
          resource('a', 'Observation', _cdsi, '171', {
            'effectiveDateTime': '2015-03-01',
          }),
        ],
        'recipient record': [_condition('t', '004', recorded: '2015-03-01')],
      };
      for (final MapEntry(key: shape, value: records) in earlier.entries) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2016-01-05', '2016-02-05', '2016-03-05']),
          ...records,
          resource('b', 'Procedure', sct, '234336002', later),
        ]);
        expect(_valid(r), 0, reason: shape);
        expect(_hib(r).earliestDate, VaxDate(2024, 9, 5), reason: shape);
        expect(_note(r), hasLength(1), reason: shape);
      }
    });

    test('a transplant date observation whose value is not a readable date '
        'dates nothing', () {
      for (final value in [
        {'valueString': 'January 2024'},
        {
          'dataAbsentReason': {
            'coding': [
              {
                'system':
                    'http://terminology.hl7.org/CodeSystem/data-absent-reason',
                'code': 'unknown',
              },
            ],
          },
        },
        {'valueInteger': 2024},
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2021-01-05', '2021-02-05', '2021-03-05']),
          _condition('t', '004'),
          resource('d', 'Observation', _cdsi, '171', {
            ...value,
            'effectiveDateTime': '2020-01-01',
          }),
        ]);
        expect(_valid(r), 0, reason: '$value');
        expect(_note(r), hasLength(1), reason: '$value');
      }
    });

    test('a transplant date observation answered yes is dated by the date '
        'of the observation', () {
      // Version 2 senders answer "Y" (HL7 table 0136) and date it in OBX-14.
      for (final value in [
        {'valueBoolean': true},
        {
          'valueCodeableConcept': {
            'coding': [
              {
                'system': 'http://terminology.hl7.org/CodeSystem/v2-0136',
                'code': 'Y',
              },
            ],
          },
        },
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('d', 'Observation', _cdsi, '171', {
            ...value,
            'effectiveDateTime': '2020-01-01',
          }),
        ]);
        expect(
          observationEventDate(r.patient.observations.observation, '171'),
          VaxDate(2020, 1, 1),
          reason: '$value',
        );
      }
    });

    test('a recipient record is dated by its onset or recorded date, never '
        'by the day the record was closed', () {
      for (final fields in [
        {'onsetDateTime': '2020-01-01'},
        {'recordedDate': '2020-01-01'},
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2021-01-05', '2021-02-05', '2021-03-05']),
          withFields('t', '004', {
            ...resolved,
            ...fields,
            'abatementDateTime': '2026-11-01',
          }),
        ]);
        expect(_valid(r), 3, reason: '$fields');
      }
    });

    test('a period is no later than its end, whatever its start', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        ...doses(['2024-12-30', '2025-01-27', '2025-02-24']),
        _condition('t', '004'),
        resource('d', 'Observation', _cdsi, '171', {
          'effectivePeriod': {'start': '2024', 'end': '2024-06-30'},
        }),
      ]);
      expect(_valid(r), 3);
      final oneDay = _forecast('1980-01-01', '2026-12-29', [
        _condition('t', '004'),
        resource('d', 'Observation', _cdsi, '171', {
          'effectivePeriod': {'start': '2024-01', 'end': '2024-01-01'},
        }),
      ]);
      expect(
        observationEventDate(oneDay.patient.observations.observation, '171'),
        VaxDate(2024, 1, 1),
      );
    });

    test('the note says dose 1 is due now only while the forecast is held', () {
      // Recorded 2024-01-10: the doses from 2024-07-10 count.
      final counted = _forecast('1980-01-01', '2026-12-29', [
        ...doses(['2024-07-10']),
        _condition('t', '004', recorded: '2024-01-10'),
      ]);
      expect(_valid(counted), 1);
      expect(_note(counted).single.text, isNot(contains('dose 1 is due now')));
      final held = _forecast('1980-01-01', '2026-12-29', [
        _condition('t', '004', recorded: '2026-11-01'),
      ]);
      expect(_note(held).single.text, contains('dose 1 is due now'));
    });

    test('with Hib contraindicated the note gives the latest date and no '
        'due date', () {
      for (final recorded in ['2026-11-01', '2020-01-01']) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004', recorded: recorded),
          _condition('c', '098'),
        ]);
        expect(_hib(r).status, SeriesStatus.contraindicated);
        final text = _note(r).single.text;
        expect(
          text,
          contains('no later than ${recorded.replaceAll('-', '/')}'),
        );
        expect(text, isNot(contains('due')), reason: recorded);
        expect(text, isNot(contains('the forecast counts')), reason: recorded);
      }
    });
  });

  group('sixth review of 2026-12-29', () {
    Map<String, dynamic> withFields(
      String id,
      String code,
      Map<String, dynamic> fields,
    ) => {
      'name': 'condition',
      'resource': <String, dynamic>{
        ..._condition(id, code)['resource'] as Map<String, dynamic>,
        ...fields,
      },
    };
    Map<String, dynamic> resource(
      String id,
      String type,
      String system,
      String code,
      Map<String, dynamic> when,
    ) => {
      'name': type.toLowerCase(),
      'resource': {
        'resourceType': type,
        'id': id,
        'status': type == 'Procedure' ? 'completed' : 'final',
        'code': {
          'coding': [
            {'system': system, 'code': code},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };
    const sct = 'http://snomed.info/sct';
    Map<String, dynamic> coded(String system, String code) => {
      'valueCodeableConcept': {
        'coding': [
          {'system': system, 'code': code},
        ],
      },
    };

    test('a transplant date observation answered no or unknown dates '
        'nothing', () {
      for (final value in [
        {'valueBoolean': false},
        coded('http://terminology.hl7.org/CodeSystem/v2-0136', 'N'),
        coded('http://terminology.hl7.org/CodeSystem/v3-NullFlavor', 'UNK'),
        coded(sct, '261665006'),
        {
          'valueCodeableConcept': {'text': 'date not known'},
        },
      ]) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2021-01-05'),
          _dose('h2', '2021-02-05'),
          _dose('h3', '2021-03-05'),
          _condition('t', '004'),
          resource('d', 'Observation', _cdsi, '171', {
            ...value,
            'effectiveDateTime': '2020-01-01',
          }),
        ]);
        expect(_valid(r), 0, reason: '$value');
        expect(_note(r), hasLength(1), reason: '$value');
      }
    });

    test('a transplant record that starts and gives no end may be a later '
        'transplant: nothing counts and the forecast is held', () {
      final dated = resource('a', 'Observation', _cdsi, '171', {
        'effectiveDateTime': '2015-03-01',
      });
      final procedure = resource('a', 'Procedure', sct, '234336002', {
        'performedDateTime': '2015-03-01',
      });
      final shapes = <String, List<Map<String, dynamic>>>{
        'date observation, value period with only a start': [
          _condition('t', '004'),
          dated,
          resource('b', 'Observation', _cdsi, '171', {
            'valuePeriod': {'start': '2024-03-01'},
          }),
        ],
        'procedure period with only a start': [
          procedure,
          resource('b', 'Procedure', sct, '234336002', {
            'performedPeriod': {'start': '2024-03-01'},
          }),
        ],
        'procedure age range with only a lower age': [
          procedure,
          resource('b', 'Procedure', sct, '234336002', {
            'performedRange': {
              'low': {'value': 44, 'unit': 'years'},
            },
          }),
        ],
        'date condition, onset range with only a lower age': [
          _condition('t', '004'),
          dated,
          withFields('b', '171', {
            'onsetRange': {
              'low': {'value': 44, 'unit': 'years'},
            },
          }),
        ],
        'recipient condition whose onset period starts after it was '
            'recorded': [
          withFields('t', '004', {
            'onsetPeriod': {'start': '2024-03-01'},
            'recordedDate': '2015-03-01',
          }),
        ],
      };
      for (final MapEntry(key: shape, value: records) in shapes.entries) {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _dose('h1', '2016-01-05'),
          _dose('h2', '2016-02-05'),
          _dose('h3', '2016-03-05'),
          ...records,
        ]);
        expect(_valid(r), 0, reason: shape);
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: shape,
        );
      }
    });

    test('a procedure dated by an age or by text is read', () {
      // Aged 44 through 2024-12-31: a later transplant than the 2015 record,
      // no later than that day.
      final age = _forecast('1980-01-01', '2026-12-29', [
        _dose('h1', '2016-01-05'),
        _condition('t', '004', recorded: '2015-03-01'),
        resource('b', 'Procedure', sct, '234336002', {
          'performedAge': {'value': 44, 'unit': 'years'},
        }),
      ]);
      expect(_valid(age), 0);
      expect(_hib(age).earliestDate, VaxDate(2025, 7, 1));
      final text = _forecast('1980-01-01', '2026-12-29', [
        resource('b', 'Procedure', sct, '234336002', {
          'performedString': '2024-03-01',
        }),
      ]);
      expect(
        observationEventDate(text.patient.observations.observation, '171'),
        VaxDate(2024, 3, 1),
      );
    });

    test('a latest day equal to the dated transplant leaves it dated; one '
        'day later does not', () {
      ForecastResult with_(String end) =>
          _forecast('1980-01-01', '2026-12-29', [
            _condition('t', '004'),
            resource('a', 'Observation', _cdsi, '171', {
              'effectiveDateTime': '2024-01-10',
            }),
            resource('b', 'Observation', _cdsi, '171', {
              'effectivePeriod': {'end': end},
            }),
          ]);
      expect(
        observationEventDate(
          with_('2024-01-10').patient.observations.observation,
          '171',
        ),
        VaxDate(2024, 1, 10),
      );
      expect(
        observationEventDate(
          with_('2024-01-11').patient.observations.observation,
          '171',
        ),
        isNull,
      );
    });

    test('an age in a UCUM unit that is not years, months, weeks or days '
        'gives no date', () {
      final c = Condition.fromJson(
        withFields('p', '007', {
              'onsetAge': {
                'value': 20,
                'unit': 'years',
                'system': 'http://unitsofmeasure.org',
                'code': 'us',
              },
            })['resource']
            as Map<String, dynamic>,
      );
      expect(periodOfCondition(c, VaxDate(2001, 6, 15)).start, isNull);
    });
  });

  group('seventh review of 2026-12-30', () {
    Map<String, dynamic> withFields(
      String id,
      String code,
      Map<String, dynamic> fields,
    ) => {
      'name': 'condition',
      'resource': <String, dynamic>{
        ..._condition(id, code)['resource'] as Map<String, dynamic>,
        ...fields,
      },
    };
    Map<String, dynamic> resource(
      String id,
      String type,
      String system,
      String code,
      Map<String, dynamic> when,
    ) => {
      'name': type.toLowerCase(),
      'resource': {
        'resourceType': type,
        'id': id,
        'status': type == 'Procedure' ? 'completed' : 'final',
        'code': {
          'coding': [
            {'system': system, 'code': code},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        ...when,
      },
    };
    const sct = 'http://snomed.info/sct';
    List<Map<String, dynamic>> doses(List<String> dates) => [
      for (final (i, d) in dates.indexed) _dose('h$i', d),
    ];

    test('an age given as "older than" has no latest day: R4B '
        'Quantity.comparator, "the comparator modifies the interpretation of '
        'the value significantly"', () {
      Map<String, dynamic> over(String comparator) => {
        'value': 44,
        'unit': 'years',
        'comparator': comparator,
      };
      for (final comparator in ['>', '>=']) {
        final shapes = <String, List<Map<String, dynamic>>>{
          'date condition onset age': [
            _condition('t', '004'),
            withFields('d', '171', {'onsetAge': over(comparator)}),
          ],
          'procedure age': [
            resource('p', 'Procedure', sct, '234336002', {
              'performedAge': over(comparator),
            }),
          ],
          'procedure upper age': [
            resource('p', 'Procedure', sct, '234336002', {
              'performedRange': {'high': over(comparator)},
            }),
          ],
          'recipient condition onset age': [
            withFields('t', '004', {'onsetAge': over(comparator)}),
          ],
        };
        for (final MapEntry(key: shape, value: records) in shapes.entries) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            ...doses(['2025-10-01', '2025-11-01', '2025-12-01']),
            ...records,
          ]);
          expect(_valid(r), 0, reason: '$shape $comparator');
          expect(
            _hib(r).forecastReason,
            ForecastReason.transplantDateNeeded,
            reason: '$shape $comparator',
          );
        }
      }
      // "Younger than 44" is no later than the last day of age 43.
      final under = _forecast('1980-01-01', '2026-12-29', [
        _condition('t', '004'),
        withFields('d', '171', {
          'onsetAge': {'value': 44, 'unit': 'years', 'comparator': '<'},
        }),
      ]);
      expect(
        undatedTransplant(
          under.patient.observations.observation,
          VaxDate(1980, 1, 1),
        )?.noLaterThan,
        VaxDate(2023, 12, 31),
      );
    });

    test('a transplant date carried as the value of an Observation is '
        'dated by the observation', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        ...doses(['2024-07-10', '2024-08-08', '2024-09-05']),
        _condition('t', '004'),
        {
          'name': 'observation',
          'resource': {
            'resourceType': 'Observation',
            'id': 'o',
            'status': 'final',
            'code': {
              'coding': [
                {'system': 'http://loinc.org', 'code': '30945-0'},
              ],
            },
            'valueCodeableConcept': {
              'coding': [
                {'system': _cdsi, 'code': '171'},
              ],
            },
            'subject': {'reference': 'Patient/1'},
            'effectiveDateTime': '2024-01-10',
          },
        },
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        VaxDate(2024, 1, 10),
      );
      expect(_note(r), isEmpty);
    });

    test('a record that starts before birth and gives no end says '
        'nothing', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        resource('a', 'Procedure', sct, '234336002', {
          'performedDateTime': '2024-01-10',
        }),
        resource('b', 'Procedure', sct, '234336002', {
          'performedPeriod': {'start': '1979-01-01'},
        }),
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        VaxDate(2024, 1, 10),
      );
      expect(_note(r), isEmpty);
    });

    test('with a record that starts and gives no end, the note says so and '
        'does not say no date is on file', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        resource('a', 'Procedure', sct, '234336002', {
          'performedDateTime': '2024-01-10',
        }),
        resource('b', 'Procedure', sct, '234336002', {
          'performedPeriod': {'start': '2025-03-01'},
        }),
      ]);
      final text = _note(r).single.text;
      expect(text, contains('gives no latest day'));
      expect(text, isNot(contains('no transplant date is on file')));
      expect(
        text,
        isNot(contains('No transplant record gives a transplant date')),
      );
    });

    test('a procedure date given as text is read for the transplant only', () {
      // Immune globulin (125) given "2026": undated, as before this change,
      // so the wait before MMR is not timed from 1 January.
      final r = _forecast('2001-06-01', '2026-12-29', [
        resource('g', 'Procedure', _cdsi, '125', {'performedString': '2026'}),
      ]);
      final ig = r.patient.observations.observation!.singleWhere(
        (o) => o.observationCode == '125',
      );
      expect(ig.period?.start, isNull);
    });

    test('a yes beside a no is not a yes', () {
      final r = _forecast('1980-01-01', '2026-12-29', [
        _condition('t', '004'),
        resource('d', 'Observation', _cdsi, '171', {
          'valueCodeableConcept': {
            'coding': [
              {
                'system': 'http://terminology.hl7.org/CodeSystem/v2-0136',
                'code': 'N',
              },
              {
                'system': 'http://terminology.hl7.org/CodeSystem/v2-0532',
                'code': 'Y',
              },
            ],
          },
          'effectiveDateTime': '2020-01-01',
        }),
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        isNull,
      );
    });

    group('eighth review of 2026-12-30', () {
      const resolved = {
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'resolved',
            },
          ],
        },
      };
      const late = ['2024-07-10', '2024-08-08', '2024-09-05'];
      Map<String, dynamic> coding(String system, String code) => {
        'system': system,
        'code': code,
      };
      const yn = 'http://terminology.hl7.org/CodeSystem/v2-0136';
      VaxDate? dateOf(ForecastResult r) =>
          observationEventDate(r.patient.observations.observation, '171');
      void held(ForecastResult r, String reason) {
        expect(_valid(r), 0, reason: reason);
        expect(
          _hib(r).forecastReason,
          ForecastReason.transplantDateNeeded,
          reason: reason,
        );
      }

      test('an abatement age "older than" has no latest day', () {
        const over = {'value': 44, 'unit': 'years', 'comparator': '>'};
        for (final abatement in <Map<String, dynamic>>[
          {'abatementAge': over},
          {
            'abatementRange': {'high': over},
          },
        ]) {
          held(
            _forecast('1980-01-01', '2026-12-29', [
              ...doses(['2025-10-01', '2025-11-01', '2025-12-01']),
              _condition('t', '004'),
              withFields('d', '171', {...resolved, ...abatement}),
            ]),
            '$abatement',
          );
        }
      });

      test('a start given as the year or month of birth, with no end, is '
          'not before birth', () {
        for (final start in ['2025', '2025-06']) {
          held(
            _forecast('2025-06-15', '2026-12-29', [
              ...doses(['2026-01-05', '2026-02-05', '2026-03-05']),
              resource('a', 'Procedure', sct, '234336002', {
                'performedDateTime': '2025-07-01',
              }),
              resource('b', 'Procedure', sct, '234336002', {
                'performedPeriod': {'start': start},
              }),
            ]),
            start,
          );
        }
      });

      test('a transplant date observation whose value says anything but '
          'yes or the date code dates nothing', () {
        Map<String, dynamic> observation(
          String codeSystem,
          String code,
          List<Map<String, dynamic>> value, [
          Map<String, dynamic> more = const {},
        ]) => resource('o', 'Observation', codeSystem, code, {
          'valueCodeableConcept': {'coding': value},
          'effectiveDateTime': '2024-01-10',
          ...more,
        });
        const loinc = 'http://loinc.org';
        const snomedNo = 'http://snomed.info/sct';
        final nothing = <String, Map<String, dynamic>>{
          'date code beside a no': observation(loinc, '30945-0', [
            coding(_cdsi, '171'),
            coding(yn, 'N'),
          ]),
          'date code beside unknown': observation(loinc, '30945-0', [
            coding(_cdsi, '171'),
            coding(snomedNo, '261665006'),
          ]),
          'date code with a reason the value is absent': observation(
            loinc,
            '30945-0',
            [coding(_cdsi, '171')],
            {
              'dataAbsentReason': {
                'coding': [
                  coding(
                    'http://terminology.hl7.org/CodeSystem/data-absent-reason',
                    'unknown',
                  ),
                ],
              },
            },
          ),
          'yes beside a no of another system': observation(_cdsi, '171', [
            coding(yn, 'Y'),
            coding(snomedNo, '373067005'),
          ]),
        };
        for (final MapEntry(key: name, value: o) in nothing.entries) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            ...doses(late),
            _condition('t', '004'),
            o,
          ]);
          expect(dateOf(r), isNull, reason: name);
          held(r, name);
        }
        // The observation's own code repeated as its value says nothing
        // against the date.
        final own = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          observation(_cdsi, '171', [coding(_cdsi, '171')]),
        ]);
        expect(dateOf(own), VaxDate(2024, 1, 10));
      });

      test('a Procedure coded as the transplant date is read like any '
          'transplant Procedure', () {
        final text = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('p', 'Procedure', _cdsi, '171', {
            'performedString': '2024-01-10',
          }),
        ]);
        expect(dateOf(text), VaxDate(2024, 1, 10));
        for (final when in <Map<String, dynamic>>[
          {
            'performedAge': {'value': 44, 'unit': 'years', 'comparator': '>'},
          },
          {
            'performedRange': {
              'low': {'value': 46, 'unit': 'years'},
            },
          },
        ]) {
          held(
            _forecast('1980-01-01', '2026-12-29', [
              ...doses(late),
              resource('a', 'Procedure', sct, '234336002', {
                'performedDateTime': '2024-01-10',
              }),
              resource('p', 'Procedure', _cdsi, '171', when),
            ]),
            '$when',
          );
        }
      });

      test('an onset that starts after the abatement, with no end, has no '
          'latest day', () {
        for (final onset in <Map<String, dynamic>>[
          {
            'onsetPeriod': {'start': '2025-03-01'},
          },
          {
            'onsetRange': {
              'low': {'value': 45, 'unit': 'years'},
            },
          },
        ]) {
          held(
            _forecast('1980-01-01', '2026-12-29', [
              ...doses(late),
              _condition('t', '004'),
              withFields('d', '171', {
                ...resolved,
                ...onset,
                'abatementDateTime': '2024-01-01',
              }),
            ]),
            '$onset',
          );
        }
      });

      test('the note names the record that has no end', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('o', 'Observation', _cdsi, '171', {
            'valuePeriod': {'start': '2025-03-01'},
          }),
        ]);
        final note = _note(r).single;
        expect(note.references, contains('Observation/o'));
        expect(note.text, contains('Give each transplant record its date'));
      });
    });

    group('ninth review of 2026-12-30', () {
      Map<String, dynamic> status(String code) => {
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': code,
            },
          ],
        },
      };
      VaxDate? dateOf(ForecastResult r) =>
          observationEventDate(r.patient.observations.observation, '171');

      test('an abatement that gives no latest day leaves none, beside a '
          'dated recipient record too', () {
        for (final abatement in <Map<String, dynamic>>[
          {
            'abatementRange': {
              'low': {'value': 45, 'unit': 'years'},
            },
          },
          {
            'abatementPeriod': {'start': '2025-01-01'},
          },
          {'abatementString': 'unknown'},
          {
            'abatementAge': {'value': 45, 'unit': 'h'},
          },
        ]) {
          for (final onset in <Map<String, dynamic>>[
            {},
            {'onsetDateTime': '2020-01-10'},
          ]) {
            final r = _forecast('1980-01-01', '2026-12-29', [
              ...doses(['2020-08-01', '2023-07-10', '2024-07-10']),
              _condition('t', '004', recorded: '2020-01-01'),
              withFields('d', '171', {
                ...status('resolved'),
                ...onset,
                ...abatement,
              }),
            ]);
            expect(_valid(r), 0, reason: '$abatement $onset');
            expect(
              _hib(r).forecastReason,
              ForecastReason.transplantDateNeeded,
              reason: '$abatement $onset',
            );
          }
        }
      });

      test('an abatement is read whatever the status says (R4B con-4 makes '
          'active with an abatement an error; the later day is kept)', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2024-07-10', '2024-08-08', '2024-09-05']),
          _condition('t', '004'),
          withFields('d', '171', {
            ...status('active'),
            'onsetDateTime': '2024-01-10',
            'abatementDateTime': '2025-01-01',
          }),
        ]);
        expect(dateOf(r), isNull);
        expect(_valid(r), 0);
        expect(
          undatedTransplant(
            r.patient.observations.observation,
            VaxDate(1980, 1, 1),
          )?.noLaterThan,
          VaxDate(2025, 1, 1),
        );
      });

      test('a date value with a reason the value is absent dates nothing', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('o', 'Observation', _cdsi, '171', {
            'valueDateTime': '2024-01-10',
            'dataAbsentReason': {
              'coding': [
                {
                  'system': 'http://terminology.hl7.org/CodeSystem/data-absent-reason',
                  'code': 'unknown',
                },
              ],
            },
          }),
        ]);
        expect(dateOf(r), isNull);
      });

      test('a yes stays a yes only beside codings that visibly repeat '
          'it', () {
        ForecastResult answered(List<Map<String, dynamic>> beside) =>
            _forecast('1980-01-01', '2026-12-29', [
              _condition('t', '004'),
              resource('o', 'Observation', _cdsi, '171', {
                'valueCodeableConcept': {
                  'coding': [
                    {
                      'system': 'http://terminology.hl7.org/CodeSystem/v2-0136',
                      'code': 'Y',
                      'display': 'Yes',
                    },
                    ...beside,
                  ],
                },
                'effectiveDateTime': '2024-01-10',
              }),
            ]);
        for (final same in <Map<String, dynamic>>[
          {'system': 'urn:oid:1.2.3.4', 'code': '1', 'display': 'Yes'},
          {
            'system': 'http://snomed.info/sct',
            'code': '373066001',
            'display': 'yes',
          },
        ]) {
          expect(dateOf(answered([same])), VaxDate(2024, 1, 10));
        }
        for (final other in <Map<String, dynamic>>[
          {
            'system': 'urn:oid:2.16.840.1.113883.5.1008',
            'code': 'UNK',
            'display': 'unknown',
          },
          {'system': 'urn:oid:1.2.3.4', 'code': 'N', 'display': 'No'},
          {'system': 'http://loinc.org', 'code': 'LA32-8'},
          {'system': 'http://hl7.org/fhir/v2/0136', 'code': 'N'},
        ]) {
          expect(dateOf(answered([other])), isNull, reason: '$other');
        }
      });

      test('an abatement period written the wrong way round ends on its '
          'later day', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          withFields('d', '171', {
            ...status('resolved'),
            'abatementPeriod': {'start': '2025-06-01', 'end': '2025-01-01'},
          }),
        ]);
        expect(
          undatedTransplant(
            r.patient.observations.observation,
            VaxDate(1980, 1, 1),
          )?.noLaterThan,
          VaxDate(2025, 6, 1),
        );
      });

      test('a lower age "younger than" with no upper age gives no latest '
          'day', () {
        for (final range in <Map<String, dynamic>>[
          {
            'abatementRange': {
              'low': {'value': 45, 'unit': 'years', 'comparator': '<'},
            },
          },
          {
            'onsetRange': {
              'low': {'value': 45, 'unit': 'years', 'comparator': '<'},
            },
          },
        ]) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            ...doses(['2025-10-01', '2025-11-01', '2025-12-01']),
            _condition('t', '004', recorded: '2020-01-01'),
            withFields('d', '171', {...status('resolved'), ...range}),
          ]);
          expect(_valid(r), 0, reason: '$range');
          expect(
            _hib(r).forecastReason,
            ForecastReason.transplantDateNeeded,
            reason: '$range',
          );
        }
      });

      test('the note for a record with no latest day says only what is '
          'true of every such record', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          withFields('d', '171', {
            ...status('resolved'),
            'abatementAge': {'value': 45, 'unit': 'years', 'comparator': '>'},
          }),
        ]);
        final text = _note(r).single.text;
        expect(text, contains('gives no latest day'));
        expect(text, isNot(contains('gives a start and no end')));
        expect(text, isNot(contains('that record')));
      });
    });

    group('eleventh review of 2026-12-30', () {
      VaxDate? dateOf(ForecastResult r) =>
          observationEventDate(r.patient.observations.observation, '171');
      const yn = 'http://terminology.hl7.org/CodeSystem/v2-0136';
      const resolved = {
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'resolved',
            },
          ],
        },
      };

      test('the text beside a date code and a yes must repeat one of '
          'them', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('o', 'Observation', 'http://loinc.org', '30945-0', {
            'valueCodeableConcept': {
              'coding': [
                {'system': _cdsi, 'code': '171'},
                {'system': yn, 'code': 'Y', 'display': 'Yes'},
              ],
              'text': 'No',
            },
            'effectiveDateTime': '2024-01-10',
          }),
        ]);
        expect(dateOf(r), isNull);
      });

      test('an abatement period wholly before birth says nothing', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          resource('p', 'Procedure', sct, '234336002', {
            'performedDateTime': '2023-01-10',
          }),
          withFields('d', '171', {
            ...resolved,
            'onsetDateTime': '2024-01-10',
            'abatementPeriod': {'start': '1970-01-01', 'end': '1975-01-01'},
          }),
        ]);
        expect(
          undatedTransplant(
            r.patient.observations.observation,
            VaxDate(1980, 1, 1),
          )?.noLaterThan,
          VaxDate(2024, 1, 10),
        );
      });

      test('a lower age that cannot be read says nothing, "younger than" '
          'or not', () {
        for (final comparator in <String?>[null, '<']) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            resource('p', 'Procedure', sct, '234336002', {
              'performedDateTime': '2024-01-10',
            }),
            withFields('d', '171', {
              'onsetRange': {
                'low': {'value': 45, 'unit': 'h', 'comparator': ?comparator},
              },
            }),
          ]);
          expect(dateOf(r), VaxDate(2024, 1, 10), reason: '$comparator');
          expect(_note(r), isEmpty, reason: '$comparator');
        }
      });

      test('an abatement period with a year for its start is not the wrong '
          'way round', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'abatementPeriod': {'start': '2025', 'end': '2025-07'},
          }),
        ]);
        expect(
          undatedTransplant(
            r.patient.observations.observation,
            VaxDate(1980, 1, 1),
          )?.noLaterThan,
          VaxDate(2025, 7, 31),
        );
        // With an onset that starts after it and gives no end: held.
        final open = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2026-08-01', '2026-10-01', '2026-12-01']),
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'onsetPeriod': {'start': '2025-09-01'},
            'abatementPeriod': {'start': '2025', 'end': '2025-07'},
          }),
        ]);
        expect(_valid(open), 0);
        expect(_hib(open).forecastReason, ForecastReason.transplantDateNeeded);
      });

      test('a lower age "younger than" beside an upper age that cannot be '
          'read gives no latest day, as without the comparator', () {
        for (final comparator in <String?>[null, '<']) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            ...doses(['2024-07-10', '2024-08-08', '2024-09-05']),
            resource('p', 'Procedure', sct, '234336002', {
              'performedDateTime': '2024-01-10',
            }),
            withFields('d', '171', {
              'onsetRange': {
                'low': {
                  'value': 44,
                  'unit': 'years',
                  'comparator': ?comparator,
                },
                'high': {'value': 45, 'unit': 'h'},
              },
            }),
          ]);
          expect(_valid(r), 0, reason: '$comparator');
        }
      });

      test('thirteenth review: a lower age beside an upper age "older '
          'than" that cannot be read gives no latest day', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2023-07-10', '2024-07-10', '2024-08-08']),
          resource('p', 'Procedure', sct, '234336002', {
            'performedDateTime': '2023-01-10',
          }),
          withFields('d', '171', {
            'onsetRange': {
              'low': {'value': 44, 'unit': 'years'},
              'high': {'value': 45, 'unit': 'h', 'comparator': '>'},
            },
          }),
        ]);
        expect(_valid(r), 0);
        expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
      });

      test('fourteenth review: the readable lower age is kept as the '
          'start when the upper age cannot be read', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2024-07-10', '2024-08-08', '2024-09-05']),
          _condition('t', '004'),
          withFields('d', '171', {
            ...resolved,
            'onsetRange': {
              'low': {'value': 44, 'unit': 'years'},
              'high': {'value': 45, 'unit': 'h', 'comparator': '>'},
            },
            'abatementDateTime': '2023-06-01',
          }),
        ]);
        expect(_valid(r), 0);
        expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
      });

      test('fourteenth review: an age that is not a number gives no date '
          'and does not stop the forecast', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          resource('p', 'Procedure', sct, '234336002', {
            'performedRange': {
              'low': {'value': double.nan, 'unit': 'years'},
              'high': {'value': 45, 'unit': 'h', 'comparator': '>'},
            },
          }),
        ]);
        expect(dateOf(r), isNull);
      });

      test('fifteenth review: a recipient record recorded before the '
          'lower age of such a range has no date; a pregnancy with an onset '
          'age that is not a number does not stop the forecast', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          ...doses(['2024-07-10', '2024-08-08', '2024-09-05']),
          withFields('t', '004', {
            'recordedDate': '2023-06-01',
            'onsetRange': {
              'low': {'value': 44, 'unit': 'years'},
              'high': {'value': 45, 'unit': 'h', 'comparator': '>'},
            },
          }),
        ]);
        expect(_valid(r), 0);
        expect(_hib(r).forecastReason, ForecastReason.transplantDateNeeded);
        expect(
          () => _forecast('1980-01-01', '2026-12-29', [
            withFields('g', '007', {
              'onsetAge': {'value': double.nan, 'unit': 'years'},
            }),
          ]),
          returnsNormally,
        );
      });

      test('the date code alone is dated whatever its text; a blank text '
          'or display is no text', () {
        Map<String, dynamic> observation(Map<String, dynamic> value) =>
            resource('o', 'Observation', 'http://loinc.org', '30945-0', {
              'valueCodeableConcept': value,
              'effectiveDateTime': '2024-01-10',
            });
        for (final value in <Map<String, dynamic>>[
          {
            'coding': [
              {'system': _cdsi, 'code': '171'},
            ],
            'text': 'Date of hematopoietic stem cell transplant',
          },
          {
            'coding': [
              {'system': yn, 'code': 'Y', 'display': 'Yes'},
              {'system': _cdsi, 'code': '171'},
            ],
            'text': ' ',
          },
        ]) {
          final r = _forecast('1980-01-01', '2026-12-29', [
            _condition('t', '004'),
            observation(value),
          ]);
          expect(dateOf(r), VaxDate(2024, 1, 10), reason: '$value');
        }
        final blank = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          observation({
            'coding': [
              {'system': yn, 'code': 'Y', 'display': ' '},
              {'system': yn, 'code': 'N', 'display': ' '},
            ],
          }),
        ]);
        expect(dateOf(blank), isNull);
      });

      test('a record that dates nothing is not called dateless in the '
          'note', () {
        final r = _forecast('1980-01-01', '2026-12-29', [
          _condition('t', '004'),
          resource('o', 'Observation', _cdsi, '171', {
            'valueString': 'not known',
            'effectiveDateTime': '2024-01-10',
          }),
        ]);
        final text = _note(r).single.text;
        expect(text, contains('No transplant record gives a transplant date'));
      });
    });
  });

  test('the reply marks the held forecast conditional, with the reason', () {
    final reply = forecastFromParameters(
      Parameters.fromJson(<String, dynamic>{
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-12-29'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '1980-01-01',
              'gender': 'female',
            },
          },
          _condition('t', '004'),
        ],
      }),
    );
    final json = reply.toJson().toString();
    expect(json, contains('transplant-date-needed'));
    expect(json, contains('conditional'));
    expect(
      json,
      contains('Needed, on hold until the transplant date is entered'),
    );
    expect(json, isNot(contains('CD4')));
  });
}

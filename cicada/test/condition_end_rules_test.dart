import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-27 (cicada_generator/lib/crosswalk/oe_answers/
/// condition-end-date-2026-12-27.md). An end date clears a temporary state
/// on that date; a permanent history "Does not clear; flag for clinician
/// review"; a transplant's end date does "Nothing"; a partial end date is the
/// last day of its month. For an interval from an event known only by its end
/// date: a transplant is timed from that end, labelled provisional, and doses
/// before the end are not counted (no "cannot evaluate" status exists; see
/// observationEventDate); antiretroviral therapy is never timed from it,
/// and MMR is not forecast from the ART series.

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

Map<String, dynamic> _dose(String id, String cvx, String date) => {
  'name': 'immunization',
  'resource': {
    'resourceType': 'Immunization',
    'id': id,
    'status': 'completed',
    'patient': {'reference': 'Patient/1'},
    'vaccineCode': {
      'coding': [
        {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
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

Set<String> _notes(ForecastResult r) =>
    r.patient.clinicalNotes.map((n) => n.code).toSet();

List<VaccineGroupForecast> _group(ForecastResult r, String name) =>
    r.vaccineGroupForecasts[name] ?? const [];

void main() {
  group('a partial end date is the last day of its month', () {
    VaxObservation ending(String end) => VaxObservation(
      observationCode: '007',
      period: Period.fromJson({'start': '2026-01-01', 'end': end}),
    );

    test('a month', () {
      expect(ending('2026-11').isCurrentOn(VaxDate(2026, 11, 30)), isTrue);
      expect(ending('2026-11').isCurrentOn(VaxDate(2026, 12, 1)), isFalse);
    });

    test('a year', () {
      expect(ending('2026').isCurrentOn(VaxDate(2026, 12, 31)), isTrue);
      expect(ending('2026').isCurrentOn(VaxDate(2027, 1, 1)), isFalse);
    });

    test("a Condition's abatement of a month: last day applying is the day "
        'before the last of the month', () {
      final c = Condition.fromJson(
        _condition(
              'c',
              '030',
              onset: '2027-01-02',
              abatement: '2027-01',
            )['resource']
            as Map<String, dynamic>,
      );
      expect(
        periodOfCondition(c, VaxDate(2000, 1, 1)).end?.valueString,
        startsWith('2027-01-30'),
      );
    });
  });

  group('a lasting history ignores its end date', () {
    // CDSi 028 Intussusception contraindicates rotavirus vaccine.
    final ended = _forecast('2025-12-01', '2026-03-01', [
      _condition('i', '028', onset: '2026-01-05', abatement: '2026-01-20'),
    ]);

    test('intussusception that "resolved" still contraindicates rotavirus', () {
      expect(
        _group(ended, 'Rotavirus').map((f) => f.status),
        everyElement(SeriesStatus.contraindicated),
      );
    });

    test('and a note asks the clinician to review the record', () {
      final note = ended.patient.clinicalNotes.singleWhere(
        (n) => n.code == 'ended-record-still-counts',
      );
      expect(note.observations, ['028']);
      expect(note.references, ['Condition/i']);
    });

    test('the note gives the date the record states', () {
      final note = ended.patient.clinicalNotes.singleWhere(
        (n) => n.code == 'ended-record-still-counts',
      );
      expect(note.text, contains(VaxDate(2026, 1, 20).toString()));
    });

    test('encephalopathy after a pertussis dose that "resolved" still '
        'contraindicates DTaP', () {
      final r = _forecast('2024-01-01', '2026-03-01', [
        _dose('d1', '20', '2024-03-01'),
        _dose('d2', '20', '2024-05-01'),
        _condition('e', '079', onset: '2024-05-03', abatement: '2024-05-20'),
      ]);
      expect(_notes(r), contains('ended-record-still-counts'));
      expect(
        r.patient.observations.observation
            ?.where((o) => o.observationCode == '079')
            .every((o) => o.isCurrentOn(VaxDate(2026, 3, 1))),
        isTrue,
      );
    });

    test('the note fires on the abatement date itself', () {
      final r = _forecast('2025-12-01', '2026-03-01', [
        _condition('i', '028', onset: '2026-01-05', abatement: '2026-03-01'),
      ]);
      expect(_notes(r), contains('ended-record-still-counts'));
    });

    test('no note while the record is open', () {
      final open = _forecast('2025-12-01', '2026-03-01', [
        _condition('i', '028', onset: '2026-01-05'),
      ]);
      expect(_notes(open), isNot(contains('ended-record-still-counts')));
    });
  });

  test('a solid organ transplant marked resolved still contraindicates '
      'MMR', () {
    final r = _forecast('2022-01-01', '2026-03-01', [
      _condition('t', '157', onset: '2025-01-01', abatement: '2025-02-01'),
    ]);
    expect(
      _group(r, 'MMR').map((f) => f.status),
      everyElement(SeriesStatus.contraindicated),
    );
    expect(_notes(r), isNot(contains('ended-record-still-counts')));
  });

  group('a transplant known only by an end date', () {
    final observations = [
      VaxObservation(
        observationCode: '171',
        period: Period.fromJson({'end': '2026-01-31'}),
      ),
    ];

    // Until 2026-12-29 the end stood in as the transplant date, so a dose
    // the day after it counted. OpenEvidence 2026-12-27: "An end date is
    // never substituted for a missing event date. It may be used only as the
    // latest possible date"; 2026-12-29: "Count none of the doses on record
    // unless one can be shown to fall at least 6 months after the
    // transplant".
    test('is the latest the transplant can have been, not its date', () {
      expect(observationEventDate(observations, '171'), isNull);
      expect(
        undatedTransplant([
          VaxObservation(observationCode: '004'),
          ...observations,
        ], VaxDate(2020, 1, 1))?.firstRecorded,
        VaxDate(2026, 1, 31),
      );
    });

    test('the most recent of several transplants', () {
      expect(
        observationEventDate([
          VaxObservation(
            observationCode: '171',
            period: Period.fromJson({'start': '2024-03-01'}),
          ),
          VaxObservation(
            observationCode: '171',
            period: Period.fromJson({'start': '2025-09-01'}),
          ),
        ], '171'),
        VaxDate(2025, 9, 1),
      );
    });

    test('Hib is held, with a note giving the end plus 6 months as the '
        'latest date', () {
      // "If it has not passed: show 'transplant date needed', with end date
      // + 6 months as a provisional latest date" (2026-12-27).
      final r = _forecast('2020-01-01', '2026-03-01', [
        _condition('h', '004'),
        _condition('d', '171', abatement: '2026-02-01'),
      ]);
      final hib = _group(r, 'Hib').singleWhere((f) => f.isRiskForecast);
      expect(hib.forecastReason, ForecastReason.transplantDateNeeded);
      expect(hib.earliestDate, isNull);
      expect(_notes(r), contains('transplant-date-needed'));
      expect(
        r.patient.clinicalNotes
            .singleWhere((n) => n.code == 'transplant-date-needed')
            .text,
        contains('2026/08/01'),
      );
    });

    test('once the end plus 6 months has passed, dose 1 is due', () {
      final r = _forecast('2020-01-01', '2026-09-01', [
        _condition('h', '004'),
        _condition('d', '171', abatement: '2026-02-01'),
      ]);
      final hib = _group(r, 'Hib').singleWhere((f) => f.isRiskForecast);
      expect(hib.forecastReason, isNot(ForecastReason.transplantDateNeeded));
      expect(hib.earliestDate, VaxDate(2026, 8, 1));
    });

    test('childhood Hib doses before it do not complete the series after '
        'the transplant', () {
      final r = _forecast('2020-01-01', '2026-03-01', [
        _dose('h1', '48', '2020-03-01'),
        _dose('h2', '48', '2020-05-01'),
        _dose('h3', '48', '2020-07-01'),
        _dose('h4', '48', '2021-01-01'),
        _condition('h', '004', onset: '2026-01-15'),
        _condition('d', '171', abatement: '2026-02-01'),
      ]);
      final hib = _group(r, 'Hib').singleWhere((f) => f.isRiskForecast);
      expect(hib.status, SeriesStatus.notComplete);
      expect(hib.forecastReason, ForecastReason.transplantDateNeeded);
    });
  });

  group('antiretroviral therapy', () {
    // Perinatal HIV, MMR given before ART (026), two MMR doses.
    List<Map<String, dynamic>> records(Map<String, dynamic> art) => [
      _condition('hiv', '026', onset: '2018-01-01'),
      _dose('m1', '03', '2019-02-01'),
      _dose('m2', '03', '2022-02-01'),
      art,
    ];

    test('under way: MMR revaccination 6 months from its start', () {
      final r = _forecast(
        '2018-01-01',
        '2026-03-01',
        records(_condition('art', '120', onset: '2026-01-01')),
      );
      expect(
        _group(r, 'MMR').map((f) => f.earliestDate),
        contains(VaxDate(2026, 7, 1)),
      );
      expect(_notes(r), isNot(contains('art-start-date-needed')));
    });

    test('known only by an end date: no MMR from the ART series, and a '
        'note', () {
      final r = _forecast(
        '2018-01-01',
        '2026-03-01',
        records(_condition('art', '120', abatement: '2026-02-01')),
      );
      expect(
        _group(r, 'MMR').map((f) => f.status),
        everyElement(SeriesStatus.complete),
      );
      expect(_notes(r), contains('art-start-date-needed'));
    });

    test('marked inactive with no end date: the same', () {
      final c = _condition('art', '120', onset: '2025-01-01');
      ((c['resource'] as Map<String, dynamic>)['clinicalStatus']
          as Map<String, dynamic>)['coding'] = [
        {
          'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
          'code': 'inactive',
        },
      ];
      final r = _forecast('2018-01-01', '2026-03-01', records(c));
      expect(
        _group(r, 'MMR').map((f) => f.status),
        everyElement(SeriesStatus.complete),
      );
      expect(_notes(r), contains('art-start-date-needed'));
    });

    test('ended: the same', () {
      final r = _forecast(
        '2018-01-01',
        '2026-03-01',
        records(
          _condition(
            'art',
            '120',
            onset: '2025-01-01',
            abatement: '2025-06-01',
          ),
        ),
      );
      expect(
        _group(r, 'MMR').map((f) => f.status),
        everyElement(SeriesStatus.complete),
      );
      expect(_notes(r), contains('art-start-date-needed'));
    });
  });

  test('a delivery dated only to the month ends the pregnancy on its last '
      'day', () {
    Map<String, dynamic> icd(String id, String code, String onset) => {
      'name': 'condition',
      'resource': {
        'resourceType': 'Condition',
        'id': id,
        'code': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/icd-10-cm', 'code': code},
          ],
        },
        'subject': {'reference': 'Patient/1'},
        'onsetDateTime': onset,
      },
    };
    final r = _forecast('1995-01-01', '2026-03-15', [
      icd('p', 'Z3A.30', '2026-01-01'),
      icd('d', 'Z39.2', '2026-03'),
    ]);
    expect(pregnantOn(r.patient, VaxDate(2026, 3, 15)), isTrue);
    expect(pregnantOn(r.patient, VaxDate(2026, 4, 1)), isFalse);
  });

  test('a Hib dose less than 6 months after the latest date the transplant '
      'can have been is not counted, and the note says so', () {
    final r = _forecast('2020-01-01', '2026-03-01', [
      _dose('h1', '48', '2025-07-15'),
      _dose('h2', '48', '2025-09-15'),
      _dose('h3', '48', '2025-11-15'),
      _condition('h', '004'),
      _condition('d', '171', abatement: '2026-02-01'),
    ]);
    expect(
      _group(r, 'Hib').singleWhere((f) => f.isRiskForecast).forecastReason,
      ForecastReason.transplantDateNeeded,
    );
    expect(
      r.patient.clinicalNotes
          .singleWhere((n) => n.code == 'transplant-date-needed')
          .text,
      contains('were not counted'),
    );
  });

  test("a transplant date record's latest date outranks an earlier recipient "
      'record: it may be a later transplant ("If there was more than one '
      'transplant, time from the most recent")', () {
    final r = _forecast('2020-01-01', '2026-03-01', [
      _dose('h1', '48', '2025-07-15'),
      _dose('h2', '48', '2025-09-15'),
      _dose('h3', '48', '2025-11-15'),
      _condition('h', '004', onset: '2025-01-10'),
      _condition('d', '171', abatement: '2026-02-01'),
    ]);
    expect(
      _group(r, 'Hib').singleWhere((f) => f.isRiskForecast).forecastReason,
      ForecastReason.transplantDateNeeded,
    );
  });
}

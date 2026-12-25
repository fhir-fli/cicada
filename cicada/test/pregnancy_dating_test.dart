import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-24 (cicada_generator/lib/crosswalk/oe_answers/
/// engine-pregnancy-dating-recall-2026-12-24.md and v2-followup-2026-12-24.md
/// 1g): CDSi observation 170, Onset of pregnancy, is gestational week 0, dated
/// from the chart; with nothing to date it the Tdap and RSV series are
/// indicated, timing unknown, not due. Measured before: a pregnant woman with
/// Z34.90 got the Tdap risk series due from her birth date.
const _icd = 'http://hl7.org/fhir/sid/icd-10-cm';
const _loinc = 'http://loinc.org';

Map<String, dynamic> _condition(String id, String code, String onset) => {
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
    'subject': {'reference': 'Patient/1'},
    'code': {
      'coding': [
        {'system': _icd, 'code': code},
      ],
    },
    'onsetDateTime': onset,
  },
};

Map<String, dynamic> _dueDate(String code, String due, String recorded) => {
  'name': 'observation',
  'resource': {
    'resourceType': 'Observation',
    'id': 'edd-$code',
    'status': 'final',
    'subject': {'reference': 'Patient/1'},
    'code': {
      'coding': [
        {'system': _loinc, 'code': code},
      ],
    },
    'effectiveDateTime': recorded,
    'valueDateTime': due,
  },
};

ForecastResult _forecast(
  List<Map<String, dynamic>> resources, {
  String assessed = '2026-10-15',
}) => evaluateForForecast(
  Parameters.fromJson(<String, dynamic>{
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': assessed},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': '1',
          'birthDate': '2000-01-01',
          'gender': 'female',
        },
      },
      ...resources,
    ],
  }),
);

/// The series in [disease] that counts from observation 170.
VaxSeries _pregnancySeries(ForecastResult r, String disease) => r
    .agMap[disease]!
    .groups
    .values
    .expand((g) => g.series)
    .firstWhere(
      (s) =>
          s.series.seriesDose?.first.preferableInterval?.any(
            (i) => i.fromRelevantObs?.code == '170',
          ) ??
          false,
    );

String? _d(VaxDate? d) => d?.toString().substring(0, 10).replaceAll('/', '-');

void main() {
  test('no gestational age: Tdap and RSV indicated, timing unknown', () {
    final r = _forecast([_condition('p', 'Z34.90', '2026-10-10')]);
    for (final disease in ['Pertussis', 'RSV']) {
      final s = _pregnancySeries(r, disease);
      expect(
        s.forecastReason,
        ForecastReason.pregnancyTimingUnknown,
        reason: disease,
      );
      expect(s.candidateEarliestDate, isNull, reason: disease);
      expect(s.adjustedPastDueDate, isNull, reason: disease);
    }
  });

  test('Z3A.30 dates week 0; RSV runs day 14 through day 42 (1a)', () {
    // Recorded 2026-10-10 at 30 completed weeks: week 0 2026-03-14 at the
    // latest. OpenEvidence's example: "RSV runs from day 14 through day 42
    // after the record."
    final r = _forecast([_condition('p', 'Z3A.30', '2026-10-10')]);
    final tdap = _pregnancySeries(r, 'Pertussis');
    expect(_d(tdap.candidateEarliestDate), '2026-09-19'); // week 0 + 27 weeks
    final rsv = _pregnancySeries(r, 'RSV');
    expect(_d(rsv.candidateEarliestDate), '2026-10-24');
    expect(_d(rsv.adjustedPastDueDate), '2026-11-21');
  });

  test('third trimester: Tdap due now, RSV timing unknown (1c)', () {
    final r = _forecast([_condition('p', 'O09.893', '2026-10-10')]);
    final tdap = _pregnancySeries(r, 'Pertussis');
    expect(_d(tdap.candidateEarliestDate), '2026-10-03');
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyTimingUnknown);
    expect(
      r.patient.observations.pregnancyDating?.confirmGestationalAge,
      isTrue,
    );
  });

  test('second trimester: Tdap due no later than 91 days after (1c)', () {
    final r = _forecast([_condition('p', 'O09.892', '2026-10-10')]);
    final tdap = _pregnancySeries(r, 'Pertussis');
    expect(_d(tdap.candidateEarliestDate), '2027-01-09');
  });

  test('a due date dates week 0 exactly (1d)', () {
    // Due 2026-12-01: week 0 = 280 days earlier, 2026-02-24.
    final r = _forecast([
      _condition('p', 'Z34.90', '2026-10-05'),
      _dueDate('11778-8', '2026-12-01', '2026-10-05'),
    ]);
    final rsv = _pregnancySeries(r, 'RSV');
    expect(_d(rsv.candidateEarliestDate), '2026-10-06');
    expect(_d(rsv.adjustedPastDueDate), '2026-11-09');
    expect(r.patient.observations.pregnancyDating?.datesDisagree, isFalse);
  });

  test('sources more than 7 days apart: the due date wins, flagged (1e)', () {
    final r = _forecast([
      _condition('p', 'Z3A.30', '2026-10-10'),
      _dueDate('11778-8', '2026-12-01', '2026-10-05'),
    ]);
    final dating = r.patient.observations.pregnancyDating!;
    expect(dating.datesDisagree, isTrue);
    expect(_d(dating.tdapWeek0), '2026-02-24');
  });

  test('past 36 weeks 6 days the RSV window has closed (1b)', () {
    // Z3A.38 on 2026-10-10: week 0 2026-01-17 at the latest.
    final r = _forecast([_condition('p', 'Z3A.38', '2026-10-10')]);
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.seriesStatus, SeriesStatus.notRecommended);
    expect(rsv.forecastReason, ForecastReason.pregnancyWindowClosed);
  });

  test('a window that ends before the RSV season starts is closed (1)', () {
    // Z3A.34 on 2026-08-10: the window ends 2026-08-24; CDC's maternal
    // season starts 2026-09-01.
    final r = _forecast([
      _condition('p', 'Z3A.34', '2026-08-10'),
    ], assessed: '2026-08-15');
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyWindowClosed);
  });

  test('a window that opens after the RSV season ends is closed (1)', () {
    // Due 2027-04-16: week 0 2026-07-10, window from 2027-02-19; CDC's
    // maternal season ends 2027-01-31.
    final r = _forecast([
      _condition('p', 'Z34.90', '2026-11-01'),
      _dueDate('11778-8', '2027-04-16', '2026-11-01'),
    ], assessed: '2026-12-01');
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyWindowClosed);
  });

  test("an old Z3A.49 says nothing about this pregnancy (1c, 1f)", () {
    final r = _forecast([
      _condition('old', 'Z3A.49', '2024-06-01'),
      _condition('born', 'Z37.0', '2024-06-05'),
      _condition('p', 'Z34.90', '2026-10-01'),
    ]);
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyTimingUnknown);
    expect(r.patient.observations.pregnancyDating, isNull);
  });

  test('after a delivery the woman is no longer pregnant (1f)', () {
    // Z34.90 sets no week 0; the delivery 19 days later ends it.
    final r = _forecast([
      _condition('p', 'Z34.90', '2026-08-01'),
      _condition('born', 'Z37.0', '2026-08-20'),
    ]);
    expect(
      r.patient.clinicalNotes.map((n) => n.code),
      isNot(contains('pregnancy-timing-unknown')),
    );
  });

  test(
    'sources that agree on today being outside the window: no note (1e)',
    () {
      // Z3A.10 and a due date 3 weeks apart; both put RSV months away.
      final r = _forecast([
        _condition('p', 'Z3A.10', '2026-10-10'),
        _dueDate('11778-8', '2027-05-20', '2026-10-10'),
      ]);
      final dating = r.patient.observations.pregnancyDating!;
      expect(dating.datesDisagree, isTrue);
      expect(dating.confirmGestationalAge, isFalse);
    },
  );

  test('an earlier ultrasound due date stands over a later scan (1d)', () {
    final r = _forecast([
      _condition('p', 'Z34.90', '2026-03-01'),
      _dueDate('11781-2', '2026-12-01', '2026-03-01'),
      _dueDate('11781-2', '2026-12-15', '2026-06-01'),
    ]);
    expect(
      _d(r.patient.observations.pregnancyDating!.tdapWeek0),
      '2026-02-24',
    );
  });

  test('an older pregnancy with no outcome is flagged (1f)', () {
    // A due date implying week 0 2025-09-24 and Z3A.10 implying 2026-05-01:
    // over 6 weeks apart, no delivery or loss between.
    final r = _forecast([
      _dueDate('11778-8', '2026-07-01', '2026-01-05'),
      _condition('p', 'Z3A.10', '2026-07-10'),
    ], assessed: '2026-07-15');
    final dating = r.patient.observations.pregnancyDating!;
    expect(dating.missingOutcome, isTrue);
    expect(_d(dating.tdapWeek0), '2026-05-01');
    expect(
      r.patient.clinicalNotes.map((n) => n.code),
      contains('pregnancy-outcome-missing'),
    );
  });

  test('ranges within 6 weeks are one pregnancy (1e, 1f)', () {
    // Z3A.20 puts week 0 at 2026-02-14..20; the due date at 2026-01-08:
    // 37 days apart, one pregnancy, dated from the due date.
    final r = _forecast([
      _dueDate('11778-8', '2026-10-15', '2026-03-01'),
      _condition('p', 'Z3A.20', '2026-07-10'),
    ], assessed: '2026-07-15');
    final dating = r.patient.observations.pregnancyDating!;
    expect(dating.missingOutcome, isFalse);
    expect(dating.datesDisagree, isTrue);
    expect(_d(dating.tdapWeek0), '2026-01-08');
  });

  test('week 0 dates more than 6 weeks apart are two pregnancies (1f)', () {
    // An obstetric-history due date (week 0 2025-11-01) entered the same day
    // as Z3A.10 (week 0 2026-02-20): 16 weeks apart, two pregnancies; the
    // current one is dated from Z3A.10 and the older outcome is missing.
    final r = _forecast([
      _dueDate('11778-8', '2026-08-08', '2026-05-01'),
      _condition('p', 'Z3A.10', '2026-05-01'),
    ], assessed: '2026-05-05');
    final dating = r.patient.observations.pregnancyDating!;
    expect(dating.missingOutcome, isTrue);
    expect(_d(dating.tdapWeek0), '2026-02-20');
  });

  test('sources on either side of the window: note, no RSV dates (Q2)', () {
    // Z3A.30: before 32 weeks today; the due date: 37 weeks or more. The
    // states differ and no date suits both, so RSV shows neither "due" nor
    // "too late" (OpenEvidence 2026-12-25).
    final r = _forecast([
      _condition('p', 'Z3A.30', '2026-10-10'),
      _dueDate('11778-8', '2026-11-07', '2026-10-05'),
    ], assessed: '2026-10-17');
    expect(
      r.patient.observations.pregnancyDating!.confirmGestationalAge,
      isTrue,
    );
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyTimingUnknown);
  });

  Map<String, dynamic> rsvDose(String cvx) => {
    'name': 'immunization',
    'resource': {
      'resourceType': 'Immunization',
      'id': 'rsv',
      'status': 'completed',
      'patient': {'reference': 'Patient/1'},
      'vaccineCode': {
        'coding': [
          {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
        ],
      },
      'occurrenceDateTime': '2024-10-01',
    },
  };
  bool confirmNote(ForecastResult r) => buildImmdsResponse(
    r,
  ).toJson().toString().contains('confirm-gestational-age');
  // Z3A.28 and a due date 3 weeks apart put today on both sides of the RSV
  // window's start.
  List<Map<String, dynamic>> straddle() => [
    _condition('p', 'Z3A.28', '2026-10-10'),
    _dueDate('11778-8', '2026-12-01', '2026-10-05'),
  ];

  test('the RSV note shows while RSV is due', () {
    expect(confirmNote(_forecast(straddle())), isTrue);
  });

  test('the notes state the full Tdap and RSV windows (OpenEvidence '
      '2026-12-25, v2-reply-2026-12-25.md, 7)', () {
    final text =
        buildImmdsResponse(
          _forecast(straddle()),
        ).toJson().toString();
    expect(
      text,
      contains(
        'Tdap: recommended from 27 weeks 0 days through 36 weeks 6 days of '
        'pregnancy, as early in that window as possible',
      ),
    );
    expect(
      text,
      contains(
        'RSV vaccine is given at 32 weeks 0 days through 36 weeks 6 days of '
        'pregnancy, September through January',
      ),
    );
  });

  test('no RSV note after an earlier maternal RSV vaccine (1f)', () {
    expect(confirmNote(_forecast([rsvDose('305'), ...straddle()])), isFalse);
  });

  test('an earlier adult RSV vaccine that leaves RSV due keeps the note', () {
    expect(confirmNote(_forecast([rsvDose('307'), ...straddle()])), isTrue);
  });

  test('no Tdap note after a Tdap dose in this pregnancy', () {
    bool tdapNote(ForecastResult r) => buildImmdsResponse(
      r,
    ).toJson().toString().contains('tdap-in-pregnancy');
    final dated = [_condition('p', 'Z3A.30', '2026-10-10')];
    expect(tdapNote(_forecast(dated)), isTrue);
    final tdap = {
      'name': 'immunization',
      'resource': {
        'resourceType': 'Immunization',
        'id': 'tdap',
        'status': 'completed',
        'patient': {'reference': 'Patient/1'},
        'vaccineCode': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '115'},
          ],
        },
        'occurrenceDateTime': '2026-09-20',
      },
    };
    expect(tdapNote(_forecast([tdap, ...dated])), isFalse);
  });

  test('no RSV note once the window has closed', () {
    // The straddling sources, assessed after both windows end (on
    // 2026-11-25 the Z3A range still said inside: that is the closing
    // edge, which keeps the note).
    final r = _forecast([
      _condition('p', 'Z3A.28', '2026-10-10'),
      _dueDate('11778-8', '2026-12-01', '2026-10-05'),
    ], assessed: '2026-12-10');
    expect(
      buildImmdsResponse(r).toJson().toString(),
      isNot(contains('confirm-gestational-age')),
    );
  });

  // OpenEvidence 2026-12-25 regression set: "Case A on 2026-10-10 (before
  // versus after, note shows), Case B, this case on 2026-10-10 and
  // 2026-10-11, and the matching Z3A.31 example on 2026-10-09 (no note)."
  test(
    'Case A: one pregnancy, dates in conflict, RSV neither due nor late',
    () {
      final r = _forecast([
        _dueDate('11778-8', '2026-10-29', '2026-10-05'),
        _condition('p', 'Z3A.30', '2026-10-10'),
      ], assessed: '2026-10-10');
      final dating = r.patient.observations.pregnancyDating!;
      expect(dating.missingOutcome, isFalse);
      expect(dating.confirmGestationalAge, isTrue);
      expect(dating.rsvNote, contains('window closed by LOINC 11778-8'));
      expect(dating.rsvNote, contains('suggests under 32 weeks'));
      final rsv = _pregnancySeries(r, 'RSV');
      expect(rsv.forecastReason, ForecastReason.pregnancyTimingUnknown);
      expect(rsv.seriesStatus, isNot(SeriesStatus.notRecommended));
    },
  );

  test('Case B: two pregnancies, confirm the earlier one ended', () {
    final r = _forecast([
      _dueDate('11778-8', '2026-08-08', '2026-05-01'),
      _condition('p', 'Z3A.10', '2026-05-01'),
    ], assessed: '2026-05-05');
    final dating = r.patient.observations.pregnancyDating!;
    expect(_d(dating.missingOutcomeDue), '2026-08-08');
    final rsv = _pregnancySeries(r, 'RSV');
    expect(_d(rsv.candidateEarliestDate), '2026-10-02');
    expect(_d(rsv.adjustedPastDueDate), '2026-10-30');
    expect(
      r.patient.clinicalNotes.map((n) => n.text).join(),
      contains('Confirm the pregnancy due 2026/08/08 ended'),
    );
  });

  List<Map<String, dynamic>> q2(String z3a, String recorded) => [
    _dueDate('11778-8', '2026-12-04', '2026-10-10'),
    _condition('p', z3a, recorded),
  ];

  test('Q2 on 2026-10-10: note, RSV only on the dates both allow', () {
    final r = _forecast(q2('Z3A.31', '2026-10-10'), assessed: '2026-10-10');
    expect(
      r.patient.observations.pregnancyDating!.confirmGestationalAge,
      isTrue,
    );
    final rsv = _pregnancySeries(r, 'RSV');
    expect(_d(rsv.candidateEarliestDate), '2026-10-17');
    expect(_d(rsv.adjustedPastDueDate), '2026-11-12');
  });

  test('Q2 on 2026-10-11: the Z3A range reaches 32 weeks, no note', () {
    final r = _forecast(q2('Z3A.31', '2026-10-10'), assessed: '2026-10-11');
    expect(
      r.patient.observations.pregnancyDating!.confirmGestationalAge,
      isFalse,
    );
  });

  test('a Z3A.31 that matches the due date gives no note (Q2)', () {
    final r = _forecast(q2('Z3A.31', '2026-10-08'), assessed: '2026-10-09');
    expect(
      r.patient.observations.pregnancyDating!.confirmGestationalAge,
      isFalse,
    );
  });

  String notes(ForecastResult r) =>
      r.patient.clinicalNotes.map((n) => '${n.code}: ${n.text}').join('\n');

  test('agreed days already past: neither due nor too late, same-day line', () {
    // Due date: 34w1d today; Z3A.38: past 36w6d. The agreed days were
    // 2026-09-25 to 2026-09-26.
    final r = _forecast([
      _dueDate('11778-8', '2026-11-20', '2026-10-01'),
      _condition('p', 'Z3A.38', '2026-10-10'),
    ], assessed: '2026-10-10');
    final rsv = _pregnancySeries(r, 'RSV');
    expect(rsv.forecastReason, ForecastReason.pregnancyTimingUnknown);
    expect(notes(r), contains('Confirm today'));
  });

  test('same-day line when the top source says closed and another due', () {
    final r = _forecast([
      _dueDate('11778-8', '2026-10-20', '2026-10-01'),
      _condition('p', 'Z3A.36', '2026-10-10'),
    ], assessed: '2026-10-10');
    expect(notes(r), contains('Confirm today'));
  });

  test('the RSV note waits for the season (2026-09-01)', () {
    // The series owes (timing unknown) on both days; only the season moves.
    String on(String day) =>
        buildImmdsResponse(
          _forecast([
            _dueDate('11778-8', '2026-12-20', day),
            _condition('p', 'Z3A.33', day),
          ], assessed: day),
        ).toJson().toString();
    expect(on('2026-08-25'), isNot(contains('confirm-gestational-age')));
    expect(on('2026-09-01'), contains('confirm-gestational-age'));
  });

  test('two sources with the same code are told apart by date', () {
    final r = _forecast([
      _condition('a', 'Z3A.32', '2026-09-10'),
      _condition('b', 'Z3A.32', '2026-10-22'),
      _condition('c', 'Z3A.31', '2026-10-22'),
    ], assessed: '2026-10-25');
    final note = r.patient.observations.pregnancyDating!.rsvNote!;
    expect(note, contains('ICD-10-CM Z3A.32 of 2026/10/22'));
    expect(note, contains('ICD-10-CM Z3A.32 of 2026/09/10 suggests'));
  });

  test('the note names the Z3A code the median chose', () {
    final r = _forecast([
      _condition('a', 'Z3A.32', '2026-10-02'),
      _condition('b', 'Z3A.30', '2026-10-03'),
    ], assessed: '2026-10-10');
    expect(
      r.patient.observations.pregnancyDating!.rsvNote,
      startsWith(
        'RSV not yet due by ICD-10-CM Z3A.30; ICD-10-CM Z3A.32 suggests',
      ),
    );
  });

  test('a range spanning two states reads as gestational ages', () {
    final r = _forecast([
      _dueDate('11778-8', '2026-12-20', '2026-10-06'),
      _condition('p', 'Z3A.36', '2026-10-06'),
    ], assessed: '2026-10-10');
    expect(
      r.patient.observations.pregnancyDating!.rsvNote,
      contains('suggests 36 weeks 4 days to 37 weeks 3 days'),
    );
  });

  test('more than 7 days apart is its own alert', () {
    final r = _forecast([
      _condition('p', 'Z3A.30', '2026-10-10'),
      _dueDate('11778-8', '2026-12-01', '2026-10-05'),
    ]);
    expect(notes(r), contains('pregnancy-dates-disagree'));
  });

  test(
    'an older Z3A code written in this pregnancy is in conflict (rule 1)',
    () {
      final r = _forecast([
        _dueDate('11778-8', '2027-01-29', '2026-10-01'),
        _condition('p', 'Z3A.32', '2026-10-10'),
      ], assessed: '2026-10-12');
      final dating = r.patient.observations.pregnancyDating!;
      expect(dating.missingOutcome, isFalse);
      expect(dating.datesDisagree, isTrue);
    },
  );

  test('a matching later observation reverses a split', () {
    // Case B, plus Z3A.25 recorded 2026-04-25 (week 0 2025-10-26 to
    // 2025-11-01), which matches the set-aside due date.
    final r = _forecast([
      _dueDate('11778-8', '2026-08-08', '2026-05-01'),
      _condition('old', 'Z3A.25', '2026-04-25'),
      _condition('p', 'Z3A.10', '2026-05-01'),
    ], assessed: '2026-05-05');
    expect(r.patient.observations.pregnancyDating!.missingOutcome, isFalse);
  });
}

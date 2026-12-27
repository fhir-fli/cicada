import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-24 (cicada_generator/lib/crosswalk/oe_answers/
/// v2-followup-2026-12-24.md 3): a partially administered dose (RXA-20 PA;
/// FHIR isSubpotent with reason partial) is not counted, except rotavirus
/// and nasal influenza (LAIV). Two partial doses on one day combine only
/// when all five tests pass; otherwise "Two partial doses same day; review".

Map<String, dynamic> _dose(
  String id,
  String cvx,
  String date, {
  bool partial = false,
  double? ml,
  String? mvx,
  String route = 'IM',
}) => {
  'name': 'immunization',
  'resource': {
    'resourceType': 'Immunization',
    'id': id,
    'status': 'completed',
    'patient': {'reference': 'Patient/1'},
    'vaccineCode': {
      'coding': [
        {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
        if (mvx != null) {'system': 'http://hl7.org/fhir/sid/mvx', 'code': mvx},
      ],
    },
    'occurrenceDateTime': date,
    'route': {
      'coding': [
        {
          'system': 'http://terminology.hl7.org/CodeSystem/v2-0162',
          'code': route,
        },
      ],
    },
    if (ml != null)
      'doseQuantity': {
        'value': ml,
        'unit': 'mL',
        'system': 'http://unitsofmeasure.org',
        'code': 'mL',
      },
    if (partial) 'isSubpotent': true,
    if (partial)
      'subpotentReason': [
        {
          'coding': [
            {
              'system': 'http://terminology.hl7.org/CodeSystem/immunization-subpotent-reason',
              'code': 'partial',
            },
          ],
        },
      ],
  },
};

ForecastResult _forecast(List<Map<String, dynamic>> doses) =>
    evaluateForForecast(
      Parameters.fromJson(<String, dynamic>{
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-01-15'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '2025-07-01',
              'gender': 'female',
            },
          },
          ...doses,
        ],
      }),
    );

EvalStatus? _status(ForecastResult r, String id) =>
    r.patient.pastDoses.firstWhere((d) => d.doseId == id).evalStatus;

Set<String> _ids(ForecastResult r) =>
    r.patient.pastDoses.map((d) => d.doseId).toSet();

Set<String> _notes(ForecastResult r) =>
    r.patient.clinicalNotes.map((n) => n.code).toSet();

void main() {
  test('a partial hepatitis B dose is not counted', () {
    final r = _forecast([
      _dose('hepb', '08', '2025-09-01', partial: true, ml: 0.3),
    ]);
    expect(_status(r, 'hepb'), EvalStatus.subStandard);
  });

  test('a partial rotavirus dose counts', () {
    final r = _forecast([_dose('rv', '119', '2025-09-01', partial: true)]);
    expect(_status(r, 'rv'), isNot(EvalStatus.subStandard));
  });

  test('two partial doses reaching the full volume count as one', () {
    // CVX 08 pediatric hepatitis B, CDSi preferable volume 0.5 mL.
    final r = _forecast([
      _dose('a', '08', '2025-09-01', partial: true, ml: 0.25, mvx: 'MSD'),
      _dose('b', '08', '2025-09-01', partial: true, ml: 0.25, mvx: 'MSD'),
    ]);
    expect(_status(r, 'a'), isNot(EvalStatus.subStandard));
    expect(_ids(r), isNot(contains('b')));
    expect(_notes(r), contains('partial-doses-combined'));
  });

  test('two partial doses short of the full volume go to review', () {
    final r = _forecast([
      _dose('a', '08', '2025-09-01', partial: true, ml: 0.2, mvx: 'MSD'),
      _dose('b', '08', '2025-09-01', partial: true, ml: 0.2, mvx: 'MSD'),
    ]);
    expect(_status(r, 'a'), EvalStatus.subStandard);
    expect(_status(r, 'b'), EvalStatus.subStandard);
    expect(_notes(r), contains('partial-doses-to-review'));
  });

  test('the review note names both doses, by record and by amount', () {
    final r = _forecast([
      _dose('a', '08', '2025-09-01', partial: true, ml: 0.2, mvx: 'MSD'),
      _dose('b', '08', '2025-09-01', partial: true, ml: 0.1, mvx: 'MSD'),
    ]);
    final note = r.patient.clinicalNotes.singleWhere(
      (n) => n.code == 'partial-doses-to-review',
    );
    expect(note.references, ['Immunization/a', 'Immunization/b']);
    expect(note.text, contains('CVX 08 0.2mL, CVX 08 0.1mL'));
    expect(note.text, isNot(contains('Immunization/')));
  });

  test('an unknown amount never combines', () {
    final r = _forecast([
      _dose('a', '08', '2025-09-01', partial: true, ml: 0.25, mvx: 'MSD'),
      _dose('b', '08', '2025-09-01', partial: true, mvx: 'MSD'),
    ]);
    expect(_status(r, 'a'), EvalStatus.subStandard);
    expect(_notes(r), contains('partial-doses-to-review'));
  });

  test(
    'a partial dose then a full dose the same day: the full dose counts',
    () {
      final r = _forecast([
        _dose('a', '08', '2025-09-01', partial: true, ml: 0.2),
        _dose('b', '08', '2025-09-01', ml: 0.5),
      ]);
      // The evaluation runs on each series' own copies of the doses.
      final series = r.agMap['HepB']!.groups.values
          .expand((g) => g.series)
          .first;
      final evaluated = {for (final d in series.doses) d.doseId: d.evalStatus};
      expect(evaluated['a'], EvalStatus.subStandard);
      expect(evaluated['b'], EvalStatus.valid);
    },
  );

  test('a partial dose that is also expired stays sub-standard', () {
    final dose = _dose('rv', '116', '2025-09-01', partial: true);
    (dose['resource']! as Map<String, dynamic>)['expirationDate'] =
        '2025-08-01';
    final r = _forecast([dose]);
    expect(_status(r, 'rv'), EvalStatus.subStandard);
  });

  test('LAIV with half the volume (one nostril) is not counted (3a)', () {
    final r = _forecast([
      _dose('laiv', '111', '2025-10-01', partial: true, ml: 0.1),
    ]);
    expect(_status(r, 'laiv'), EvalStatus.subStandard);
  });

  test('a partial dose sent twice is kept once', () {
    final r = _forecast([
      _dose('hb', '08', '2025-09-01', partial: true, ml: 0.25),
      _dose('hb', '08', '2025-09-01', partial: true, ml: 0.25),
    ]);
    expect(r.patient.pastDoses.where((d) => d.doseId == 'hb'), hasLength(1));
  });

  test('two half LAIV doses are never combined (3c)', () {
    final r = _forecast([
      _dose(
        'a',
        '111',
        '2025-10-01',
        partial: true,
        ml: 0.1,
        mvx: 'MED',
        route: 'NS',
      ),
      _dose(
        'b',
        '111',
        '2025-10-01',
        partial: true,
        ml: 0.1,
        mvx: 'MED',
        route: 'NS',
      ),
    ]);
    expect(_status(r, 'a'), EvalStatus.subStandard);
    expect(_status(r, 'b'), EvalStatus.subStandard);
    expect(_notes(r), contains('partial-doses-to-review'));
  });

  test('one nostril of CVX 149 is not counted (3a)', () {
    // CDSi gives CVX 149 no volume; the LAIV volume it gives is 0.2 mL.
    final r = _forecast([
      _dose('laiv', '149', '2025-10-01', partial: true, ml: 0.1),
    ]);
    expect(_status(r, 'laiv'), EvalStatus.subStandard);
  });
}

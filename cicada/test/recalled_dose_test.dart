import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

/// OpenEvidence 2026-12-24 (cicada_generator/lib/crosswalk/oe_answers/
/// v2-followup-2026-12-24.md 2; engine-pregnancy-dating-recall-2026-12-24.md
/// question 2): a dose known only from memory counts for influenza, COVID-19,
/// PPSV23 and, from age 18, polio. Any other is left out before evaluation,
/// so it neither counts nor delays a live vaccine, and the response says so.

Map<String, dynamic> _dose(
  String id,
  String cvx,
  String date, {
  String? originSystem,
  String? originCode,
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
      ],
    },
    'occurrenceDateTime': date,
    if (originCode != null)
      'reportOrigin': {
        'coding': [
          {
            'system':
                originSystem ??
                'http://terminology.hl7.org/CodeSystem/immunization-origin',
            'code': originCode,
          },
        ],
      },
  },
};

ForecastResult _forecast(
  List<Map<String, dynamic>> doses, {
  String birthDate = '2024-01-01',
}) => evaluateForForecast(
  Parameters.fromJson(<String, dynamic>{
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': '2026-01-15'},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': '1',
          'birthDate': birthDate,
          'gender': 'female',
        },
      },
      ...doses,
    ],
  }),
);

Set<String> _counted(ForecastResult r) =>
    r.patient.pastDoses.map((d) => d.doseId).toSet();

Set<String> _notes(ForecastResult r) =>
    r.patient.clinicalNotes.map((n) => n.code).toSet();

VaxDate? _varicellaEarliest(ForecastResult r) => r
    .agMap['Varicella']!
    .groups
    .values
    .expand((g) => g.series)
    .map((s) => s.candidateEarliestDate)
    .whereType<VaxDate>()
    .reduce((a, b) => a < b ? a : b);

void main() {
  test('a recalled MMR dose is not counted and says so', () {
    final r = _forecast([
      _dose('mmr', '03', '2025-06-01', originCode: 'recall'),
    ]);
    expect(_counted(r), isNot(contains('mmr')));
    expect(_notes(r), contains('recalled-dose-not-counted'));
  });

  test("NIP001 04 (parent's recall) is read the same way", () {
    final r = _forecast([
      _dose(
        'mmr',
        '03',
        '2025-06-01',
        originSystem: 'urn:oid:2.16.840.1.114222.4.5.293',
        originCode: '04',
      ),
    ]);
    expect(_counted(r), isNot(contains('mmr')));
  });

  test('a dose from a written record counts', () {
    final r = _forecast([
      _dose('mmr', '03', '2025-06-01', originCode: 'record'),
    ]);
    expect(_counted(r), contains('mmr'));
  });

  test('a recalled influenza dose counts', () {
    final r = _forecast([
      _dose('flu', '150', '2025-10-01', originCode: 'recall'),
    ]);
    expect(_counted(r), contains('flu'));
  });

  test('a recalled polio dose counts only from age 18', () {
    final child = _forecast([
      _dose('ipv', '10', '2025-06-01', originCode: 'recall'),
    ]);
    expect(_counted(child), isNot(contains('ipv')));
    final adult = _forecast(
      [_dose('ipv', '10', '2025-06-01', originCode: 'recall')],
      birthDate: '1990-01-01',
    );
    expect(_counted(adult), contains('ipv'));
  });

  test('a recalled live dose does not delay the next live vaccine', () {
    // MMR recalled 10 days ago. Counted, it would put varicella 28 days
    // after it (2026-02-02); left out, varicella is due now, with the alert.
    final recalled = _forecast([
      _dose('mmr', '03', '2026-01-05', originCode: 'recall'),
    ]);
    expect(_varicellaEarliest(recalled)! <= VaxDate(2026, 1, 15), isTrue);
    expect(_notes(recalled), contains('recalled-live-dose'));
    final recorded = _forecast([
      _dose('mmr', '03', '2026-01-05', originCode: 'record'),
    ]);
    expect(_varicellaEarliest(recorded), VaxDate(2026, 2, 2));
  });

  test('a recalled DTaP-IPV at 26 counts for polio only', () {
    final r = _forecast(
      [_dose('dtap-ipv', '130', '2020-01-01', originCode: 'recall')],
      birthDate: '2000-01-01',
    );
    final dose = r.patient.pastDoses.singleWhere(
      (d) => d.doseId == 'dtap-ipv',
    );
    expect(dose.antigens, ['Polio']);
  });
}

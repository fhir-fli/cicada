// Doses are evaluated by date, whatever order the sender lists them in.
// Logic specification 4.6, Table 4-3, read in logic-spec-acip-rec-4.6.txt line
// 2248, verbatim: "*Sorted by antigen and then by date".
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

import 'cdc_suite.dart';

ForecastResult _run(
  List<(String, String)> given, {
  ForecastMode mode = ForecastMode.cdc,
}) => evaluateForForecast(_parameters(given), mode: mode);

Parameters _parameters(List<(String, String)> given) => Parameters.fromJson({
  'resourceType': 'Parameters',
  'parameter': [
    {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
    {
      'name': 'patient',
      'resource': {
        'resourceType': 'Patient',
        'id': 'p',
        'gender': 'female',
        'birthDate': '2020-01-01',
      },
    },
    for (final (cvx, date) in given)
      {
        'name': 'immunization',
        'resource': {
          'resourceType': 'Immunization',
          'id': 'd$cvx-$date',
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
  ],
});

List<List<T>> _orders<T>(List<T> items) => items.length < 2
    ? [items]
    : [
        for (final (i, x) in items.indexed)
          for (final rest in _orders([...items]..removeAt(i))) [x, ...rest],
      ];

void main() {
  tearDown(() => setForecastMode(ForecastMode.cdc));

  for (final (group, mode, history) in [
    (
      'Polio',
      ForecastMode.cdc,
      [
        ('10', '2020-02-15'),
        ('10', '2020-04-15'),
        ('10', '2020-09-15'),
        ('10', '2024-04-15'),
      ],
    ),
    (
      'HepB',
      ForecastMode.cdc,
      [('08', '2020-01-01'), ('08', '2020-02-15'), ('08', '2020-09-15')],
    ),
    ('MR', ForecastMode.who, [('04', '2020-10-15'), ('04', '2021-07-15')]),
  ]) {
    test('$group, ${mode.name}: complete in every order of the same doses', () {
      for (final order in _orders(history)) {
        final r = _run(order, mode: mode);
        expect(
          r.vaccineGroupForecasts[group]!.map((f) => f.status),
          contains(SeriesStatus.complete),
          reason: '$order',
        );
      }
    });
  }

  test('the FHIR reply names each dose by its own record, newest first', () {
    final given = _parameters([
      ('10', '2024-04-15'),
      ('10', '2020-09-15'),
      ('10', '2020-04-15'),
      ('10', '2020-02-15'),
    ]);
    final reply = forecastFromParameters(given);
    final polio = [
      for (final p in reply.parameter!)
        if (p.resource case final ImmunizationEvaluation e)
          (
            e.immunizationEvent.reference.toString().split('/').last,
            e.doseStatus.coding!.first.code.toString().toLowerCase(),
          ),
    ];
    expect(polio.map((e) => e.$1).toSet(), {
      'd10-2020-02-15',
      'd10-2020-04-15',
      'd10-2020-09-15',
      'd10-2024-04-15',
    });
    expect(polio.map((e) => e.$2).toSet(), {'valid'});
  });

  // Every CDC case with its dose records listed newest first. Doses of one day
  // keep their order, which is all the record says about them.
  for (final file in ['healthy', 'condition']) {
    test('every $file CDC case answers the same listed newest first', () {
      final cases = loadCdcTestCases('test/${file}TestCases.ndjson');
      expect(cases, hasLength(file == 'healthy' ? 1088 : 337));
      var moved = 0;
      for (final (i, given) in cases.indexed) {
        final other = _newestFirst(given);
        if (other == null) continue;
        moved++;
        expect(
          _summary(evaluateForForecast(other)),
          _summary(evaluateForForecast(given)),
          reason: cdcCaseId(given, i),
        );
      }
      expect(moved, greaterThan(100));
    });
  }
}

String _when(ParametersParameter p) =>
    (p.resource! as Immunization).occurrenceX.toString();

/// [given] with its immunizations newest first, or null when its doses are all
/// on one day.
Parameters? _newestFirst(Parameters given) {
  final all = given.parameter!;
  final doses = [
    for (final p in all)
      if (p.resource is Immunization) p,
  ];
  final days = {for (final p in doses) _when(p)}.toList()
    ..sort((a, b) => b.compareTo(a));
  final sorted = [
    for (final day in days) ...doses.where((p) => _when(p) == day),
  ];
  if (days.length < 2) return null;
  return given.copyWith(
    parameter: [
      for (final p in all)
        if (p.resource is! Immunization) p,
      ...sorted,
    ],
  );
}

/// Every forecast and every dose verdict of a best patient series.
List<String> _summary(ForecastResult r) => [
  for (final e in r.vaccineGroupForecasts.entries)
    for (final f in e.value)
      [
        e.key,
        f.seriesName,
        f.status,
        f.doseNumber,
        f.earliestDate,
        f.recommendedDate,
        f.pastDueDate,
        f.forecastReason,
      ].join(' '),
  for (final e in r.bestPatientSeries.entries)
    for (final s in e.value)
      for (final d in s.doses)
        [
          e.key,
          s.series.seriesName,
          d.doseId,
          d.evalStatus,
          d.evalReason,
        ].join(' '),
]..sort();

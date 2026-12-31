// Tables 8-7, 8-9 and 8-11 of the logic specification, one condition at a
// time: the expected points are the tables' own cells.
import 'package:cicada/cicada.dart';
import 'package:test/test.dart';

final VaxDate _dob = VaxDate(2020, 1, 1);
final VaxDate _today = VaxDate(2021, 1, 1);

/// A series of [doses] target doses with [valid] of them satisfied, [notValid]
/// more doses given, its next dose due on [earliest], every remaining dose
/// after [minInt] and the last dose allowed until [maxAge].
VaxSeries _series(
  String name, {
  int doses = 3,
  int valid = 1,
  int notValid = 0,
  bool product = false,
  VaxDate? earliest,
  String? maxAge,
  List<String> minInt = const ['4 weeks', '4 weeks', '4 weeks'],
}) {
  final series =
      VaxSeries(
          targetDisease: 'Test',
          assessmentDate: _today,
          dob: _dob,
          series: Series.fromJson({
            'seriesName': name,
            'selectSeries': {'productPath': product ? 'Yes' : 'No'},
            'seriesDose': [
              for (var i = 0; i < doses; i++)
                {
                  'doseNumber': 'Dose ${i + 1}',
                  'age': [
                    {'minAge': '0 days', 'maxAge': ?maxAge},
                  ],
                  if (i > 0)
                    'interval': [
                      {'fromPrevious': 'Y', 'minInt': minInt[i]},
                    ],
                },
            ],
          }),
        )
        ..targetDose = valid
        ..candidateEarliestDate = earliest;
  for (var i = 0; i < valid + notValid; i++) {
    final dose = VaxDose(
      doseId: '$name-$i',
      dateGiven: VaxDate(2020, 3 + i, 1),
      cvx: '10',
      antigens: const ['Test'],
      dob: _dob,
      evalStatus: i < valid ? EvalStatus.valid : EvalStatus.notValid,
    );
    series.doses.add(dose);
    if (i < valid) series.evaluatedDoses.add(dose);
  }
  return series;
}

VaxGroup _group() => VaxGroup(
  targetDisease: 'Test',
  vaccineGroup: 'Test',
  vaccineGroupName: 'Test',
  series: [],
  assessmentDate: _today,
  dob: _dob,
);

List<int> _inProcess(List<VaxSeries> series) => [
  for (final s in _group().scoreInProcessSeries(series)) s.score,
];

List<int> _noValidDoses(List<VaxSeries> series) => [
  for (final s in _group().scoreZeroValidDosesSeries(series)) s.score,
];

void main() {
  final soon = VaxDate(2021, 2, 1);
  final later = VaxDate(2021, 5, 1);

  // Two like series, neither a product series, both completable, finishing
  // the same day: -2 (product) +3 (completable) and 0 for each shared one.
  test('Table 8-9: a tie earns 0 where the table says 0 and the points where '
      'it says n/a', () {
    expect(
      _inProcess([_series('a', earliest: soon), _series('b', earliest: soon)]),
      [1, 1],
    );
    expect(
      _inProcess([
        _series('a', product: true, earliest: soon),
        _series('b', product: true, earliest: soon),
      ]),
      [5, 5],
    );
  });

  test('Table 8-9, SELECTB-19: most valid doses, +2 and -2', () {
    // The same number of doses left, so only the valid doses differ.
    expect(
      _inProcess([
        _series('two', doses: 4, valid: 2, earliest: soon, minInt: _four),
        _series('one', earliest: soon),
      ]),
      [3, -1],
    );
  });

  test('Table 8-9, SELECTB-5: closest to completion, +2 and -2', () {
    // The same number of valid doses, so only the doses left differ.
    expect(
      _inProcess([
        _series('two left', earliest: soon),
        _series('three left', doses: 4, earliest: soon, minInt: _four),
      ]),
      [3, -1],
    );
  });

  test('Table 8-9, SELECTB-2: a product series with a dose that is not valid '
      'has not all valid doses', () {
    expect(
      _inProcess([
        _series('a', product: true, notValid: 1, earliest: soon),
        _series('b', product: true, earliest: soon),
      ]),
      [1, 5],
    );
  });

  test('Table 8-9, SELECTB-11: finishes earliest, +1 and -1', () {
    expect(
      _inProcess([
        _series('soon', earliest: soon),
        _series('later', earliest: later),
      ]),
      [2, 0],
    );
  });

  test('SELECTB-12: the latest minimum interval of the remaining doses is '
      'added to the earliest date', () {
    // Both due the same day; the first has a dose 6 months after another.
    expect(
      _inProcess([
        _series(
          'long',
          earliest: soon,
          minInt: ['4 weeks', '4 weeks', '6 months'],
        ),
        _series('short', earliest: soon),
      ]),
      [0, 2],
    );
  });

  test('SELECTB-3 and SELECTB-11: a series that cannot finish before its '
      'maximum age is not completable, and neither is one with no date', () {
    // Not completable: -2 (product) -3 (completable) -1 (finish earliest).
    expect(
      _inProcess([
        _series('in time', earliest: soon),
        _series('too late', earliest: soon, maxAge: '13 months'),
        _series('no date'),
      ]),
      [2, -6, -6],
    );
  });

  test('Table 8-11: completable and product path do not depend on how many '
      'series meet them', () {
    // No start date: -1. Completable +1. Product -1, otherwise +1.
    expect(
      _noValidDoses([
        _series('a', valid: 0, product: true, earliest: soon),
        _series('b', valid: 0, product: true, earliest: soon),
        _series('c', valid: 0, earliest: soon),
        _series('d', valid: 0),
      ]),
      [-1, -1, 1, -1],
    );
  });

  test('Table 8-7: most valid doses, +1, 0 and -1', () {
    List<int> complete(List<VaxSeries> s) => [
      for (final x in _group().scoreCompleteSeries(s)) x.score,
    ];
    expect(complete([_series('a', valid: 3), _series('b', valid: 2)]), [1, -1]);
    expect(complete([_series('a', valid: 3), _series('b', valid: 3)]), [0, 0]);
  });
}

const _four = ['4 weeks', '4 weeks', '4 weeks', '4 weeks'];

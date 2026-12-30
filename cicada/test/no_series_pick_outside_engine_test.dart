// Nothing outside the engine decides which patient series speaks for the
// patient.
//
// The engine selects best patient series by Table 8-14 (forecast.dart) and
// publishes the series behind each forecast through reported_evaluations.dart
// (FORECASTVG-1). From 2026-02-10 to 2026-12-30 the FHIR reply, the chart
// page and the Flutter app each chose a series by themselves (the first
// prioritized series of the first series group), and 217 of the 2,931 doses
// CDC states a status for went out with another series' status. This test
// fails when code outside the engine reaches into series groups again.

import 'dart:io';

import 'package:test/test.dart';

/// Names that mean "I am choosing a series": the engine's working state.
final _reach = RegExp(
  r'prioritizedSeries|bestSeries|bestPatientSeries|\.groups\b',
);

/// The engine: the only files that may.
const _engine = [
  'lib/models/',
  'lib/forecast/forecast.dart',
  'lib/generated_files/',
];

/// Reads of series groups outside the engine that choose nothing, each with
/// why. A line here must match exactly once in its file.
const _allowed = <String, List<String>>{
  'lib/forecast/immds_response.dart': [
    // CDC's seasonal dates on the RSV series' dose: supporting data, the same
    // whichever patient series is read.
    "in result.agMap['RSV']?.groups.values.expand((g) => g.series) ??",
    // Same-day duplicate doses: the administered doses and their dates, which
    // every series of the antigen holds alike.
    'final allSeries = antigen.groups.values.expand((g) => g.series).toList();',
  ],
};

List<String> _violations(String path, String text) {
  final allowed = _allowed[path] ?? const <String>[];
  return [
    for (final (i, line) in text.split('\n').indexed)
      if (_reach.hasMatch(line) &&
          !line.trimLeft().startsWith('//') &&
          !allowed.contains(line.trim()))
        '$path:${i + 1}: ${line.trim()}',
  ];
}

void main() {
  test('the detector finds the pick the reply used to make', () {
    const old = '''
      final series = group.prioritizedSeries.isNotEmpty
          ? group.prioritizedSeries.first
          : (group.series.isNotEmpty ? group.series.first : null);
      for (final group in antigen.groups.values) {}
''';
    expect(_violations('lib/x.dart', old), hasLength(3));
    expect(_violations('lib/x.dart', 'reportedSeries(result)'), isEmpty);
  });

  test('no code outside the engine reads series groups or prioritized '
      'series', () {
    final roots = [
      'lib',
      'bin',
      '../cicada_ehr/lib',
      '../cicada_flutter/lib',
      '../cicada_v2/lib',
    ];
    var files = 0;
    final found = <String>[];
    for (final root in roots) {
      final dir = Directory(root);
      expect(dir.existsSync(), isTrue, reason: '$root is where it was');
      for (final f in dir.listSync(recursive: true).whereType<File>()) {
        final path = f.path;
        if (!path.endsWith('.dart')) continue;
        if (_engine.any(path.startsWith)) continue;
        files++;
        found.addAll(_violations(path, f.readAsStringSync()));
      }
    }
    // The sweep swept: the reply, the chart page, the app and the adapter.
    expect(files, greaterThan(40));
    expect(found, isEmpty);
  });

  test('every allowed line is still there, once', () {
    _allowed.forEach((path, lines) {
      final text = File(path).readAsLinesSync().map((l) => l.trim()).toList();
      for (final line in lines) {
        expect(text.where((l) => l == line), hasLength(1), reason: line);
      }
    });
  });
}

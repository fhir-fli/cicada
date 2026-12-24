// Lists every narrative condition in the VXU chain with the option cicada
// takes for it, and checks the two lists against each other: every
// narrative cell of the generated maps has exactly one option, and every
// option names a cell that exists.
//
//   dart run tool/list_narrative_options.dart
//
// Output: review/narrative_options.tsv. Exits 1 if a cell has no option or
// an option has no cell.
import 'dart:io';

import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/interpreter/narrative_options.dart';

void main() {
  // The key the interpreter looks an option up by (interpreter.dart,
  // _holds): kind, map, identifier, target, and the narrative text.
  final cells = <(String, String, String, String, String)>[];
  for (final m in hl7MessageMaps.values) {
    for (final r in m.rows) {
      final n = r.condition.narrative;
      if (n == null) continue;
      cells.add(('message', m.name, r.identifier, r.primaryTarget ?? '', n));
    }
  }
  for (final (kind, maps) in [
    ('segment', hl7SegmentMaps),
    ('datatype', hl7DatatypeMaps),
  ]) {
    for (final m in maps.values) {
      for (final r in m.rows) {
        final n = r.condition.narrative;
        if (n == null) continue;
        cells.add((kind, m.name, r.identifier ?? '', r.attribute ?? '', n));
      }
    }
  }

  final problems = <String>[];
  final used = List<int>.filled(narrativeOptions.length, 0);
  final out = <List<String>>[
    ['kind', 'map', 'identifier', 'target', 'narrative', 'option', 'reason'],
  ];
  for (final c in cells) {
    final hits = [
      for (var i = 0; i < narrativeOptions.length; i++)
        if (narrativeOptions[i].kind == c.$1 &&
            narrativeOptions[i].map == c.$2 &&
            narrativeOptions[i].identifier == c.$3 &&
            narrativeOptions[i].target == c.$4 &&
            narrativeOptions[i].text == c.$5)
          i,
    ];
    // Two cells with the same key (the VXU OBX rows for one value and for
    // several) share one option, as the interpreter's lookup does.
    if (hits.length != 1) {
      problems.add('${hits.length} options for ${c.$2} ${c.$3} "${c.$5}"');
      continue;
    }
    final o = narrativeOptions[hits.single];
    used[hits.single]++;
    out.add([c.$1, c.$2, c.$3, c.$4, c.$5, o.rule.name, o.reason]);
  }
  for (var i = 0; i < used.length; i++) {
    if (used[i] == 0) {
      final o = narrativeOptions[i];
      problems.add(
        'option names no cell: ${o.map} ${o.identifier} '
        '"${o.text}"',
      );
    }
  }

  String cell(String s) => s.replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  File('review/narrative_options.tsv')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${out.map((r) => r.map(cell).join('\t')).join('\n')}\n',
    );
  problems.forEach(stderr.writeln);
  stdout.writeln(
    '${cells.length} narrative cells, ${narrativeOptions.length} options, '
    '${problems.length} problems',
  );
  if (problems.isNotEmpty) exitCode = 1;
}

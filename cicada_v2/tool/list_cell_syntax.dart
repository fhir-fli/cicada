// Lists every distinct FHIR Attribute, Assignment, References and Primary
// Target cell in the generated maps, with the shape each one has, so the
// interpreter's reading of them is built from every cell that occurs and not
// from a sample.
//
//   dart run tool/list_cell_syntax.dart
//
// Output: review/cell_syntax.tsv (column, shape, cell, where).
import 'dart:io';

import 'package:cicada_v2/src/generated/hl7_maps.dart';

/// The shape of a cell: every name replaced by `x`, every number by `n`, and
/// every quoted string by `"s"`, so cells written the same way group together.
String shape(String cell) => cell
    .replaceAll(RegExp('"[^"]*"'), '"s"')
    .replaceAll(RegExp('[0-9]+'), 'n')
    .replaceAll(RegExp(r'[A-Za-z_$][A-Za-z_$\-]*'), 'x');

void main() {
  final rows = <(String, String, String)>{};
  final where = <(String, String), List<String>>{};
  void add(String column, String? cell, String at) {
    if (cell == null) return;
    rows.add((column, shape(cell), cell));
    (where[(column, cell)] ??= []).add(at);
  }

  for (final m in hl7MessageMaps.values) {
    for (final r in m.rows) {
      final at = '${m.name} ${r.identifier}';
      add('primary target', r.primaryTarget, at);
      add('segment map', r.segmentMap, at);
      add('references', r.references, at);
    }
  }
  for (final maps in [hl7SegmentMaps, hl7DatatypeMaps]) {
    for (final m in maps.values) {
      for (final r in m.rows) {
        final at = '${m.name} ${r.identifier ?? '(sort ${r.sortOrder})'}';
        add('attribute', r.attribute, at);
        add('proposed extension', r.proposedExtension, at);
        add('assignment', r.assignment, at);
        add('data type map', r.dataTypeMap, at);
        add('vocabulary map', r.vocabularyMap, at);
      }
    }
  }
  final sorted =
      rows.toList()..sort((a, b) {
        final c = a.$1.compareTo(b.$1);
        if (c != 0) return c;
        final s = a.$2.compareTo(b.$2);
        return s != 0 ? s : a.$3.compareTo(b.$3);
      });
  String cell(String s) => s.replaceAll(RegExp(r'[\t\r\n]+'), r' \n ');
  final out = StringBuffer('column\tshape\tcell\twhere\n');
  for (final (column, sh, c) in sorted) {
    final at = where[(column, c)]!;
    out.writeln(
      [
        column,
        sh,
        c,
        '${at.length}: ${at.take(3).join('; ')}',
      ].map(cell).join('\t'),
    );
  }
  File('review/cell_syntax.tsv').writeAsStringSync(out.toString());
  final shapes = <String, Set<String>>{};
  for (final (column, sh, _) in sorted) {
    (shapes[column] ??= {}).add(sh);
  }
  for (final e in shapes.entries) {
    stdout.writeln(
      '${e.key}: ${sorted.where((r) => r.$1 == e.key).length} cells, '
      '${e.value.length} shapes',
    );
  }
}

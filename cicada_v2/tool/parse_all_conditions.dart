// Parses every Computable ANTLR cell in the generated maps and writes each
// result to review/hl7_map_condition_parses.tsv: the cell, how it was read,
// and the dialect rules it needed, or the error.
//
//   dart run tool/parse_all_conditions.dart
import 'dart:io';

import 'package:cicada_v2/src/conditions/condition.dart';
import 'package:cicada_v2/src/generated/hl7_maps.dart';

Future<void> main() async {
  final cells = <String>{};
  for (final m in hl7MessageMaps.values) {
    for (final r in m.rows) {
      if (r.condition.antlr != null) cells.add(r.condition.antlr!);
    }
  }
  for (final maps in [hl7SegmentMaps, hl7DatatypeMaps]) {
    for (final m in maps.values) {
      for (final r in m.rows) {
        if (r.condition.antlr != null) cells.add(r.condition.antlr!);
      }
    }
  }
  for (final m in hl7VocabMaps.values) {
    for (final r in m.rows) {
      if (r.condition.antlr != null) cells.add(r.condition.antlr!);
    }
  }
  final out =
      File('review/hl7_map_condition_parses.tsv').openWrite()
        ..writeln('cell\tread as\tdialect rules\terror');
  var failed = 0;
  for (final c in cells.toList()..sort()) {
    try {
      final p = parseMapCondition(c);
      out.writeln(
        '$c\t${p.condition}\t${(p.dialect.toList()..sort()).join(' ')}\t',
      );
    } on ConditionSyntaxError catch (e) {
      failed++;
      out.writeln('$c\t\t\t${e.message}');
    }
  }
  await out.close();
  stdout.writeln('${cells.length} distinct cells, $failed did not parse');
}

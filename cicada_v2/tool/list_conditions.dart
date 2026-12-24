// Lists every condition on a generated map row, one row per condition, so each
// can be read and every narrative one decided.
//
//   dart run tool/list_conditions.dart
//
// Output: review/hl7_map_conditions.tsv.
import 'dart:io';

import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';

void main() {
  final out = <List<String?>>[
    [
      'kind',
      'map',
      'identifier',
      'target',
      'computable ANTLR',
      'computable FHIRPath',
      'narrative',
    ],
  ];
  void add(
    String kind,
    String map,
    String? id,
    String? target,
    MapCondition c,
  ) {
    if (c.isEmpty) return;
    out.add([kind, map, id, target, c.antlr, c.fhirPath, c.narrative]);
  }

  for (final m in hl7MessageMaps.values) {
    for (final r in m.rows) {
      add('message', m.name, r.identifier, r.primaryTarget, r.condition);
    }
  }
  for (final (kind, maps) in [
    ('segment', hl7SegmentMaps),
    ('datatype', hl7DatatypeMaps),
  ]) {
    for (final m in maps.values) {
      for (final r in m.rows) {
        add(kind, m.name, r.identifier, r.attribute, r.condition);
      }
    }
  }
  for (final m in hl7VocabMaps.values) {
    for (final r in m.rows) {
      add('vocabulary', m.name, r.v2Code, r.fhirCode, r.condition);
    }
  }
  String cell(String? s) => (s ?? '').replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  File('review/hl7_map_conditions.tsv')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${out.map((r) => r.map(cell).join('\t')).join('\n')}\n',
    );
  final n = out.length - 1;
  final antlr = out.skip(1).where((r) => r[4] != null).length;
  final fp = out.skip(1).where((r) => r[5] != null).length;
  final narr = out.skip(1).where((r) => r[6] != null).length;
  stdout.writeln(
    '$n rows with a condition: $antlr ANTLR, $fp FHIRPath, $narr narrative',
  );
}

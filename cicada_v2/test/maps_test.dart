import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/maps/errata.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';
import 'package:test/test.dart';

void main() {
  test('the closure from VXU_V04 (counted by tool/generate_maps.dart)', () {
    expect(hl7MessageMaps.keys, ['VXU_V04']);
    expect(hl7SegmentMaps.length, 26);
    expect(hl7DatatypeMaps.length, 70);
    expect(hl7VocabMaps.length, 57);
  });

  test('cell errata reach the generated data', () {
    final pv2 = hl7SegmentMaps['PV2[Encounter]']!.rows.firstWhere(
      (r) => r.identifier == 'PV2-9' && r.attribute == 'extension[2].url',
    );
    expect(
      pv2.assignment,
      '"http://hl7.org/fhir/5.0/StructureDefinition/'
      'extension-Encounter.plannedEndDate"',
    );
    final dln = hl7DatatypeMaps['DLN[Identifier]']!.rows.firstWhere(
      (r) => r.identifier == 'DLN.1' && r.attribute!.endsWith('.system'),
    );
    expect(dln.attribute, 'type.coding.system');
    final codes = hl7VocabMaps['RepeatPattern']!.rows.map((r) => r.v2Code);
    expect(codes, containsAll(['U <spec>', 'Meal Related Timings']));
    expect(codes.where((c) => c != null && c.contains('"')), isEmpty);
  });

  test('no generated cell still holds an erratum source text', () {
    // Within the erratum's own map: the same text may rightly stand in
    // another map (XAD[Address] XAD.7 keeps `extension[2].uri`, which has
    // no url to correct it to).
    List<String?> cellsOf(String file) => [
      for (final r
          in hl7MessageMaps[file]?.rows ?? const <MessageMapRow>[]) ...[
        r.primaryTarget,
        r.segmentMap,
        r.references,
        r.condition.antlr,
      ],
      for (final r
          in {...hl7SegmentMaps, ...hl7DatatypeMaps}[file]?.rows ??
              const <FieldMapRow>[]) ...[
        r.attribute,
        r.assignment,
        r.condition.antlr,
      ],
      for (final r in hl7VocabMaps[file]?.rows ?? const <VocabMapRow>[]) ...[
        r.v2Code,
        r.fhirCode,
      ],
    ];
    // An erratum tied to one row (row, rowHas) or filling an empty cell is
    // checked on that row below; its text may rightly appear elsewhere.
    // A map outside the VXU closure (PR1[Procedure]) is not generated; the
    // generator itself fails on an erratum matching no cell of any file.
    for (final e in cellErrata.where(
      (e) => e.row == null && e.rowHas == null && e.from != '',
    )) {
      if (cellsOf(e.file).isEmpty) continue;
      expect(cellsOf(e.file), isNot(contains(e.from)), reason: e.file);
      expect(
        cellsOf(e.file),
        contains(e.to.isEmpty ? null : e.to),
        reason: '${e.file}: "${e.to}" not found',
      );
    }
  });

  test('identifier errata changed the identifier of their own rows', () {
    // An erratum on the identifier column (1), tied to the rows holding
    // rowHas: every such row now has the corrected identifier.
    final idErrata = cellErrata.where((e) => e.column == 1 && e.rowHas != null);
    expect(idErrata, isNotEmpty);
    for (final e in idErrata) {
      final rows = [
        for (final r in {...hl7SegmentMaps, ...hl7DatatypeMaps}[e.file]!.rows)
          if (r.attribute == e.rowHas) r,
      ];
      expect(rows, isNotEmpty, reason: '${e.file} ${e.rowHas}');
      for (final r in rows) {
        expect(r.identifier, e.to, reason: '${e.file} ${e.rowHas}');
      }
    }
  });

  test('row-bound cell errata changed their own row', () {
    // Every cell of the rows an erratum names (identifier, and rowHas when
    // given), as the generator wrote them.
    List<List<String>> rowsOf(CellErratum e) {
      final m = hl7MessageMaps[e.file];
      if (m != null) {
        return [
          for (final r in m.rows)
            if (r.identifier == e.row)
              [
                r.primaryTarget,
                r.segmentMap,
                r.references,
                r.condition.antlr,
              ].whereType<String>().toList(),
        ];
      }
      final f = {...hl7SegmentMaps, ...hl7DatatypeMaps}[e.file]!;
      return [
        for (final r in f.rows)
          if (r.identifier == e.row)
            [
              r.attribute,
              r.dataTypeMap,
              r.assignment,
              r.condition.antlr,
            ].whereType<String>().toList(),
      ].where((cells) => e.rowHas == null || cells.contains(e.rowHas)).toList();
    }

    for (final e in cellErrata.where((e) => e.row != null)) {
      final rows = rowsOf(e);
      final what = '${e.file} ${e.row} ${e.rowHas ?? ''} "${e.from}"';
      expect(rows, isNotEmpty, reason: what);
      if (e.from.isNotEmpty) {
        expect(rows.expand((r) => r), isNot(contains(e.from)), reason: what);
      }
      if (e.to.isNotEmpty) {
        expect(rows.expand((r) => r), contains(e.to), reason: what);
      }
    }
  });
}

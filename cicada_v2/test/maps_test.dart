import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/maps/errata.dart';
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
    final all = [
      for (final m in [...hl7SegmentMaps.values, ...hl7DatatypeMaps.values])
        for (final r in m.rows) ...[r.attribute, r.assignment],
      for (final m in hl7VocabMaps.values)
        for (final r in m.rows) ...[r.v2Code, r.fhirCode],
    ];
    for (final e in cellErrata) {
      expect(all, isNot(contains(e.from)), reason: e.file);
    }
  });
}

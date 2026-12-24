import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/interpreter/fhir_path.dart';
import 'package:test/test.dart';

void main() {
  test('every FHIR Attribute and Primary Target cell in the chain parses', () {
    final cells = <String, String>{};
    for (final m in hl7MessageMaps.values) {
      for (final r in m.rows) {
        if (r.primaryTarget != null) {
          cells[r.primaryTarget!] = '${m.name} ${r.identifier}';
        }
      }
    }
    for (final maps in [hl7SegmentMaps, hl7DatatypeMaps]) {
      for (final m in maps.values) {
        for (final r in m.rows) {
          if (r.attribute != null) {
            cells[r.attribute!] = '${m.name} ${r.identifier}';
          }
        }
      }
    }
    final failures = <String>[];
    for (final e in cells.entries) {
      try {
        parseFhirPath(e.key);
      } on FhirPathSyntaxError catch (x) {
        failures.add('${e.value}: $x');
      }
    }
    // 574 distinct attribute cells and 27 primary target cells, none both
    // (review/cell_syntax.tsv, written by tool/list_cell_syntax.dart).
    expect(cells.length, 574 + 27);
    expect(failures, isEmpty, reason: failures.join('\n'));
  });

  test('the notation', () {
    final p = parseFhirPath('[1-6].identifier[1].assigner(Organization)');
    expect(p.prefix, isA<RangeIndex>());
    expect(p.steps[1].ref!.types, ['Organization']);
    final q = parseFhirPath(
      'requester(PractitionerRole.organization(Organization.address))',
    );
    expect(q.steps.single.ref!.inner.single.ref!.inner.single.name, 'address');
    final r = parseFhirPath('identifier[1].type.coding.code="PLAC"');
    expect(r.assigned, 'PLAC');
    expect((r.steps.first.index! as NumberedIndex).n, 1);
    final s = parseFhirPath('agent[1].who(Organization|Device)');
    expect(s.steps.last.ref!.types, ['Organization', 'Device']);
    final t = parseFhirPath('component[each].valueString');
    expect(t.steps.first.index, isA<EachIndex>());
    final u = parseFhirPath('extension[1]:group.url');
    expect(u.steps.first.slice, 'group');
    expect(() => parseFhirPath('coding[3.version'), throwsA(isA<Exception>()));
  });
}

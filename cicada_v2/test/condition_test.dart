import 'package:cicada_v2/src/conditions/condition.dart';
import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/maps/errata.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';
import 'package:test/test.dart';

/// A message as a table of element text, for evaluating conditions. Each
/// repetition is written in version 2 encoding: '^' between components, '&'
/// between subcomponents.
class _Ctx implements ConditionContext {
  _Ctx(this.values, {this.external = const {}});
  final Map<String, List<String>> values;
  final Map<String, Set<String>> external;
  @override
  List<List<String>> repetitions(V2Ref ref) => [
    for (final r in values['$ref'] ?? const <String>[]) r.split(RegExp('[&^]')),
  ];
  @override
  bool inExternalSet(String url, String value) =>
      external[url]?.contains(value) ?? false;
}

bool _eval(String cell, Map<String, List<String>> values) =>
    parseCondition(cell).condition.evaluate(_Ctx(values));

/// Every condition cell on a generated row, with the row it sits on.
List<(String map, String? id, MapCondition c)> _allConditions() => [
  for (final m in hl7MessageMaps.values)
    for (final r in m.rows) (m.name, r.identifier, r.condition),
  for (final maps in [hl7SegmentMaps, hl7DatatypeMaps])
    for (final m in maps.values)
      for (final r in m.rows) (m.name, r.identifier, r.condition),
  for (final m in hl7VocabMaps.values)
    for (final r in m.rows) (m.name, r.v2Code, r.condition),
];

void main() {
  group("HL7's cells", () {
    final cells = {
      for (final (_, _, c) in _allConditions())
        if (c.antlr != null) c.antlr!,
    };

    test('the census found the cells (independent count)', () {
      // 139 distinct ANTLR cells on 256 rows reached from VXU_V04. Counted
      // 2026-12-23 by reading the CSV files directly with Python's csv module
      // (independent of the generator); tool/list_conditions.dart, which
      // reads the generated data, gives the same numbers.
      // Cell errata that fill an empty condition cell (column 6) add rows
      // with a condition the CSV count does not have.
      final filled = cellErrata.where((e) => e.column == 6 && e.from.isEmpty);
      expect(filled.length, 2); // OBX[Observation-Component] OBX-23, OBX-24
      expect(cells.length, 139);
      expect(
        _allConditions().where((r) => r.$3.antlr != null).length,
        256 + filled.length,
      );
    });

    test('every cell parses, after errata', () {
      final failed = <String>[];
      for (final c in cells) {
        try {
          parseMapCondition(c);
        } on ConditionSyntaxError catch (e) {
          failed.add('$e');
        }
      }
      expect(failed, isEmpty);
    });

    test('every erratum is needed and still matches a cell', () {
      for (final e in conditionErrata.entries) {
        expect(cells, contains(e.key), reason: 'stale erratum ${e.key}');
        if (conditionErrataOfMeaning.contains(e.key)) {
          // Parses as written; corrected for meaning, so the two differ.
          expect(() => parseCondition(e.key), returnsNormally);
          expect(e.value, isNot(e.key));
        } else {
          expect(
            () => parseCondition(e.key),
            throwsA(isA<ConditionSyntaxError>()),
            reason: 'erratum not needed: ${e.key}',
          );
        }
        expect(() => parseCondition(e.value), returnsNormally);
      }
    });

    test('every dialect rule is used by some cell, and no unnamed one', () {
      final used = <String>{};
      for (final c in cells) {
        used.addAll(parseMapCondition(c).dialect);
      }
      expect(used, unorderedEquals(dialectRules.keys));
    });
  });

  group('grammar (ANTLR Condition Syntax page)', () {
    test('VALUED and NOT VALUED', () {
      expect(
        _eval('IF PID-7 VALUED', {
          'PID-7': ['20200101'],
        }),
        isTrue,
      );
      expect(
        _eval('IF PID-7 VALUED', {
          'PID-7': [''],
        }),
        isFalse,
      );
      expect(_eval('IF PID-7 VALUED', {}), isFalse);
      expect(_eval('IF PID-7 NOT VALUED', {}), isTrue);
    });

    test('the explicit null "" is not valued', () {
      expect(
        _eval('IF PID-7 VALUED', {
          'PID-7': ['""'],
        }),
        isFalse,
      );
    });

    test('a later repetition makes an element valued', () {
      expect(
        _eval('IF PID-3 VALUED', {
          'PID-3': ['', 'X'],
        }),
        isTrue,
      );
    });

    test('EQUALS reads the first repetition, exactly', () {
      expect(
        _eval('IF OBX-2 EQUALS "NM"', {
          'OBX-2': ['NM'],
        }),
        isTrue,
      );
      expect(
        _eval('IF OBX-2 EQUALS "NM"', {
          'OBX-2': ['nm'],
        }),
        isFalse,
      );
      expect(
        _eval('IF OBX-2 EQUALS "NM"', {
          'OBX-2': ['ST', 'NM'],
        }),
        isFalse,
      );
      expect(_eval('IF OBX-2 NOT EQUALS "NM"', {}), isTrue);
    });

    test('EQUALS another element', () {
      final v = {
        'PID-11.9': ['A'],
        'PID-12': ['A'],
      };
      expect(_eval('IF PID-11.9 EQUALS PID-12', v), isTrue);
      expect(_eval('IF PID-11.9 NOT EQUALS PID-12', v), isFalse);
    });

    test('IN and NOT IN', () {
      expect(
        _eval('IF HD.3 IN ("ISO", "UUID")', {
          'HD-3': ['UUID'],
        }),
        isTrue,
      );
      expect(
        _eval('IF HD.3 IN ("ISO", "UUID")', {
          'HD-3': ['DNS'],
        }),
        isFalse,
      );
      expect(
        _eval('IF HD.3 NOT IN ("ISO", "UUID")', {
          'HD-3': ['DNS'],
        }),
        isTrue,
      );
    });

    test('LST.COUNT relations count repetitions with text', () {
      final v = {
        'OBX-5': ['1', '', '2'],
      };
      expect(_eval('IF OBX-5 LST.COUNT EQUALS 2', v), isTrue);
      expect(_eval('IF OBX-5 LST.COUNT GREATER THAN 1', v), isTrue);
      expect(_eval('IF OBX-5 LST.COUNT LESS THAN OR EQUALS 1', v), isFalse);
      expect(_eval('IF OBX-5 LST.COUNT GREATER THAN OR EQUALS 2', v), isTrue);
      expect(_eval('IF OBX-5 LST.COUNT LESS THAN 2', v), isFalse);
      expect(_eval('IF OBX-5 LST.COUNT NOT EQUALS 2', v), isFalse);
    });

    test('LENGTH', () {
      expect(
        _eval('IF PID-7 LENGTH GREATER THAN 8', {
          'PID-7': ['202001011200'],
        }),
        isTrue,
      );
      expect(
        _eval('IF PID-7 LENGTH GREATER THAN 8', {
          'PID-7': ['20200101'],
        }),
        isFalse,
      );
    });

    test('AND and OR bind equally, left to right (the grammar)', () {
      // (A OR B) AND C
      const cell = 'IF PID-1 VALUED OR PID-2 VALUED AND PID-3 VALUED';
      expect(
        _eval(cell, {
          'PID-1': ['x'],
        }),
        isFalse,
      );
      expect(
        _eval(cell, {
          'PID-2': ['x'],
          'PID-3': ['x'],
        }),
        isTrue,
      );
      // (A AND B) OR C
      expect(
        _eval('IF PID-1 VALUED AND PID-2 VALUED OR PID-3 VALUED', {
          'PID-3': ['x'],
        }),
        isTrue,
      );
      expect(
        _eval('IF PID-1 VALUED OR (PID-2 VALUED AND PID-3 VALUED)', {
          'PID-1': ['x'],
        }),
        isTrue,
      );
    });

    test('prefix NOT covers the chain after it (the grammar)', () {
      // NOT (A AND B)
      expect(
        _eval('IF NOT PID-1 VALUED AND PID-2 VALUED', {
          'PID-1': ['x'],
        }),
        isTrue,
      );
      expect(
        _eval('IF NOT (PID-1 VALUED OR PID-2 VALUED)', {}),
        isTrue,
      );
    });

    test('VALUED reads every component; the null value is not valued', () {
      // HL7 v2.5.1 Chapter 2, sections 2.9.3.2 and 2.5.3 (read 2026-12-23).
      expect(
        _eval('IF PID-34 VALUED', {
          'PID-34': ['^2.16.840.1.113883.19^ISO'],
        }),
        isTrue,
      );
      expect(
        _eval('IF PID-34 VALUED', {
          'PID-34': ['""'],
        }),
        isFalse,
      );
      expect(
        _eval('IF PID-34 VALUED', {
          'PID-34': ['^^'],
        }),
        isFalse,
      );
      expect(
        _eval('IF PID-11 LST.COUNT EQUALS 1', {
          'PID-11': ['^^Atlanta^GA^30303'],
        }),
        isTrue,
      );
      // EQUALS reads the first component: the code.
      expect(
        _eval('IF PID-8 EQUALS "F"', {
          'PID-8': ['F^Female^HL70001'],
        }),
        isTrue,
      );
    });

    test('a component reference', () {
      expect(
        parseCondition('IF PRT-4.1 EQUALS "OP"').condition,
        const Equals(V2Ref('PRT', [4, 1]), Constant('OP')),
      );
    });
  });

  group('dialect rules', () {
    ParsedCondition p(String s) => parseCondition(s);

    test('case', () {
      expect(p('If XON.10 is valued').dialect, contains('case'));
      expect(
        p('If XON.10 is valued').condition,
        p('IF XON.10 VALUED').condition,
      );
    });

    test('repeated-if', () {
      final c = p('IF PRT-9 VALUED OR IF PRT-14 VALUED');
      expect(c.dialect, contains('repeated-if'));
      expect(c.condition, p('IF PRT-9 VALUED OR PRT-14 VALUED').condition);
    });

    test('is-equals', () {
      for (final s in ['IF OBX-11 IS "X"', 'IF HD-3 = "X"']) {
        expect(p(s).dialect, contains('is-equals'));
      }
      expect(
        p('IF OBX-11 IS "X"').condition,
        p('IF OBX-11 EQUALS "X"').condition,
      );
      expect(
        p('IF OBX-2 IS NOT "NA"').condition,
        p('IF OBX-2 NOT EQUALS "NA"').condition,
      );
      expect(
        p('IF SN.1 NOT EQUAL TO "="').condition,
        p('IF SN.1 NOT EQUALS "="').condition,
      );
    });

    test('is-valued', () {
      expect(
        p('IF PID-11 IS NOT VALUED').condition,
        p('IF PID-11 NOT VALUED').condition,
      );
      expect(
        p('IF XCN.19 DOES NOT EXIST').condition,
        p('IF XCN.19 NOT VALUED').condition,
      );
      expect(p('IF CWE.1 IS VALUED').condition, p('IF CWE.1 VALUED').condition);
    });

    test('is-in', () {
      expect(
        p('IF PRT-2 IS IN ("A", "X")').condition,
        p('IF PRT-2 IN ("A", "X")').condition,
      );
    });

    test('shared-test', () {
      expect(
        p('IF PID-33 AND PID-34 VALUED').condition,
        p('IF PID-33 VALUED AND PID-34 VALUED').condition,
      );
      expect(
        p('If SN.3 OR SN.4 VALUED').condition,
        p('IF SN.3 VALUED OR SN.4 VALUED').condition,
      );
    });

    test('a bare element with no test to share is refused', () {
      expect(
        () => parseCondition('IF PID-33 AND PID-34 EQUALS "X"'),
        throwsA(isA<ConditionSyntaxError>()),
      );
    });

    test('implicit-self', () {
      final c = p('IF NOT VALUED OR NOT IN ("ISO", "UUID")');
      expect(c.dialect, contains('implicit-self'));
      expect(
        c.condition.evaluate(
          _Ctx({
            '(self)': ['DNS'],
          }),
        ),
        isTrue,
      );
      expect(
        c.condition.evaluate(
          _Ctx({
            '(self)': ['ISO'],
          }),
        ),
        isFalse,
      );
      expect(c.condition.evaluate(_Ctx({})), isTrue);
    });

    test('count', () {
      expect(
        p('IF OBX-33 COUNT>1').condition,
        p('IF OBX-33 LST.COUNT GREATER THAN 1').condition,
      );
      expect(
        p('IF OBX-33 COUNT=1').condition,
        p('IF OBX-33 LST.COUNT EQUALS 1').condition,
      );
    });

    test('dot-field', () {
      expect(p('IF ORC.1 IS "NW"').dialect, contains('dot-field'));
      expect(p('IF ORC.1 IS "NW"').condition, p('IF ORC-1 IS "NW"').condition);
      expect(p('IF CWE.1 VALUED').dialect, isNot(contains('dot-field')));
    });

    test('external-set', () {
      const url =
          'http://hl7.org/implement/standards/fhir/identifier-registry.html';
      final c = p('IF CX.4 IN $url');
      expect(c.dialect, contains('external-set'));
      final ctx = _Ctx(
        {
          'CX-4': ['NPI'],
        },
        external: {
          url: {'NPI'},
        },
      );
      expect(c.condition.evaluate(ctx), isTrue);
    });

    test('unknown words are refused, not skipped', () {
      expect(
        () => parseCondition('IF PV1-20 VALUE'),
        throwsA(isA<ConditionSyntaxError>()),
      );
    });
  });

  group('FHIRPath twins', () {
    // Every FHIRPath cell in the maps has an ANTLR cell on the same row. Read
    // the FHIRPath subset HL7 uses (element("n"), =, empty(), and) into the
    // same tree, and check the two cells say the same thing.
    Condition readFhirPath(String fp, String segment) {
      final element = RegExp(r'^(?:([A-Z0-9]{3})\.)?element\("([\d.]+)"\)');
      Condition atom(String s) {
        final m = element.firstMatch(s);
        if (m == null) throw FormatException('unread FHIRPath', s);
        final ref = V2Ref(
          m.group(1) ?? segment,
          m.group(2)!.split('.').map(int.parse).toList(),
        );
        final rest = s.substring(m.end);
        if (rest == '.empty()') return Not(Valued(ref));
        final eq = RegExp(r'^="([^"]*)"$').firstMatch(rest);
        if (eq != null) return Equals(ref, Constant(eq.group(1)!));
        throw FormatException('unread FHIRPath', s);
      }

      final wrapped = fp.startsWith('(') && fp.endsWith(')');
      final body = wrapped ? fp.substring(1, fp.length - 1) : fp;
      final parts = wrapped ? body.split(')and(') : [body];
      return parts.length == 1
          ? atom(parts.single)
          : And(parts.map(atom).toList());
    }

    final rows = [
      for (final (map, id, c) in _allConditions())
        if (c.fhirPath != null) (map, id, c),
    ];

    test('19 FHIRPath cells, each with an ANTLR twin', () {
      expect(rows, hasLength(19));
      expect(rows.every((r) => r.$3.antlr != null), isTrue);
    });

    test('each twin agrees, or is a recorded disagreement', () {
      for (final (map, id, c) in rows) {
        final segment =
            id!.contains('.') && id.startsWith('VXU')
                ? id.split('.').last
                : id.split('-').first;
        final fp = readFhirPath(c.fhirPath!, segment);
        final antlr = parseMapCondition(c.antlr!).condition;
        if (fhirPathDisagreements[c.fhirPath] == c.antlr) {
          expect(fp, isNot(antlr), reason: '$map $id disagreement is stale');
        } else {
          expect(fp, antlr, reason: '$map $id');
        }
      }
    });
  });
}

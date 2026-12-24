// Lists every element that differs between FHIR R4 (4.0.1), which HL7
// Version 2 to FHIR 1.0.0 targets and the interpreter reads, and R4B
// (4.3.0), which our fhir_r4 package implements and cicada reads the Bundle
// with.
//
//   dart run tool/list_r4b_differences.dart <hl7.fhir.r4.core#4.0.1/package/> \
//       <hl7.fhir.r4b.core#4.3.0/package/>
//
// For each resource and complex data type in either release: an element in
// one only, or one whose maximum cardinality, types or required value set
// differs. Column "VXU chain" says whether the resource or data type is one
// the generated VXU maps write (named in a primary target, a reference target
// or a data type map's target). Output: review/r4b_differences.tsv.
import 'dart:convert';
import 'dart:io';

import 'package:cicada_v2/src/generated/hl7_maps.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/list_r4b_differences.dart <r4 pkg/> <r4b pkg/>',
    );
    exitCode = 2;
    return;
  }
  final r4 = _read(args[0]);
  final r4b = _read(args[1]);
  final chain = _chainTypes();
  final out = <List<String>>[
    ['type', 'element', 'change', '4.0.1', '4.3.0', 'VXU chain'],
  ];
  final types = {...r4.keys, ...r4b.keys}.toList()..sort();
  var inChain = 0;
  for (final t in types) {
    final a = r4[t];
    final b = r4b[t];
    final used = chain.contains(t) ? 'yes' : '';
    if (a == null || b == null) {
      out.add([
        t,
        t,
        if (a == null) 'type only in 4.3.0' else 'type only in 4.0.1',
        if (a == null) '' else 'present',
        if (b == null) '' else 'present',
        used,
      ]);
      if (used.isNotEmpty) inChain++;
      continue;
    }
    final paths = {...a.keys, ...b.keys}.toList()..sort();
    for (final p in paths) {
      final x = a[p];
      final y = b[p];
      final changes = <(String, String, String)>[];
      if (x == null || y == null) {
        changes.add((
          x == null ? 'element only in 4.3.0' : 'element only in 4.0.1',
          x?.describe ?? '',
          y?.describe ?? '',
        ));
      } else {
        if (x.max != y.max) changes.add(('max', x.max, y.max));
        if (x.types != y.types) changes.add(('types', x.types, y.types));
        if (x.required != y.required) {
          changes.add(('required value set', x.required, y.required));
        }
      }
      for (final (what, before, after) in changes) {
        out.add([t, p, what, before, after, used]);
        if (used.isNotEmpty) inChain++;
      }
    }
  }
  String cell(String s) => s.replaceAll(RegExp(r'[\t\r\n]+'), ' ');
  File('review/r4b_differences.tsv')
    ..createSync(recursive: true)
    ..writeAsStringSync(
      '${out.map((r) => r.map(cell).join('\t')).join('\n')}\n',
    );
  stdout.writeln(
    '${out.length - 1} differences, $inChain in types the VXU chain writes',
  );
}

class _Element {
  _Element(this.max, this.types, this.required);
  final String max;
  final String types;
  final String required;
  String get describe =>
      'max $max; $types${required.isEmpty ? '' : '; required $required'}';
}

/// Type name -> element path -> definition, from the snapshots of the
/// resources and complex data types (kind resource or complex-type,
/// derivation specialization) in one core package.
Map<String, Map<String, _Element>> _read(String dir) {
  final out = <String, Map<String, _Element>>{};
  final files =
      Directory(dir)
          .listSync()
          .whereType<File>()
          .where(
            (f) => f.uri.pathSegments.last.startsWith('StructureDefinition-'),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final sd = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final kind = sd['kind'];
    if (kind != 'resource' && kind != 'complex-type') continue;
    if (sd['derivation'] != 'specialization') continue;
    final type = sd['type'] as String;
    final els = <String, _Element>{};
    final snap = sd['snapshot'] as Map<String, dynamic>?;
    for (final e in (snap?['element'] as List? ?? const [])) {
      final m = e as Map<String, dynamic>;
      final types = [
        for (final t in (m['type'] as List? ?? const []))
          [
            (t as Map<String, dynamic>)['code'],
            ...((t['targetProfile'] as List? ?? const []).map(
              (p) => '$p'.split('/').last,
            )),
          ].join(':'),
      ]..sort();
      final binding = m['binding'] as Map<String, dynamic>?;
      final required =
          binding?['strength'] == 'required'
              ? '${binding?['valueSet'] ?? ''}'.split('|').first
              : '';
      els[m['path'] as String] = _Element(
        '${m['max']}',
        types.isEmpty
            ? 'contentReference ${m['contentReference']}'
            : types.join(' '),
        required,
      );
    }
    out[type] = els;
  }
  return out;
}

/// Resource and data type names the generated maps write to.
Set<String> _chainTypes() {
  final names = <String>{};
  final word = RegExp('[A-Z][A-Za-z]+');
  void scan(String? s) {
    if (s == null) return;
    for (final m in word.allMatches(s)) {
      names.add(m[0]!);
    }
  }

  for (final m in hl7MessageMaps.values) {
    for (final r in m.rows) {
      scan(r.primaryTarget);
    }
  }
  for (final maps in [hl7SegmentMaps, hl7DatatypeMaps]) {
    for (final m in maps.values) {
      scan(m.name);
      for (final r in m.rows) {
        scan(r.attribute);
        scan(r.dataTypeMap);
      }
    }
  }
  return names;
}

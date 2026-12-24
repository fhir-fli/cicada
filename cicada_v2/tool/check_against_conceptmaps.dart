// Checks the generated maps against the ConceptMaps HL7 published from the
// same CSV files, as an instrument independent of our CSV reader.
//
//   dart run tool/check_against_conceptmaps.dart <package/>
//
// <package/> is the unpacked hl7.fhir.uv.v2mappings#1.0.0 package
// (https://packages.fhir.org/hl7.fhir.uv.v2mappings/1.0.0). For every map,
// the multiset of (identifier, target, condition, assignment, vocabulary
// link) is compared. HL7's converter leaves out three columns (Segment Map,
// References, Data Type Mapping), so those are not compared.
//
// Output: review/conceptmap_check.tsv (one line per map) and a summary.
import 'dart:convert';
import 'dart:io';

import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'usage: dart run tool/check_against_conceptmaps.dart <package/>',
    );
    exitCode = 2;
    return;
  }
  final maps = <String, Map<String, dynamic>>{};
  for (final f in Directory(args.single).listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.startsWith('ConceptMap-')) continue;
    final j = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    maps[j['id'] as String] = j;
  }

  final out =
      File('review/conceptmap_check.tsv').openWrite()
        ..writeln('map\tConceptMap\tours\ttheirs\tonly ours\tonly theirs');
  var same = 0;
  var differ = 0;
  var missing = 0;

  void report(
    String name,
    String? id,
    List<String> ours,
    List<String>? theirs,
  ) {
    if (theirs == null) {
      missing++;
      out.writeln('$name\t\t${ours.length}\t\t\t');
      return;
    }
    final a = _counts(ours);
    final b = _counts(theirs);
    final onlyOurs = _minus(a, b);
    final onlyTheirs = _minus(b, a);
    if (onlyOurs.isEmpty && onlyTheirs.isEmpty) {
      same++;
    } else {
      differ++;
    }
    out.writeln(
      '$name\t$id\t${ours.length}\t${theirs.length}\t'
      '${onlyOurs.join(' | ')}\t${onlyTheirs.join(' | ')}',
    );
  }

  final vocabIds = <String, String>{};
  for (final m in hl7MessageMaps.values) {
    final id = 'message-${m.name.toLowerCase().replaceAll('_', '-')}-to-bundle';
    final ours = [
      for (final r in m.rows)
        if (r.primaryTarget != null)
          _key(
            r.identifier,
            r.primaryTarget!.replaceFirst(RegExp(r'="[^"]*"?$'), ''),
            r.condition,
            null,
            null,
          ),
    ];
    report(m.name, id, ours, _theirs(maps[id]));
  }
  for (final (kind, table) in [
    ('segment', hl7SegmentMaps),
    ('datatype', hl7DatatypeMaps),
  ]) {
    for (final m in table.values) {
      final id = _fieldMapId(kind, m.name);
      final ours = [
        for (final r in m.rows)
          // HL7's converter writes no element for a row with no
          // identifier, and cuts an inline ="value" off the attribute.
          if (r.attribute != null && r.identifier != null)
            _key(
              r.identifier,
              r.attribute!.replaceFirst(RegExp(r'="[^"]*"?$'), ''),
              r.condition,
              r.assignment,
              null,
            ),
      ];
      report(m.name, id, ours, _theirs(maps[id]));
      // Which ConceptMap HL7 linked each of our vocabulary names to.
      final cm = maps[id];
      if (cm == null) continue;
      for (final r in m.rows) {
        if (r.vocabularyMap == null || r.identifier == null) continue;
        final via = _viaOf(cm, r.identifier!, r.attribute);
        if (via == null) continue;
        final key = _vocabKey(r.vocabularyMap!);
        final seen = vocabIds.putIfAbsent(key, () => via);
        if (seen != via) {
          out.writeln('$key\t\t\t\tlinked to $seen\tand to $via');
          differ++;
        }
      }
    }
  }
  for (final m in hl7VocabMaps.values) {
    final ours = [
      for (final r in m.rows)
        if (r.v2Code != null) '${r.v2Code} -> ${r.fhirCode ?? ''}',
    ];
    // A table no checked row links to is found by its v2 table name
    // (HL70432 -> table-hl70432-to-...), when exactly one map has it.
    var via = vocabIds[m.name];
    final system = m.rows
        .map((r) => r.v2System)
        .firstWhere((x) => x != null && x.isNotEmpty, orElse: () => null);
    if (via == null && system != null) {
      final prefix = 'table-${system.toLowerCase()}-to-';
      final hits = maps.keys.where((k) => k.startsWith(prefix)).toList();
      if (hits.length == 1) via = 'ConceptMap/${hits.single}';
    }
    final cm =
        via == null || via == 'unspecified_mapping'
            ? null
            : maps[via.replaceFirst('ConceptMap/', '')];
    if (cm == null && ours.isEmpty) {
      same++;
      out.writeln('${m.name}\t$via\t0\t0\t\t');
      continue;
    }
    report(m.name, via, ours, cm == null ? null : _vocabPairs(cm));
  }
  await out.close();
  stdout.writeln(
    '$same maps match, $differ differ, $missing with no ConceptMap',
  );
}

String _fieldMapId(String kind, String name) {
  final m = RegExp(r'^([A-Z0-9]+)\[([^\]-]+)(?:-(.+))?\]$').firstMatch(name);
  if (m == null) return '$kind-${name.toLowerCase()}';
  final v2 = m.group(1)!.toLowerCase();
  // HD[MessageHeader.destination-endpoint] is
  // datatype-hd-endpoint-to-messageheader-destination.
  final target = m.group(2)!.toLowerCase().replaceAll('.', '-');
  final flavor = m.group(3)?.toLowerCase();
  return flavor == null
      ? '$kind-$v2-to-$target'
      : '$kind-$v2-$flavor-to-$target';
}

String _key(
  String? identifier,
  String? target,
  MapCondition c,
  String? assignment,
  String? vocab,
) => [
  identifier ?? '',
  target ?? '',
  c.antlr ?? '',
  c.fhirPath ?? '',
  c.narrative ?? '',
  assignment ?? '',
  if (vocab != null) 'via:$vocab',
].map(_squash).join(' ~ ');

String _squash(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

List<String>? _theirs(Map<String, dynamic>? cm) {
  if (cm == null) return null;
  final out = <String>[];
  for (final g in (cm['group'] as List? ?? const [])) {
    for (final e in ((g as Map)['element'] as List)) {
      final el = e as Map<String, dynamic>;
      for (final t in (el['target'] as List)) {
        final tg = t as Map<String, dynamic>;
        if (tg['code'] == null) continue;
        String dep(String p) =>
            [
              for (final d in (tg['dependsOn'] as List? ?? const []))
                if ((d as Map)['property'] == p) d['value'] as String,
            ].join();
        String? info(String url) {
          for (final x in (tg['extension'] as List? ?? const [])) {
            for (final y in ((x as Map)['extension'] as List? ?? const [])) {
              final m = y as Map<String, dynamic>;
              if (m['url'] == url) {
                return (m['valueString'] ?? m['valueUrl'] ?? m['valueCode'])
                    as String?;
              }
            }
          }
          return null;
        }

        out.add(
          [
            el['code'] as String? ?? '',
            tg['code'] as String,
            dep('Computable-ANTLR'),
            dep('Computable-FHIRPath'),
            dep('Narrative-Condition'),
            info('assignment') ?? '',
          ].map(_squash).join(' ~ '),
        );
      }
    }
  }
  return out;
}

List<String> _vocabPairs(Map<String, dynamic> cm) => [
  for (final g in (cm['group'] as List? ?? const []))
    for (final e in ((g as Map)['element'] as List))
      for (final t in ((e as Map)['target'] as List))
        '${e['code']} -> ${(t as Map)['code'] ?? ''}',
];

Map<String, int> _counts(List<String> xs) {
  final m = <String, int>{};
  for (final x in xs) {
    m[x] = (m[x] ?? 0) + 1;
  }
  return m;
}

List<String> _minus(Map<String, int> a, Map<String, int> b) => [
  for (final e in a.entries)
    for (var i = 0; i < e.value - (b[e.key] ?? 0); i++) e.key,
];

String _vocabKey(String link) {
  // The generator's rule (generate_maps.dart, _norm).
  String norm(String x) => x.replaceAll(RegExp('[ /]'), '').toLowerCase();
  return hl7VocabMaps.keys.firstWhere((k) => norm(k) == norm(link));
}

/// The mappedVia HL7 wrote on the row for [identifier] and [attribute].
String? _viaOf(Map<String, dynamic> cm, String identifier, String? attribute) {
  final target = attribute?.replaceFirst(RegExp(r'="[^"]*"?$'), '');
  for (final g in (cm['group'] as List? ?? const [])) {
    for (final e in ((g as Map)['element'] as List)) {
      if ((e as Map)['code'] != identifier) continue;
      for (final t in (e['target'] as List)) {
        if ((t as Map)['code'] != target) continue;
        for (final x in (t['extension'] as List? ?? const [])) {
          for (final y in ((x as Map)['extension'] as List? ?? const [])) {
            if ((y as Map)['url'] == 'mappedVia') {
              return y['valueUrl'] as String?;
            }
          }
        }
      }
    }
  }
  return null;
}

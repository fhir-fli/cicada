// Checks lib/src/table_0396.dart against HL7 Terminology: every name is a
// code of CodeSystem v2-0396, and every URL is a preferred uri of some
// NamingSystem; and every PHIN VADS entry is a code of v2-0396 whose OID is
// the system of some value set in the PHIN VADS package.
//
//   dart run tool/check_table_0396.dart <hl7.terminology#7.5.0/package> \
//       <us.cdc.phinvads#0.12.0/package>
//
// Output: review/table_0396_check.tsv.
import 'dart:convert';
import 'dart:io';

import 'package:cicada_v2/src/table_0396.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/check_table_0396.dart <terminology package/> '
      '<phinvads package/>',
    );
    exitCode = 2;
    return;
  }
  final dir = args.first;
  Map<String, dynamic> read(String f) =>
      jsonDecode(File('$dir/$f').readAsStringSync()) as Map<String, dynamic>;
  final cs = read('CodeSystem-v2-0396.json');
  final codes = {
    for (final c in cs['concept'] as List) (c as Map)['code'] as String,
  };
  final preferred = <String, String>{};
  for (final f in Directory(dir).listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.startsWith('NamingSystem-')) continue;
    final ns = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    for (final u in ns['uniqueId'] as List) {
      final m = u as Map<String, dynamic>;
      if (m['type'] == 'uri' && m['preferred'] == true) {
        preferred[m['value'] as String] = ns['id'] as String;
      }
    }
  }
  final out =
      File('review/table_0396_check.tsv').openWrite()
        ..writeln('name\turl\tin v2-0396\tpreferred in NamingSystem');
  var bad = 0;
  for (final e in table0396.entries) {
    final inTable = codes.contains(e.key);
    final ns = preferred[e.value];
    if (!inTable || ns == null) bad++;
    out.writeln('${e.key}\t${e.value}\t$inTable\t${ns ?? ''}');
  }
  // PHIN VADS: the OID must be a compose system of some value set.
  final phinSystems = <String, String>{};
  for (final f in Directory(args[1]).listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.startsWith('ValueSet-')) continue;
    final vs = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
    final compose = vs['compose'] as Map<String, dynamic>?;
    for (final inc in (compose?['include'] as List?) ?? const []) {
      final sys = (inc as Map<String, dynamic>)['system'] as String?;
      if (sys != null) phinSystems.putIfAbsent(sys, () => vs['id'] as String);
    }
  }
  for (final e in phinVadsSystems.entries) {
    final inTable = codes.contains(e.key);
    final vs = phinSystems[e.value];
    if (!inTable || vs == null) bad++;
    out.writeln(
      '${e.key}\t${e.value}\t$inTable\t${vs == null ? '' : 'PHIN VADS $vs'}',
    );
  }
  await out.close();
  stdout.writeln(
    '${table0396.length + phinVadsSystems.length} entries, $bad failing',
  );
  if (bad > 0) exitCode = 1;
}

// Converts a version 2 message file to a FHIR Bundle with HL7's maps.
//
//   dart run tool/convert.dart <message.hl7> <out.json>
//
// Writes the Bundle to <out.json> and the conversion's issues, one per line,
// to <out.json>.issues.txt.
import 'dart:convert';
import 'dart:io';

import 'package:cicada_v2/src/interpreter/interpreter.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln(
      'usage: dart run tool/convert.dart <message.hl7> <out.json>',
    );
    exitCode = 2;
    return;
  }
  var n = 0;
  final result = V2ToFhir(
    clock: () => DateTime.utc(2026, 12, 24, 12),
    newId: () => 'id-${++n}',
  ).convert(File(args[0]).readAsStringSync());
  File(args[1]).writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(result.bundle),
  );
  File('${args[1]}.issues.txt').writeAsStringSync(
    result.issues.map((i) => '$i\n').join(),
  );
  stdout.writeln(
    '${(result.bundle['entry'] as List? ?? const []).length} resources, '
    '${result.issues.length} issues',
  );
}

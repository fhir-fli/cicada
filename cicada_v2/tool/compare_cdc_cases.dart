// Forecasts every CDC case over FHIR and over version 2 and writes each
// difference, one case per line, to <out.tsv> as it goes.
//
//   dart run tool/compare_cdc_cases.dart <out.tsv>
import 'dart:convert';
import 'dart:io';

import '../test/support/compare_forecasts.dart';

void main(List<String> args) {
  final out = File(args.single).openSync(mode: FileMode.write);
  final service = caseService();
  var n = 0;
  var differ = 0;
  for (final f in const [
    '../cicada/test/healthyTestCases.ndjson',
    '../cicada/test/conditionTestCases.ndjson',
  ]) {
    for (final line in File(f).readAsLinesSync()) {
      if (line.trim().isEmpty) continue;
      final c = compareCase(
        service,
        (jsonDecode(line) as Map).cast<String, Object?>(),
      );
      n++;
      if (!c.same) {
        differ++;
        final fOnly = c.fhir.where((l) => !c.v2.contains(l)).toList();
        final vOnly = c.v2.where((l) => !c.fhir.contains(l)).toList();
        final m = c.messages;
        out
          ..writeStringSync(
            '${c.id}\t${m.usesLocalCode}\t${m.usesLocalRule}'
            '\tFHIR only: ${fOnly.join(' || ')}'
            '\tv2 only: ${vOnly.join(' || ')}\n',
          )
          ..flushSync();
      }
    }
  }
  out.closeSync();
  stdout.writeln('$n cases, $differ differ');
}

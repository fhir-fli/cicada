// Writes CDC's cases as AIRA's connector can send them: birth date, sex and
// each dose's CVX and date. The connector carries nothing else (no
// conditions, no allergies), so a condition case arrives as its doses alone.
//
//   dart run tool/aira_cases.dart <out.ndjson>
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final out = File(args.single).openSync(mode: FileMode.write);
  var n = 0;
  var withOther = 0;
  for (final f in const [
    '../cicada/test/healthyTestCases.ndjson',
    '../cicada/test/conditionTestCases.ndjson',
  ]) {
    for (final line in File(f).readAsLinesSync()) {
      if (line.trim().isEmpty) continue;
      final params = [
        for (final p in (jsonDecode(line) as Map)['parameter'] as List)
          (p as Map).cast<String, Object?>(),
      ];
      final patient =
          (params.firstWhere((p) => p['name'] == 'patient')['resource']! as Map)
              .cast<String, Object?>();
      final doses = <Map<String, String>>[];
      var other = false;
      for (final p in params) {
        final r = p['resource'] as Map?;
        if (r == null || r['resourceType'] == 'Patient') continue;
        if (r['resourceType'] != 'Immunization') {
          other = true;
          continue;
        }
        final cvx = [
          for (final c in (r['vaccineCode']! as Map)['coding']! as List)
            if ((c as Map)['system'] == 'http://hl7.org/fhir/sid/cvx')
              c['code'] as String,
        ];
        doses.add({
          'cvx': cvx.single,
          'date': (r['occurrenceDateTime']! as String).substring(0, 10),
        });
      }
      if (other) withOther++;
      final record = {
        'id': patient['id'],
        'assessmentDate': params.firstWhere(
          (p) => p['name'] == 'assessmentDate',
        )['valueDate'],
        'birthDate': patient['birthDate'],
        'sex': patient['gender'],
        'doses': doses,
        'droppedOtherRecords': other,
      };
      out
        ..writeStringSync('${jsonEncode(record)}\n')
        ..flushSync();
      n++;
    }
  }
  out.closeSync();
  stdout.writeln('$n cases; $withOther had records the connector cannot send');
}

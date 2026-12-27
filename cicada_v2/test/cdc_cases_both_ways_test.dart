// Proof 1 of V2-PLAN.md ("Same answers both ways"): every CDC test case is
// sent through version 2 (VXU, then QBP Z44 with MSH-7 the case's assessment
// date) and through FHIR, and every evaluation and recommendation must be
// identical. How each record travels is in test/support/cdc_case_messages.dart.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'support/compare_forecasts.dart';
import 'support/z42_checks.dart';

List<Map<String, Object?>> _cases(String file) => [
  for (final line in File(file).readAsLinesSync())
    if (line.trim().isNotEmpty)
      (jsonDecode(line) as Map).cast<String, Object?>(),
];

void main() {
  final cases = [
    ..._cases('../cicada/test/healthyTestCases.ndjson'),
    ..._cases('../cicada/test/conditionTestCases.ndjson'),
  ];
  final service = caseService();
  var localCode = 0;
  var localRule = 0;
  var dropped = 0;

  test('all 1,425 cases are read', () {
    // 1,088 healthy and 337 condition cases (cicada/CLAUDE.md).
    expect(cases, hasLength(1425));
  });

  group('version 2 and FHIR give the same forecast', () {
    for (final c in cases) {
      final id =
          ((c['parameter']! as List).firstWhere(
                (p) => (p as Map)['name'] == 'patient',
              ) as Map)['resource']
              as Map;
      test('${id['id']}', () {
        final result = compareCase(service, c);
        if (result.messages.usesLocalCode) localCode++;
        if (result.messages.usesLocalRule) localRule++;
        if (result.messages.dropped.isNotEmpty) dropped++;
        expect(result.v2, result.fhir);
        // The reply the service sent is an RSP Z42, accepted.
        final reply = replySegments(result.z42);
        expect(reply.first, contains('|RSP^K11^RSP_K11|'));
        expect(reply.first, contains('|Z42^CDCPHINVS'));
        expect(reply[1], startsWith('MSA|AA|'));
        // And it keeps the guide's rules CDC's own example breaks
        // (test/cdc_z42_example_test.dart).
        expect(z42Defects(result.z42), isEmpty);
        // The reply itself is what the FHIR forecast gives: the service read
        // MSH-7 as the assessment date and wrote its own forecast.
        expect(result.z42Content, result.expectedZ42);
      });
    }
  });

  tearDownAll(() {
    // Reported, not asserted: a real sender would use SNOMED CT or CDC's
    // own codes where these cases send CDSi observation codes.
    stdout.writeln(
      'cases needing a local code (99CDSI): $localCode; needing a local '
      'rule (a procedure as a contraindication, or an allergy reaction '
      'paired by sub-ID): $localRule; carrying a record version 2 cannot '
      'send (an ordered procedure): $dropped',
    );
  });
}

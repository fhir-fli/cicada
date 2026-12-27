// Proof 4 of V2-PLAN.md: CDC's own RSP Z42 example (the guide's Appendix B,
// "Complete Example Of Evaluation And Forecasting"; fixture and transcription
// notes in test/fixtures/README.md) is read leniently, every field survives
// a round trip through the reader, and its defects are listed here as
// findings, not patched. Then our own Z42 for the same child is checked
// against the same rules (test/support/z42_checks.dart).
// HL7 text is joined with no space between pieces, which is the format.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// A segment's text is split across lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:io';

import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:test/test.dart';

import 'support/z42_checks.dart';

final String _example = File('test/fixtures/cdc_ig_1_5/rsp_z42_example.hl7')
    .readAsStringSync();

/// The segment written back from what the reader kept.
String _encode(V2Segment s) {
  final fields = <String>[];
  for (var i = 0; i < s.fields.length; i++) {
    final reps = s.fields[i];
    if (s.name == 'MSH' && i < 2) {
      fields.add(reps.single.parts.single);
      continue;
    }
    fields.add(
      reps
          .map((r) => r.parts.map((c) => c.replaceAll('\u0002', '&')).join('^'))
          .join('~'),
    );
  }
  // MSH-1 is the separator between the name and MSH-2.
  return s.name == 'MSH'
      ? 'MSH${fields[0]}${fields.skip(1).join('|')}'
      : '${s.name}|${fields.join('|')}';
}

void main() {
  test('every field of the example survives the reader', () {
    final message = V2Message.parse(_example);
    final lines = _example.split('\r');
    expect(message.segments, hasLength(lines.length));
    for (var i = 0; i < lines.length; i++) {
      expect(_encode(message.segments[i]), lines[i], reason: 'segment $i');
    }
  });

  test("the example's defects, each a finding", () {
    // V2-PLAN.md named four (RXA-3 day 51, OBX-14 of 9 digits, no set ID
    // 12, clashing sub-IDs); the checker, run on the whole message, finds
    // those and four more kinds: codes with a space (" Z44", "CVX ", "A ",
    // "NA "), RXA-9's coding system printed "NIP0001", OBX-14 of 9 digits
    // under three more dates, and the forecast's ORC-3 "197023" where IZ-45
    // requires 9999.
    expect(z42Defects(_example), [
      'QPD[4] code: component 1 is " Z44"',
      'RXA[7] code: RXA-21 is "A "',
      'RXA[7] RXA-9: code system "NIP0001", not NIP001',
      'OBX[8] code: component 3 is "CVX "',
      'OBX[9] OBX-14 date: "200900531" is not DTM',
      'OBX[10] OBX-14 date: "200900531" is not DTM',
      'RXA[13] RXA-9: code system "NIP0001", not NIP001',
      'OBX[15] code: component 3 is "CVX "',
      'OBX[16] OBX-14 date: "200900731" is not DTM',
      'RXA[20] RXA-3 date: "20091051132511" names no real day',
      'RXA[20] RXA-4 date: "20091051132511" names no real day',
      'RXA[20] RXA-9: code system "NIP0001", not NIP001',
      'OBX[22] code: component 3 is "CVX "',
      'OBX[23] OBX-14 date: "200900531" is not DTM',
      'OBX[23] sub-ID: 3 in the set opened with 1',
      'OBX[24] sub-ID: 3 in the set opened with 1',
      'OBX[25] IZ-20: set ID 13, expected 12',
      'OBX[25] sub-ID: 3 in the set opened with 1',
      'OBX[26] code: component 3 is "CVX "',
      'OBX[27] OBX-14 date: "200901031" is not DTM',
      'OBX[27] sub-ID: 2 in the set opened with 4',
      'OBX[30] code: component 3 is "CVX "',
      'RXA[35] code: RXA-20 is "NA "',
      'RXA[35] IZ-45: RXA-20 NA with ORC-3.1 "197023"',
      'OBX[36] code: component 3 is "CVX "',
    ]);
  });

  test('our Z42 for the same child has none of them', () {
    final service = V2Service();
    const msh = r'MSH|^~\&|MYEHR|DCS|CICADA|CICADA|20091031||';
    const pid = 'PID|1||123456^^^MYEHR^MR||Child^Bobbie^Q^^^^L||20090214|M';
    final vxu = [
      '${msh}VXU^V04^VXU_V04|v1|P|2.5.1|||ER|AL|||||Z22^CDCPHINVS',
      pid,
      'ORC|RE||197023^DCS',
      'RXA|0|1|20090415|20090415|31^Hep B Peds NOS^CVX|999|||'
          '01^historical record^NIP001|||||||||||CP|A',
      'ORC|RE||197027^DCS',
      'RXA|0|1|20090731|20090731|48^HIB PRP-T^CVX|0.5|mL^^UCUM||'
          '00^new immunization record^NIP001||||||33k2a||'
          'PMC^sanofi^MVX|||CP|A',
      'RXR|C28161^IM^NCIT',
      'ORC|RE||197028^DCS',
      'RXA|0|1|20091005|20091005|110^DTAP-Hep B-IPV^CVX|0.5|mL^^UCUM||'
          '00^new immunization record^NIP001||||||xy3939||SKB^GSK^MVX|||CP|A',
      'RXR|C28161^IM^NCIT',
    ].join('\r');
    expect(service.handle(vxu), contains('MSA|AA|v1'));
    final rsp = service.handle(
      [
        '${msh}QBP^Q11^QBP_Q11|q1|P|2.5.1|||ER|AL|||||Z44^CDCPHINVS',
        'QPD|Z44^Request Evaluated History and Forecast^CDCPHINVS|37374859|'
            '123456^^^MYEHR^MR|Child^Bobbie^Q^^^^L||20090214|M',
        'RCP|I|1^RD&records&HL70126',
      ].join('\r'),
    );
    expect(rsp, contains('Z42^CDCPHINVS'));
    expect(z42Defects(rsp), isEmpty);
  });
}

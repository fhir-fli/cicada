// The replies: ACK (Profile Z23), RSP Z33 and RSP Z42, from CDC's HL7 Version
// 2.5.1 Implementation Guide for Immunization Messaging, Release 1.5 (2018
// update). Expected values come from the guide's tables, conformance
// statements and Appendix B examples, never from what the code writes. Where
// an Appendix B example disagrees with the guide's own field definitions, the
// test follows the definition and says so.
// HL7 text is joined with no space between pieces, which is the format.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:cicada_v2/src/outbound/ack.dart';
import 'package:cicada_v2/src/outbound/rsp.dart';
import 'package:cicada_v2/src/outbound/v2_text.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2026, 12, 25, 15, 30, 5);
const _sender = ReplySender(facility: 'CICADA', organization: 'CICADA');

/// Field [n] of segment [line] (MSH-n counts MSH-1 as the separator).
String _f(String line, int n) {
  final parts = line.split('|');
  final i = line.startsWith('MSH|') ? n - 1 : n;
  return i < parts.length ? parts[i] : '';
}

List<String> _segs(String message) => message.split('\r');

/// Appendix B's Z34 query ("The following is an example query using the
/// QBP^Q11 Z34 query profile"), joined where the guide wraps it, with MSH-3/4
/// and MSH-22 filled so the swap can be seen.
const _qbp =
    r'MSH|^~\&|MYEHR|DCS|||201405150010-0500||QBP^Q11^QBP_Q11|793543|P|'
    '2.5.1|||ER|AL|||||Z34^CDCPHINVS|DCS\r'
    'QPD|Z34^Request Immunization History^CDCPHINVS|37374859|'
    '123456^^^MYEHR^MR|Child^Bobbie^Q^^^^L|Que^Suzy^^^^^M|20050512|M|'
    '10 East Main St^^Myfaircity^GA^^^L\r'
    'RCP|I|5^RD&records&HL70126';

void main() {
  final vxu = V2Inbound.parse(
    File('test/fixtures/cdc_ig_1_5/vxu_example.hl7').readAsStringSync(),
  );
  final qbp = V2Inbound.parse(_qbp);
  // The same query as Z44: QPD-1 "Z44^Request Evaluated History and
  // Forecast^CDCPHINVS" (IZ-68), MSH-21 Z44^CDCPHINVS (IZ-64).
  final qbp44 = V2Inbound.parse(
    _qbp
        .replaceFirst('Z34^CDCPHINVS', 'Z44^CDCPHINVS')
        .replaceFirst(
          'Z34^Request Immunization History^CDCPHINVS',
          'Z44^Request Evaluated History and Forecast^CDCPHINVS',
        ),
  );

  group('MSH of every reply', () {
    final msh = _segs(
      buildAck(
        vxu,
        code: AckCode.aa,
        sender: _sender,
        now: _now,
        controlId: 'c1',
      ),
    ).first;
    test(
      'separators, version, acknowledgement types (IZ-12, 13, 15, 52, 53)',
      () {
        expect(msh.startsWith(r'MSH|^~\&|'), isTrue);
        expect(_f(msh, 12), '2.5.1');
        expect(_f(msh, 15), 'NE');
        expect(_f(msh, 16), 'NE');
      },
    );
    test('TS_Z to the second with a zone (Table 10-5, MSH-7)', () {
      expect(_f(msh, 7), '20261225153005+0000');
    });
    test("receiving application and facility are the sender's MSH-3/4", () {
      expect(_f(msh, 5), vxu.msh(3));
      expect(_f(msh, 6), vxu.msh(4));
      expect(_f(msh, 3), 'CICADA');
    });
    test("MSH-22 is us, MSH-23 the sender's MSH-22 (Table 6-4)", () {
      final r = _segs(
        buildRspZ33(qbp, sender: _sender, now: _now, controlId: 'c2'),
      ).first;
      expect(_f(r, 22), 'CICADA');
      expect(_f(r, 23), 'DCS');
    });
  });

  group('ACK, Profile Z23', () {
    test('accept: ACK^V04^ACK, Z23, MSA-2 echoes MSH-10 (IZ-51, IZ-54)', () {
      final s = _segs(
        buildAck(
          vxu,
          code: AckCode.aa,
          sender: _sender,
          now: _now,
          controlId: 'c1',
        ),
      );
      expect(_f(s[0], 9), 'ACK^V04^ACK');
      expect(_f(s[0], 21), 'Z23^CDCPHINVS');
      expect(s[1], 'MSA|AA|${vxu.controlId}');
      expect(s, hasLength(2));
    });

    test("ERR reproduces the guide's example (Table 6-2, ERR-8)", () {
      // "ERR||PID^1^3|101^Required field missing^HL70357^^^|E||||Patient Id is
      // required, Message rejected"; trailing empty components dropped.
      final s = _segs(
        buildAck(
          vxu,
          code: AckCode.ae,
          errors: const [
            V2Error(
              location: ['PID', '1', '3'],
              hl7Code: 101,
              severity: ErrSeverity.error,
              userMessage: 'Patient Id is required, Message rejected',
            ),
          ],
          sender: _sender,
          now: _now,
          controlId: 'c1',
        ),
      );
      expect(s[1], 'MSA|AE|${vxu.controlId}');
      expect(
        s[2],
        'ERR||PID^1^3|101^Required field missing^HL70357|E||||'
        'Patient Id is required, Message rejected',
      );
    });

    test('one ERR per error (Table 6-1 [{ERR}])', () {
      final s = _segs(
        buildAck(
          vxu,
          code: AckCode.ae,
          errors: const [
            V2Error(
              hl7Code: 102,
              severity: ErrSeverity.warning,
              applicationCode: 2,
            ),
            V2Error(
              hl7Code: 103,
              severity: ErrSeverity.warning,
              applicationCode: 5,
            ),
          ],
          sender: _sender,
          now: _now,
          controlId: 'c1',
        ),
      );
      expect(s.where((l) => l.startsWith('ERR|')), hasLength(2));
      expect(_f(s[2], 5), '2^Invalid Date^HL70533');
    });

    test(
      'a QBP or unknown message is acknowledged ACK^Q11^ACK (Appendix B)',
      () {
        final unknown = V2Inbound.parse(
          r'MSH|^~\&|A|B|||20261225||ADT^A01^ADT_A01|9|P|2.5.1',
        );
        final s = _segs(
          buildAck(
            unknown,
            code: AckCode.ar,
            errors: const [V2Error(hl7Code: 200, severity: ErrSeverity.error)],
            sender: _sender,
            now: _now,
            controlId: 'c3',
          ),
        );
        expect(_f(s[0], 9), 'ACK^Q11^ACK');
        expect(s[1], 'MSA|AR|9');
        expect(_f(s[2], 3), '200^Unsupported message type^HL70357');
      },
    );

    test('ERR-3 0 takes ERR-4 I (Table 6-2)', () {
      expect(
        () => const V2Error(
          hl7Code: 0,
          severity: ErrSeverity.warning,
        ).toSegment(),
        throwsArgumentError,
      );
    });

    test('an AA cannot carry an error', () {
      expect(
        () => buildAck(
          vxu,
          code: AckCode.aa,
          errors: const [V2Error(hl7Code: 101, severity: ErrSeverity.error)],
          sender: _sender,
          now: _now,
          controlId: 'c1',
        ),
        throwsArgumentError,
      );
    });
  });

  group('RSP Z33', () {
    test('no match: AA, QAK NF, QPD echoed (Appendix B example)', () {
      final s = _segs(
        buildRspZ33(qbp, sender: _sender, now: _now, controlId: '7731029'),
      );
      expect(_f(s[0], 9), 'RSP^K11^RSP_K11');
      expect(_f(s[0], 21), 'Z33^CDCPHINVS');
      expect(s[1], 'MSA|AA|793543');
      // The example's QAK-3 reads "Z34^request Immunization
      // history^CDCPHINVS"; QAK-3 "shall mirror the QPD-1", so QPD-1 it is.
      expect(
        s[2],
        'QAK|37374859|NF|Z34^Request Immunization History^CDCPHINVS',
      );
      expect(s[3], qbp.segment('QPD'));
      expect(s, hasLength(4));
    });

    test('a query error: AE, ERR, QAK AE '
        '(Appendix B "Content or Format Error")', () {
      // The guide's query has no QPD-2. Its reply prints MSA-2 as the
      // reply's own control ID; MSA-2 "echoes the message control id sent
      // in MSH-10 by the initiating system", so 793543.
      final bad = V2Inbound.parse(
        r'MSH|^~\&||SendingOrg||ReceivingOrg|20091130000-0500||QBP^Q11^QBP_Q11|'
        '793543|P|2.5.1|||ER|AL|||||Z34^CDCPHINVS|SendingOrg|ReceivingOrg\r'
        'QPD|Z34^Request Immunization History^CDCPHINVS||123456^^^MYEHR^MR|'
        'Child^Bobbie^Q^^^^L|Que^Suzy^^^^^M|20050512|M|'
        '10 East Main St^^Myfaircity^GA^^^L',
      );
      final s = _segs(
        buildRspZ33(
          bad,
          error: const V2Error(
            location: ['QPD', '1', '2'],
            hl7Code: 101,
            severity: ErrSeverity.error,
          ),
          sender: _sender,
          now: _now,
          controlId: '7731029',
        ),
      );
      expect(s[1], 'MSA|AE|793543');
      expect(s[2], 'ERR||QPD^1^2|101^Required field missing^HL70357|E');
      expect(s[3], 'QAK||AE|Z34^Request Immunization History^CDCPHINVS');
      expect(_f(s[0], 23), 'SendingOrg');
    });
  });

  group('RSP Z42', () {
    // A child born 2026-01-01: hepatitis B at birth, DTaP-HepB-IPV at two
    // months, assessed 2026-05-01. The ORC/RXA are what a VXU would carry.
    Map<String, dynamic> imm(String id, String cvx, String date) => {
      'name': 'immunization',
      'resource': {
        'resourceType': 'Immunization',
        'id': id,
        'status': 'completed',
        'vaccineCode': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
          ],
        },
        'patient': {'reference': 'Patient/1'},
        'occurrenceDateTime': date,
      },
    };
    final response = forecastFromParameters(
      Parameters.fromJson({
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-05-01'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '2026-01-01',
              'gender': 'female',
            },
          },
          imm('imm-1', '08', '2026-01-01'),
          imm('imm-2', '110', '2026-03-01'),
        ],
      }),
    );
    const history = [
      HistoryDose(
        immunizationId: 'imm-1',
        orc: 'ORC|RE||1001^DCS',
        rxa:
            'RXA|0|1|20260101||08^Hep B Peds^CVX|999|||'
            '01^historical record^NIP001',
      ),
      HistoryDose(
        immunizationId: 'imm-2',
        orc: 'ORC|RE||1002^DCS',
        rxa:
            'RXA|0|1|20260301||110^DTaP-Hep B-IPV^CVX|0.5|mL^^UCUM||'
            '00^new immunization record^NIP001||||||xy3939||SKB^GSK^MVX|||CP|A',
        rxr: 'RXR|C28161^IM^NCIT',
      ),
    ];
    const pid = 'PID|7|x|123456^^^MYEHR^MR|y|Child^Bobbie^Q^^^^L||20260101|F';
    final text = buildRspZ42(
      qbp44,
      pid: pid,
      history: history,
      response: response,
      assessmentDate: DateTime(2026, 5),
      sender: _sender,
      now: _now,
      controlId: 'c9',
    );
    final s = _segs(text);
    final obx = s.where((l) => l.startsWith('OBX|')).toList();

    test('header and order: MSH, MSA, QAK, QPD, PID (Table 12-1)', () {
      expect(_f(s[0], 9), 'RSP^K11^RSP_K11');
      expect(_f(s[0], 21), 'Z42^CDCPHINVS');
      expect(s[1], 'MSA|AA|793543');
      expect(
        s[2],
        'QAK|37374859|OK|Z44^Request Evaluated History and Forecast^CDCPHINVS',
      );
      expect(s[3], qbp44.segment('QPD'));
      expect(s[4].startsWith('PID|'), isTrue);
    });

    test('PID-1 is 1 and unsupported fields are empty (IZ-46, Table 12-6)', () {
      expect(_f(s[4], 1), '1');
      expect(_f(s[4], 2), '');
      expect(_f(s[4], 4), '');
      expect(_f(s[4], 3), '123456^^^MYEHR^MR');
      expect(_f(s[4], 5), 'Child^Bobbie^Q^^^^L');
    });

    test('each history dose is its ORC, RXA, RXR as received, then OBX', () {
      // RXA-21 (action code A) is cleared: "Clear RXA-21 on the others"
      // (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md, 9).
      final i = s.indexOf(history[1].orc);
      expect(i, greaterThan(4));
      expect(s[i + 1], history[1].rxa.substring(0, history[1].rxa.length - 2));
      expect(s[i + 2], history[1].rxr);
      expect(s[i + 3].startsWith('OBX|'), isTrue);
    });

    test('OBX-1 counts through the message, OBX-11 F (IZ-20, IZ-22)', () {
      for (var k = 0; k < obx.length; k++) {
        expect(_f(obx[k], 1), '${k + 1}');
        expect(_f(obx[k], 11), 'F');
      }
    });

    test('every set names its vaccine group and the ACIP schedule', () {
      // Group by order group and sub-ID.
      final sets = <String, List<String>>{};
      var order = 0;
      for (final l in s) {
        if (l.startsWith('ORC|')) order++;
        if (l.startsWith('OBX|')) {
          sets.putIfAbsent('$order/${_f(l, 4)}', () => []).add(l);
        }
      }
      expect(sets, isNotEmpty);
      for (final set in sets.values) {
        final ids = set.map((l) => _f(l, 3).split('^').first).toList();
        expect(ids, contains('30956-7'), reason: set.join('\n'));
        expect(ids, contains('59779-9'), reason: set.join('\n'));
        final schedule = set.firstWhere((l) => _f(l, 3).startsWith('59779-9'));
        expect(_f(schedule, 5), 'VXC16^ACIP^CDCPHINVS');
      }
    });

    test('the combination dose is evaluated per vaccine group', () {
      final i = s.indexOf(history[1].orc);
      final next = s.indexWhere((l) => l.startsWith('ORC|'), i + 1);
      final mine = s.sublist(i, next == -1 ? s.length : next);
      final groups = mine
          .where((l) => l.startsWith('OBX|') && _f(l, 3).startsWith('30956-7'))
          .map((l) => _f(l, 5).split('^').first)
          .toSet();
      // CVX 110 is DTaP, hepatitis B and polio: groups 107, 45 and 89.
      expect(groups, containsAll(<String>['107', '45', '89']));
    });

    test('a valid dose reports Y and its dose number (Appendix B)', () {
      final i = s.indexOf(history[0].orc);
      final mine = s.sublist(i, s.indexOf(history[1].orc));
      final validity = mine.firstWhere((l) => _f(l, 3).startsWith('59781-5'));
      expect(_f(validity, 2), 'ID');
      expect(_f(validity, 5), 'Y');
      final number = mine.firstWhere((l) => _f(l, 3).startsWith('30973-2'));
      expect(_f(number, 5), '1');
    });

    test('one forecast ORC/RXA: 998, 999, NA, ORC-3 9999 (IZ-45, IZ-49)', () {
      final rxa998 = s.where((l) => _f(l, 5).startsWith('998^')).toList();
      expect(rxa998, hasLength(1));
      final i = s.indexOf(rxa998.single);
      expect(s[i - 1], 'ORC|RE||9999');
      expect(_f(rxa998.single, 6), '999');
      expect(_f(rxa998.single, 20), 'NA');
      expect(_f(rxa998.single, 3), '20260501');
    });

    test('forecast sets carry dates and a LOINC series status', () {
      final i = s.indexOf('ORC|RE||9999');
      final forecast = s.sublist(i + 2);
      final status = forecast
          .where((l) => _f(l, 3).startsWith('59783-1'))
          .toList();
      expect(status, isNotEmpty);
      for (final l in status) {
        expect(_f(l, 5), matches(RegExp(r'^LA\d+-\d\^[^^]+\^LN$')));
      }
      final due = forecast.where((l) => _f(l, 3).startsWith('30980-7'));
      for (final l in due) {
        expect(_f(l, 2), 'DT');
        expect(_f(l, 5), matches(RegExp(r'^\d{8}$')));
      }
    });

    test('NM observations carry OBX-6 NA^^HL70353 (Table 12-3)', () {
      final nm = obx.where((l) => _f(l, 2) == 'NM').toList();
      expect(nm, isNotEmpty);
      for (final l in nm) {
        expect(_f(l, 6), 'NA^^HL70353', reason: l);
      }
    });

    test('reason codes use the 3-character local names (OpenEvidence '
        '2026-12-25, 6)', () {
      final systems = obx
          .where((l) => _f(l, 3).startsWith('30982-3'))
          .map((l) => _f(l, 5).split('^').last)
          .toSet();
      expect(systems, isNotEmpty);
      expect(systems.difference({'99IMD', '99CIC'}), isEmpty);
    });

    test('the DTaP group, answered by three series, still gets its next '
        'dose number (OpenEvidence 2026-12-25, 11)', () {
      // The engine sends this group with no series and "Recurring" in its
      // doses-remaining extension; its three series are at dose 2 of 11.
      final forecast = s.sublist(s.indexOf('ORC|RE||9999'));
      final sub = _f(
        forecast.firstWhere(
          (l) => _f(l, 3).startsWith('30956-7') && _f(l, 5).startsWith('107^'),
        ),
        4,
      );
      expect(
        forecast
            .where((l) => _f(l, 4) == sub && _f(l, 3).startsWith('30973-2'))
            .map((l) => _f(l, 5))
            .toList(),
        ['2'],
      );
    });

    test('59782-3 is left out: CDSi counts boosters (Appendix B)', () {
      expect(obx.where((l) => _f(l, 3).startsWith('59782-3')), isEmpty);
    });

    test('the reply parses back', () {
      final m = V2Message.parse(text);
      expect(m.segments.first.name, 'MSH');
      expect(m.segments.where((x) => x.name == 'OBX'), hasLength(obx.length));
    });
  });

  group('RSP Z42 from a hand-built response', () {
    // Responses written by hand, to reach cases a short history does not:
    // antigens of one group that disagree, and the outcome notes.
    Map<String, dynamic> eval(String antigen, String status, String series) => {
      'name': 'evaluation',
      'resource': {
        'resourceType': 'ImmunizationEvaluation',
        'status': 'completed',
        'patient': {'reference': 'Patient/1'},
        'targetDisease': {'text': antigen},
        'immunizationEvent': {'reference': 'Immunization/d1'},
        'doseStatus': {
          'coding': [
            {
              'system': 'http://terminology.hl7.org/CodeSystem/immunization-evaluation-dose-status',
              'code': status,
            },
          ],
        },
        'series': series,
      },
    };
    Map<String, dynamic> issue(String code, String text, [String? where]) => {
      'severity': 'warning',
      'code': 'informational',
      'details': {
        'coding': [
          {
            'system':
                'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/clinical-check',
            'code': code,
          },
        ],
        'text': text,
      },
      if (where != null) 'expression': [where],
    };
    final response = Parameters.fromJson({
      'resourceType': 'Parameters',
      'parameter': [
        eval('Diphtheria', 'valid', 'Diphtheria 5-dose series'),
        eval('Tetanus', 'valid', 'Tetanus 5-dose series'),
        eval('Pertussis', 'notvalid', 'Pertussis 5-dose series'),
        {
          'name': 'recommendation',
          'resource': {
            'resourceType': 'ImmunizationRecommendation',
            'patient': {'reference': 'Patient/1'},
            'date': '2026-10-10',
            'recommendation': [
              {
                'targetDisease': {'text': 'RSV'},
                'vaccineCode': [
                  {
                    'coding': [
                      {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '304'},
                    ],
                  },
                ],
                'forecastStatus': {'text': 'Not Complete'},
              },
            ],
          },
        },
        {
          'name': 'outcome',
          'resource': {
            'resourceType': 'OperationOutcome',
            'issue': [
              issue(
                'recalled-dose-not-counted',
                'Dose note.',
                'Immunization/d1',
              ),
              issue('confirm-gestational-age', 'Confirm gestational age.'),
              issue('allergy-to-verify', 'Verify the allergy.'),
              // The engine's FHIRPath form, and a line break in the text.
              issue(
                'recalled-dose-not-counted',
                'Recalled MMR\nnot counted.',
                "Parameters.parameter.where(name='immunization').resource"
                    ".ofType(Immunization).where(id='r1')",
              ),
            ],
          },
        },
      ],
    });
    final s = _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||19900101|F',
        history: const [
          HistoryDose(
            immunizationId: 'd1',
            orc: 'ORC|RE||1^A',
            rxa: 'RXA|0|1|20261001||20^DTaP^CVX|0.5|mL^^UCUM',
          ),
          HistoryDose(
            immunizationId: 'r1',
            orc: 'ORC|RE||2^A',
            rxa: 'RXA|0|1|20250101||03^MMR^CVX|999',
          ),
        ],
        response: response,
        assessmentDate: DateTime(2026, 10, 10),
        sender: _sender,
        now: _now,
        controlId: 'c',
      ),
    );
    List<String> obxOf(String loinc) => s
        .where((l) => l.startsWith('OBX|') && _f(l, 3).startsWith(loinc))
        .toList();

    test('antigens of one group that disagree are reported apart', () {
      // D and T valid, P not: two sets in group 107, the disagreeing antigen
      // named by its series, so no antigen's answer is lost.
      final validity = obxOf('59781-5').map((l) => _f(l, 5)).toList();
      expect(validity, containsAll(<String>['Y', 'N']));
      final series = obxOf('59780-7').map((l) => _f(l, 5)).toList();
      expect(series, contains('^Pertussis 5-dose series'));
    });

    test('a note about a dose goes with that dose as 30982-3', () {
      final i = s.indexOf('ORC|RE||1^A');
      final j = s.indexOf('ORC|RE||9999');
      final notes = s
          .sublist(i, j)
          .where((l) => _f(l, 3).startsWith('30982-3'));
      // CE, the note's code, the sentence, 99CIC (OpenEvidence 2026-12-25, 7).
      expect(notes.map((l) => _f(l, 2)).toSet(), {'CE'});
      expect(
        notes.map((l) => _f(l, 5)),
        contains('recalled-dose-not-counted^Dose note.^99CIC'),
      );
    });

    test('a pregnancy-dating note goes with the RSV recommendation', () {
      final j = s.indexOf('ORC|RE||9999');
      final notes = s.sublist(j).where((l) => _f(l, 3).startsWith('30982-3'));
      expect(
        notes.map((l) => _f(l, 5)),
        contains('confirm-gestational-age^Confirm gestational age.^99CIC'),
      );
    });

    test('a note about neither goes in the one ERR, as information', () {
      final err = s.where((l) => l.startsWith('ERR|')).toList();
      expect(err, hasLength(1));
      expect(_f(err.single, 3), '0^Message accepted^HL70357');
      expect(_f(err.single, 4), 'I');
      expect(_f(err.single, 8), 'Verify the allergy.');
      expect(s.indexOf(err.single), 2);
    });

    test(
      'a FHIRPath note finds its dose; the set names group and schedule',
      () {
        // A dose with a note and no evaluation keeps its ORC/RXA, and its set
        // still carries 30956-7 and 59779-9 ("Schedule is a required element",
        // Appendix B). CVX 03 MMR is vaccine group 03.
        final i = s.indexOf('ORC|RE||2^A');
        expect(i, greaterThan(0));
        final set = s.sublist(i + 2, s.indexOf('ORC|RE||9999'));
        expect(set.map((l) => _f(l, 3).split('^').first).toList(), [
          '30956-7',
          '59779-9',
          '30982-3',
        ]);
        expect(_f(set.first, 5), startsWith('03^'));
        // A line break would end the segment; it becomes a space.
        expect(
          _f(set.last, 5),
          'recalled-dose-not-counted^Recalled MMR not counted.^99CIC',
        );
        expect(s.where((l) => l.startsWith('not counted')), isEmpty);
      },
    );
  });

  group('RSP Z42, a dose dated before birth', () {
    // The engine flags it with a FHIRPath naming the dose; the dose must stay
    // in the history with its note (Table 0533 code 1, "Before birth
    // immunization date"), not fall into the ERR.
    final response = forecastFromParameters(
      Parameters.fromJson({
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-05-01'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '2026-01-01',
              'gender': 'female',
            },
          },
          {
            'name': 'immunization',
            'resource': {
              'resourceType': 'Immunization',
              'id': 'b1',
              'status': 'completed',
              'vaccineCode': {
                'coding': [
                  {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '08'},
                ],
              },
              'patient': {'reference': 'Patient/1'},
              'occurrenceDateTime': '2025-12-01',
            },
          },
        ],
      }),
    );
    final s = _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||20260101|F',
        history: const [
          HistoryDose(
            immunizationId: 'b1',
            orc: 'ORC|RE||9^A',
            rxa: 'RXA|0|1|20251201||08^Hep B Peds^CVX|999',
          ),
        ],
        response: response,
        assessmentDate: DateTime(2026, 5),
        sender: _sender,
        now: _now,
        controlId: 'c',
      ),
    );
    test('the dose keeps its ORC/RXA and its note', () {
      final i = s.indexOf('ORC|RE||9^A');
      expect(i, greaterThan(0));
      final mine = s.sublist(i, s.indexOf('ORC|RE||9999'));
      expect(mine.where((l) => _f(l, 3).startsWith('30982-3')), isNotEmpty);
      expect(mine.where((l) => _f(l, 3).startsWith('30956-7')), isNotEmpty);
      expect(mine.where((l) => _f(l, 3).startsWith('59779-9')), isNotEmpty);
    });
    test('it is marked not valid (OpenEvidence 2026-12-25, 8)', () {
      final i = s.indexOf('ORC|RE||9^A');
      final mine = s.sublist(i, s.indexOf('ORC|RE||9999'));
      expect(
        mine
            .where((l) => _f(l, 3).startsWith('59781-5'))
            .map((l) => _f(l, 5))
            .toList(),
        ['N'],
      );
    });
  });

  group('OpenEvidence 2026-12-25 ruling (v2-reply-2026-12-25.md)', () {
    const thoStatus =
        'http://terminology.hl7.org/CodeSystem/immunization-evaluation-dose-status';
    Map<String, dynamic> eval(
      String dose,
      String antigen,
      String status, {
      String? series,
      int? doseNumber,
      int? seriesDoses,
      bool extraneous = false,
      List<(String, String)> reasons = const [],
    }) => {
      'name': 'evaluation',
      'resource': {
        'resourceType': 'ImmunizationEvaluation',
        'status': 'completed',
        'patient': {'reference': 'Patient/1'},
        'targetDisease': {'text': antigen},
        'immunizationEvent': {'reference': 'Immunization/$dose'},
        'doseStatus': {
          'coding': [
            {'system': thoStatus, 'code': status},
            if (extraneous)
              {
                'system':
                    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/EvalStatus',
                'code': 'extraneous',
              },
          ],
        },
        if (reasons.isNotEmpty)
          'doseStatusReason': [
            for (final (code, display) in reasons)
              {
                'coding': [
                  {
                    'system':
                        'http://hl7.org/fhir/us/immds/CodeSystem/StatusReason',
                    'code': code,
                    'display': display,
                  },
                ],
              },
          ],
        'series': ?series,
        'doseNumberPositiveInt': ?doseNumber,
        'seriesDosesPositiveInt': ?seriesDoses,
      },
    };
    Map<String, dynamic> rec(
      String cvx, {
      String? series,
      String? doseNumber,
      bool recurringExt = false,
      List<String> detailSeries = const [],
    }) => {
      'targetDisease': {'text': 'x'},
      'vaccineCode': [
        {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
          ],
        },
      ],
      'forecastStatus': {'text': 'Not Complete'},
      'series': ?series,
      'doseNumberString': ?doseNumber,
      'extension': [
        if (recurringExt)
          {
            'url': 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/doses-remaining-ext',
            'valueString': 'Recurring',
          },
        // The engine's per-series detail (immds_response.dart
        // _seriesDetailExt), one per contributing series, as it writes them
        // for a DTaP forecast.
        for (final name in detailSeries)
          {
            'url': 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/series-detail-ext',
            'extension': [
              {'url': 'seriesName', 'valueString': name},
            ],
          },
      ],
    };
    const dtapSeries = [
      'Diphtheria standard series',
      'Pertussis standard series',
      'Tetanus standard series',
    ];
    final response = Parameters.fromJson({
      'resourceType': 'Parameters',
      'parameter': [
        // d1: the antigens disagree, given out of CDSi's order.
        eval('d1', 'Tetanus', 'valid', series: 'Tetanus standard series'),
        eval(
          'd1',
          'Pertussis',
          'notvalid',
          series: 'Pertussis standard series',
          reasons: [('tooyoung', 'Too Young')],
        ),
        eval('d1', 'Diphtheria', 'valid', series: 'Diphtheria standard series'),
        // d2: same answer, different number of doses.
        eval('d2', 'Diphtheria', 'valid', doseNumber: 1, seriesDoses: 5),
        eval('d2', 'Tetanus', 'valid', doseNumber: 1, seriesDoses: 6),
        // d3: extraneous.
        eval('d3', 'HepB', 'notvalid', doseNumber: 4, extraneous: true),
        // d4: deleted by the VXU.
        eval('d4', 'HepB', 'valid', doseNumber: 1),
        {
          'name': 'outcome',
          'resource': {
            'resourceType': 'OperationOutcome',
            'issue': [
              {
                'severity': 'warning',
                'code': 'informational',
                'details': {'text': 'Deleted dose note.'},
                'expression': ['Immunization/d4'],
              },
            ],
          },
        },
        {
          'name': 'recommendation',
          'resource': {
            'resourceType': 'ImmunizationRecommendation',
            'patient': {'reference': 'Patient/1'},
            'date': '2026-10-10',
            'recommendation': [
              rec('09', series: 'Tetanus standard series', doseNumber: '11'),
              rec('88', series: 'Influenza standard series', doseNumber: '1'),
              rec('213', doseNumber: '3', recurringExt: true),
              rec('141', series: 'Influenza standard series', doseNumber: '2'),
              rec('115', doseNumber: '12', detailSeries: dtapSeries),
              rec('107', doseNumber: '1', detailSeries: dtapSeries),
            ],
          },
        },
      ],
    });
    final s = _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||19900101|F',
        history: const [
          HistoryDose(
            immunizationId: 'd1',
            orc: 'ORC|RE||1^A',
            rxa: 'RXA|0|1|20261001||20^DTaP^CVX|0.5|mL^^UCUM',
          ),
          HistoryDose(
            immunizationId: 'd2',
            orc: 'ORC|RE||2^A',
            rxa: 'RXA|0|1|20261002||09^Td^CVX|0.5|mL^^UCUM',
          ),
          HistoryDose(
            immunizationId: 'd3',
            orc: 'ORC|RE||3^A',
            rxa: 'RXA|0|1|20261003||08^Hep B^CVX|0.5|mL^^UCUM',
          ),
          HistoryDose(
            immunizationId: 'd4',
            orc: 'ORC|RE||4^A',
            rxa: 'RXA|0|1|20261004||08^Hep B^CVX|0.5|mL^^UCUM|||||||||||||CP|D',
          ),
        ],
        response: response,
        assessmentDate: DateTime(2026, 10, 10),
        sender: _sender,
        now: _now,
        controlId: 'c',
        warning: processingIdProblem(
          V2Inbound.parse(_qbp.replaceFirst('|793543|P|', '|793543||')),
        ),
      ),
    );
    List<String> block(String orc) {
      final i = s.indexOf(orc);
      final j = s.indexWhere((l) => l.startsWith('ORC|'), i + 1);
      return s.sublist(i, j < 0 ? s.length : j);
    }

    List<String> obx(List<String> lines, String loinc) => lines
        .where((l) => l.startsWith('OBX|') && _f(l, 3).startsWith(loinc))
        .toList();

    test(
      "2: split antigens come in CDSi's order, each named in its reason",
      () {
        final d1 = block('ORC|RE||1^A');
        expect(obx(d1, '59780-7').map((l) => _f(l, 5)).toList(), [
          '^Diphtheria standard series',
          '^Pertussis standard series',
          '^Tetanus standard series',
        ]);
        expect(obx(d1, '30982-3').map((l) => _f(l, 5)).toList(), [
          'tooyoung^Pertussis: Too Young^99IMD',
        ]);
      },
    );

    test('2: a different number of doses does not split a group', () {
      final d2 = block('ORC|RE||2^A');
      expect(obx(d2, '59781-5'), hasLength(1));
      expect(obx(d2, '59780-7'), isEmpty);
    });

    test('4: an extraneous dose is N, says do not repeat, has no number', () {
      final d3 = block('ORC|RE||3^A');
      expect(obx(d3, '59781-5').map((l) => _f(l, 5)).toList(), ['N']);
      expect(obx(d3, '30982-3').map((l) => _f(l, 5)).toList(), [
        'extraneous^Extra dose, not needed; do not repeat^99CIC',
      ]);
      expect(obx(d3, '30973-2'), isEmpty);
    });

    test('9: a dose the VXU deleted (RXA-21 D) is not echoed', () {
      expect(s.indexOf('ORC|RE||4^A'), -1);
      // Its note goes with it, not into ERR.
      expect(s.where((l) => l.contains('Deleted dose note')), isEmpty);
      expect(s.where((l) => l.startsWith('RXA|') && l.endsWith('|D')), isEmpty);
    });

    test('11: no next-dose number at or past a recurring dose', () {
      final forecast = block('ORC|RE||9999');
      final numbered = obx(
        forecast,
        '30973-2',
      ).map((l) => '${_f(l, 4)}=${_f(l, 5)}').toList();
      // Sub-ID 1: Tetanus dose 11, the recurring booster. 2: influenza dose 1,
      // before its recurring dose 2. 3: no series named; "Recurring" in the
      // doses-remaining extension says only that the series ends in a
      // recurring dose, so the number is sent. 4: influenza dose 2. 5: the
      // DTaP group's three series at dose 12. 6: the same at dose 1.
      expect(numbered, ['2=1', '3=3', '6=1']);
    });

    test('12: Z42 (MSA AA) refuses an error ERR (Table 0008)', () {
      expect(
        () => buildRspZ42(
          qbp,
          pid: 'PID|1',
          history: const [],
          response: const Parameters(),
          assessmentDate: DateTime(2026, 10, 10),
          sender: _sender,
          now: _now,
          controlId: 'c',
          warning: processingIdProblem(
            V2Inbound.parse(_qbp.replaceFirst('|793543|P|', '|793543|X|')),
          ),
        ),
        throwsArgumentError,
      );
    });

    test('12: a missing MSH-11 is reported in the one ERR as 101', () {
      final err = s.where((l) => l.startsWith('ERR|')).toList();
      expect(err, hasLength(1));
      expect(s.indexOf(err.single), 2);
      expect(_f(err.single, 2), 'MSH^1^11');
      expect(_f(err.single, 3), '101^Required field missing^HL70357');
      expect(_f(err.single, 4), 'W');
    });
  });

  group('processing ID (OpenEvidence 2026-12-25, 12)', () {
    V2Inbound withId(String id) =>
        V2Inbound.parse(_qbp.replaceFirst('|793543|P|', '|793543|$id|'));
    String replyId(V2Inbound m) => _f(
      _segs(buildRspZ33(m, sender: _sender, now: _now, controlId: 'c')).first,
      11,
    );

    test('D, P and T are echoed with no problem (Table 0103)', () {
      for (final id in ['D', 'P', 'T']) {
        expect(processingIdProblem(withId(id)), isNull);
        expect(replyId(withId(id)), id);
      }
    });
    test('missing: P, with 101 at MSH-11 as a warning', () {
      final e = processingIdProblem(withId(''))!;
      expect(replyId(withId('')), 'P');
      expect(e.hl7Code, 101);
      expect(e.severity, ErrSeverity.warning);
      expect(e.location, ['MSH', '1', '11']);
    });
    test('not in Table 0103: P, not the received value, with 202', () {
      final e = processingIdProblem(withId('X'))!;
      expect(replyId(withId('X')), 'P');
      expect(e.hl7Code, 202);
      expect(e.severity, ErrSeverity.error);
    });
  });

  group(
    'allergy note with the vaccines it affects (OpenEvidence 2026-12-25, 7)',
    () {
      // A tobramycin allergy (RxNorm 10627) with anaphylaxis is "verify" for
      // 106 gentamicin and 107 neomycin (OpenEvidence 2026-12-13: a named
      // non-vaccine aminoglycoside with anaphylaxis). Each observation's note
      // goes only to the groups it contraindicates.
      final response = forecastFromParameters(
        Parameters.fromJson({
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': 'p1',
                'birthDate': '2024-10-01',
              },
            },
            {
              'name': 'allergy',
              'resource': {
                'resourceType': 'AllergyIntolerance',
                'id': 'tob',
                'patient': {'reference': 'Patient/p1'},
                'code': {
                  'coding': [
                    {
                      'system': 'http://www.nlm.nih.gov/research/umls/rxnorm',
                      'code': '10627',
                    },
                  ],
                },
                'reaction': [
                  {
                    'manifestation': [
                      {
                        'coding': [
                          {
                            'system': 'http://snomed.info/sct',
                            'code': '39579001',
                          },
                        ],
                      },
                    ],
                    'severity': 'severe',
                  },
                ],
              },
            },
          ],
        }),
      );
      final s = _segs(
        buildRspZ42(
          qbp,
          pid: 'PID|1||1^^^A^MR||Doe^Jane||20241001|F',
          history: const [],
          response: response,
          assessmentDate: DateTime(2026, 10, 15),
          sender: _sender,
          now: _now,
          controlId: 'c',
        ),
      );

      final obx = s.where((l) => l.startsWith('OBX|')).toList();
      List<String> notesOf(String groupCvx) {
        final sub = _f(
          obx.firstWhere(
            (l) =>
                _f(l, 3).startsWith('30956-7') &&
                _f(l, 5).startsWith('$groupCvx^'),
          ),
          4,
        );
        return obx
            .where(
              (l) =>
                  _f(l, 4) == sub &&
                  _f(l, 3).startsWith('30982-3') &&
                  _f(l, 5).startsWith('allergy-to-verify^'),
            )
            .map((l) => _f(l, 5))
            .toList();
      }

      test('MMR carries the neomycin note only', () {
        final notes = notesOf('03');
        expect(notes, hasLength(1));
        expect(notes.single, contains('observation 107'));
        expect(notes.single, endsWith('^99CIC'));
      });
      test('influenza carries the gentamicin note only', () {
        final notes = notesOf('88');
        expect(notes, hasLength(1));
        expect(notes.single, contains('observation 106'));
      });
      test('neither note is in ERR', () {
        expect(
          s.where((l) => l.startsWith('ERR|') && l.contains('tob')),
          isEmpty,
        );
      });
    },
  );

  group('influenza and COVID-19 type notes go with their vaccines '
      '(OpenEvidence 2026-12-26)', () {
    // previous-dose-influenza-covid-2026-12-26.md: after a Flucelvax
    // reaction, recombinant influenza vaccine is a precaution; after a
    // Janssen reaction, an allergist-review note for further COVID-19 doses.
    Map<String, dynamic> anaphylaxis(String id, String cvx) => {
      'name': 'allergy',
      'resource': {
        'resourceType': 'AllergyIntolerance',
        'id': id,
        'patient': {'reference': 'Patient/p1'},
        'code': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
          ],
        },
        'reaction': [
          {
            'manifestation': [
              {
                'coding': [
                  {'system': 'http://snomed.info/sct', 'code': '39579001'},
                ],
              },
            ],
            'severity': 'severe',
          },
        ],
      },
    };
    final s = _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||19800301|F',
        history: const [],
        response: forecastFromParameters(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p1',
                  'birthDate': '1980-03-01',
                },
              },
              anaphylaxis('flu', '320'),
              anaphylaxis('jj', '212'),
            ],
          }),
        ),
        assessmentDate: DateTime(2026, 10, 15),
        sender: _sender,
        now: _now,
        controlId: 'c',
      ),
    );
    final obx = s.where((l) => l.startsWith('OBX|')).toList();
    List<String> notesOf(String groupCvx) {
      final sub = _f(
        obx.firstWhere(
          (l) =>
              _f(l, 3).startsWith('30956-7') &&
              _f(l, 5).startsWith('$groupCvx^'),
        ),
        4,
      );
      return obx
          .where((l) => _f(l, 4) == sub && _f(l, 3).startsWith('30982-3'))
          .map((l) => _f(l, 5).split('^').first)
          .toList();
    }

    test('influenza carries the precaution', () {
      expect(notesOf('88'), contains('influenza-type-precaution'));
    });
    test('COVID-19 carries the allergist-review note', () {
      expect(notesOf('213'), contains('covid-allergist-review'));
    });
    test('neither note is in ERR', () {
      expect(
        s.where(
          (l) =>
              l.startsWith('ERR|') &&
              (l.contains('precaution') || l.contains('allergist')),
        ),
        isEmpty,
      );
    });
  });

  group('immune-complex notes go with their vaccines (OpenEvidence '
      '2026-12-25)', () {
    // allergy-immune-complex-arthus-2026-12-25.md: an Arthus reaction after
    // Td is ACIP's precaution for DTaP, Tdap, DT and Td; serum sickness after
    // MMR is a note for "the implicated vaccine and others sharing its
    // antigen".
    Map<String, dynamic> reaction(String id, String cvx, String snomed) => {
      'name': 'allergy',
      'resource': {
        'resourceType': 'AllergyIntolerance',
        'id': id,
        'patient': {'reference': 'Patient/p1'},
        'code': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
          ],
        },
        'reaction': [
          {
            'manifestation': [
              {
                'coding': [
                  {'system': 'http://snomed.info/sct', 'code': snomed},
                ],
              },
            ],
          },
        ],
      },
    };
    final response = forecastFromParameters(
      Parameters.fromJson({
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': 'p1',
              'birthDate': '2024-10-01',
            },
          },
          reaction('art', '09', '402413008'),
          reaction('mmr', '03', '403608009'),
        ],
      }),
    );
    final s = _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||20241001|F',
        history: const [],
        response: response,
        assessmentDate: DateTime(2026, 10, 15),
        sender: _sender,
        now: _now,
        controlId: 'c',
      ),
    );
    final obx = s.where((l) => l.startsWith('OBX|')).toList();
    List<String> notesOf(String groupCvx) {
      final sub = _f(
        obx.firstWhere(
          (l) =>
              _f(l, 3).startsWith('30956-7') &&
              _f(l, 5).startsWith('$groupCvx^'),
        ),
        4,
      );
      return obx
          .where((l) => _f(l, 4) == sub && _f(l, 3).startsWith('30982-3'))
          .map((l) => _f(l, 5).split('^').first)
          .toList();
    }

    test('DTaP carries the Arthus precaution only', () {
      expect(notesOf('107'), ['arthus-precaution']);
    });
    test('MMR carries the immune-complex note only', () {
      expect(notesOf('03'), ['immune-complex-after-dose']);
    });
    test('neither note is in ERR', () {
      expect(
        s.where(
          (l) =>
              l.startsWith('ERR|') &&
              (l.contains('Arthus') || l.contains('Immune-complex')),
        ),
        isEmpty,
      );
    });

    // Review 2026-12-25: Arthus on Pediarix (CVX 110) left polio and
    // hepatitis B with no note, and a record with no id sent its note to ERR.
    List<String> segsFor(List<Map<String, dynamic>> records) => _segs(
      buildRspZ42(
        qbp,
        pid: 'PID|1||1^^^A^MR||Doe^Jane||20241001|F',
        history: const [],
        response: forecastFromParameters(
          Parameters.fromJson({
            'resourceType': 'Parameters',
            'parameter': [
              {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
              {
                'name': 'patient',
                'resource': {
                  'resourceType': 'Patient',
                  'id': 'p1',
                  'birthDate': '2024-10-01',
                },
              },
              ...records,
            ],
          }),
        ),
        assessmentDate: DateTime(2026, 10, 15),
        sender: _sender,
        now: _now,
        controlId: 'c',
      ),
    );
    List<String> notesIn(List<String> segs, String groupCvx) {
      final obx2 = segs.where((l) => l.startsWith('OBX|')).toList();
      final sub = _f(
        obx2.firstWhere(
          (l) =>
              _f(l, 3).startsWith('30956-7') &&
              _f(l, 5).startsWith('$groupCvx^'),
        ),
        4,
      );
      return obx2
          .where((l) => _f(l, 4) == sub && _f(l, 3).startsWith('30982-3'))
          .map((l) => _f(l, 5).split('^').first)
          .toList();
    }

    test('Pediarix Arthus: polio and hepatitis B carry the general note', () {
      final segs = segsFor([reaction('ped', '110', '402413008')]);
      // DTaP carries both: CDSi lists the polio and hepatitis B observations
      // as vaccine-level contraindications of combinations such as Pediarix.
      expect(notesIn(segs, '107'), [
        'arthus-precaution',
        'immune-complex-after-dose',
      ]);
      expect(notesIn(segs, '89'), ['immune-complex-after-dose']);
      expect(notesIn(segs, '45'), ['immune-complex-after-dose']);
    });
    test('a record with no id: the note goes to MMR, not ERR', () {
      final rec = reaction('x', '03', '403608009');
      (rec['resource'] as Map<String, dynamic>).remove('id');
      final segs = segsFor([rec]);
      expect(notesIn(segs, '03'), ['immune-complex-after-dose']);
      expect(
        segs.where((l) => l.startsWith('ERR|') && l.contains('Immune-complex')),
        isEmpty,
      );
    });
  });

  group('text', () {
    test('values are escaped with HL7 sequences', () {
      expect(v2Escape(r'a|b^c~d\e&f'), r'a\F\b\S\c\R\d\E\e\T\f');
    });
    test('other separators are refused (IZ-12, IZ-13)', () {
      expect(() => V2Inbound.parse(r'MSH#^~\&#A'), throwsFormatException);
    });
  });

  test('a dose on hold for CD4 still carries a series status (59783-1)', () {
    // HIV (CDSi 186) with no immune status: MMR and varicella are needed but
    // on hold (OpenEvidence 2026-12-28); version 2 carries status only as
    // LOINC, Not Recommended being the nearest of LL940-8's seven answers.
    final response = forecastFromParameters(
      Parameters.fromJson({
        'resourceType': 'Parameters',
        'parameter': [
          {'name': 'assessmentDate', 'valueDate': '2026-03-01'},
          {
            'name': 'patient',
            'resource': {
              'resourceType': 'Patient',
              'id': '1',
              'birthDate': '2020-01-01',
              'gender': 'female',
            },
          },
          {
            'name': 'condition',
            'resource': {
              'resourceType': 'Condition',
              'id': 'h',
              'code': {
                'coding': [
                  {
                    'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
                    'code': '186',
                  },
                ],
              },
              'subject': {'reference': 'Patient/1'},
              'onsetDateTime': '2020-06-01',
            },
          },
        ],
      }),
    );
    final text = buildRspZ42(
      qbp44,
      pid: 'PID|1||123456^^^MYEHR^MR||Child^Bobbie^Q^^^^L||20200101|F',
      history: const [],
      response: response,
      assessmentDate: DateTime(2026, 3),
      sender: _sender,
      now: _now,
      controlId: 'c10',
    );
    final obx = _segs(text).where((l) => l.startsWith('OBX|')).toList();
    final types = obx.where((l) => l.contains('|30956-7^')).length;
    final statuses = obx.where((l) => l.contains('|59783-1^')).toList();
    expect(types, greaterThan(0));
    expect(statuses, hasLength(types));
    expect(statuses.where((l) => l.contains('LA4695-8')), isNotEmpty);
  });

  test('the RSV set names Abrysvo for a woman recorded as pregnant whose dose '
      'comes from the age 50-74 series', () {
    Map<String, dynamic> condition(String code) => {
      'name': 'condition',
      'resource': {
        'resourceType': 'Condition',
        'id': 'c$code',
        'code': {
          'coding': [
            {
              'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
              'code': code,
            },
          ],
        },
        'subject': {'reference': 'Patient/1'},
      },
    };
    final text = buildRspZ42(
      qbp44,
      pid: 'PID|1||123456^^^MYEHR^MR||Adult^Ann^Q^^^^L||19760501|F',
      history: const [],
      response: forecastFromParameters(
        Parameters.fromJson({
          'resourceType': 'Parameters',
          'parameter': [
            {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
            {
              'name': 'patient',
              'resource': {
                'resourceType': 'Patient',
                'id': '1',
                'birthDate': '1976-05-01',
                'gender': 'female',
              },
            },
            condition('007'),
            condition('254'),
          ],
        }),
      ),
      assessmentDate: DateTime(2026, 10, 15),
      sender: _sender,
      now: _now,
      controlId: 'c11',
    );
    final obx = _segs(text).where((l) => l.startsWith('OBX|')).toList();
    final rsv = _f(
      obx.firstWhere(
        (l) => _f(l, 3).startsWith('30956-7') && _f(l, 5).startsWith('304^'),
      ),
      4,
    );
    expect(
      obx.where(
        (l) =>
            _f(l, 4) == rsv &&
            _f(l, 5).startsWith('rsv-vaccine-in-pregnancy^') &&
            l.contains('Abrysvo'),
      ),
      hasLength(1),
    );
  });
}

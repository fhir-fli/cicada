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
const _sender = ReplySender(
  facility: 'CICADA',
  organization: 'CICADA',
);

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
    final msh =
        _segs(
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
      final r =
          _segs(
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
            errors: const [
              V2Error(hl7Code: 200, severity: ErrSeverity.error),
            ],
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
        () =>
            const V2Error(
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

    test(
      'a query error: AE, ERR, QAK AE (Appendix B "Content or Format Error")',
      () {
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
      },
    );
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
      final i = s.indexOf(history[1].orc);
      expect(i, greaterThan(4));
      expect(s[i + 1], history[1].rxa);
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
      final groups =
          mine
              .where(
                (l) => l.startsWith('OBX|') && _f(l, 3).startsWith('30956-7'),
              )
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
      final status =
          forecast.where((l) => _f(l, 3).startsWith('59783-1')).toList();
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
              'system':
                  'http://terminology.hl7.org/CodeSystem/immunization-evaluation-dose-status',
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
    List<String> obxOf(String loinc) =>
        s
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
      expect(notes.map((l) => _f(l, 5)), contains('Dose note.'));
    });

    test('a pregnancy-dating note goes with the RSV recommendation', () {
      final j = s.indexOf('ORC|RE||9999');
      final notes = s.sublist(j).where((l) => _f(l, 3).startsWith('30982-3'));
      expect(notes.map((l) => _f(l, 5)), contains('Confirm gestational age.'));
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
        expect(_f(set.last, 5), 'Recalled MMR not counted.');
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
      expect(
        mine.where((l) => _f(l, 3).startsWith('30982-3')),
        isNotEmpty,
      );
      expect(mine.where((l) => _f(l, 3).startsWith('30956-7')), isNotEmpty);
      expect(mine.where((l) => _f(l, 3).startsWith('59779-9')), isNotEmpty);
    });
  });

  group('text', () {
    test('values are escaped with HL7 sequences', () {
      expect(v2Escape(r'a|b^c~d\e&f'), r'a\F\b\S\c\R\d\E\e\T\f');
    });
    test('other separators are refused (IZ-12, IZ-13)', () {
      expect(
        () => V2Inbound.parse(r'MSH#^~\&#A'),
        throwsFormatException,
      );
    });
  });
}

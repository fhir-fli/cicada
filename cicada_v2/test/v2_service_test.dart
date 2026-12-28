// The service's replies, each from CDC's HL7 Version 2.5.1 Implementation
// Guide for Immunization Messaging, release 1.5 (2018 update): ACK for a VXU
// (AA, AE, AR with an ERR naming table HL70357's code), RSP K11 Z42 for a
// found patient and Z33 for a miss or a refused query, and the SOAP web
// service of CDC's WSDL (third_party/cdc-iis-2011/cdc.wsdl).
// HL7 text is joined with no space between pieces, which is the format.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// A segment's text is split across lines.
// ignore_for_file: no_adjacent_strings_in_list

import 'dart:io';

import 'package:cicada_v2/src/adapter/soap.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:test/test.dart';
import 'package:xml/xml.dart';

String _msh(String type, String id) =>
    r'MSH|^~\&|EHR|CLINIC|CICADA|CICADA|20240115||'
    '$type|$id|P|2.5.1'
    '|||ER|AL';

const _pid = 'PID|1||P1^^^CLINIC^MR||Doe^Jane||20231115|F';

String _dose(String date, String cvx, String mvx) =>
    'ORC|RE||$date-$cvx^CLINIC\r'
    'RXA|0|1|$date|$date|$cvx^vaccine^CVX|999|||01^Historical^NIP001'
    '||||||||$mvx^^MVX|||CP|A';

String _vxu(String id, List<String> doses) =>
    [_msh('VXU^V04^VXU_V04', id), _pid, ...doses].join('\r');

String _qbp(String id, {String profile = 'Z44', String key = 'P1'}) => [
  '${_msh('QBP^Q11^QBP_Q11', id)}|||||$profile^CDCPHINVS',
  'QPD|$profile^Request Evaluated History and Forecast^CDCPHINVS|t-$id|'
      '$key^^^CLINIC^MR|Doe^Jane||20231115|F',
  'RCP|I|1^RD&records&HL70126',
].join('\r');

List<List<String>> _segments(String reply) => [
  for (final s in reply.split('\r'))
    if (s.isNotEmpty) s.split('|'),
];

List<String> _seg(String reply, String name) =>
    _segments(reply).firstWhere((s) => s.first == name);

const PatientKey _key = (id: 'P1', authority: 'CLINIC', type: 'MR');

void main() {
  late V2Service service;
  setUp(() => service = V2Service());

  group('VXU', () {
    test('accepted with AA, and the patient is kept', () {
      final ack = service.handle(_vxu('m1', [_dose('20240110', '08', 'MSD')]));
      expect(_seg(ack, 'MSH')[8], startsWith('ACK^V04'));
      expect(_seg(ack, 'MSA').sublist(1, 3), ['AA', 'm1']);
      expect(service.patient(_key)!.history, hasLength(1));
    });

    // Table 11-3, "Exactly one high confidence match found": "Response
    // includes a complete immunization history" (CDC guide release 1.5, read
    // 2026-12-28 in the guide's text, verbatim). A dose CDSi has no schedule
    // for (typhoid, CVX 91) is still history; until 2026-12-28 the Z42 left
    // it out (found by AIRA's connector, which adds a typhoid dose to a case
    // with none).
    test('the Z42 history keeps a dose the forecaster does not evaluate', () {
      service.handle(
        _vxu('m1', [
          _dose('20240110', '08', 'MSD'),
          _dose('20231115', '91', 'PMC'),
        ]),
      );
      final rsp = service.handle(_qbp('q1'));
      final cvx = [
        for (final s in _segments(rsp))
          if (s.first == 'RXA') s[5].split('^').first,
      ];
      expect(cvx, ['08', '91', '998']);
    });

    test('a second VXU for the patient adds its doses', () {
      service
        ..handle(_vxu('m1', [_dose('20240110', '08', 'MSD')]))
        ..handle(_vxu('m2', [_dose('20240112', '116', 'MSD')]));
      expect(
        [for (final d in service.patient(_key)!.history) d.rxa.split('|')[5]],
        ['08^vaccine^CVX', '116^vaccine^CVX'],
      );
    });

    test('no PID-3: AE with ERR 101 at PID-3', () {
      final ack = service.handle(
        [
          _msh('VXU^V04^VXU_V04', 'm1'),
          'PID|1||||Doe^Jane||20231115|F',
        ].join('\r'),
      );
      expect(_seg(ack, 'MSA')[1], 'AE');
      final err = _seg(ack, 'ERR');
      expect(err[2], 'PID^1^3');
      expect(err[3], startsWith('101^'));
      expect(service.patient(_key), isNull);
    });
  });

  group('the store follows RXA-21 and ORC-3', () {
    String dose({
      String date = '20240110',
      String cvx = '20',
      String orc = 'D1',
      String action = 'A',
      String amount = '0.5',
      String status = 'CP',
    }) =>
        'ORC|RE||${orc.isEmpty ? '' : '$orc^CLINIC'}\r'
        'RXA|0|1|$date|$date|$cvx^DTaP^CVX|$amount|mL^^UCUM||'
        '00^New^NIP001||||||||PMC^^MVX|||$status|$action';

    List<String> cvxDates() => [
      for (final d in service.patient(_key)!.history)
        '${d.rxa.split('|')[5].split('^').first} ${d.rxa.split('|')[3]}',
    ];

    test('D with the same ORC-3 deletes the dose (Appendix B)', () {
      service.handle(_vxu('m1', [dose()]));
      final ack = service.handle(_vxu('m2', [dose(action: 'D')]));
      expect(_seg(ack, 'MSA')[1], 'AA');
      expect(cvxDates(), isEmpty);
      expect(service.patient(_key)!.records, isEmpty);
      final rsp = service.handle(_qbp('q1'));
      expect(
        _segments(rsp).where((s) => s.first == 'RXA' && s[5].startsWith('20^')),
        isEmpty,
      );
    });

    test('D with no ORC-3 deletes the same vaccine, date and amount', () {
      service
        ..handle(_vxu('m1', [dose(orc: '')]))
        ..handle(_vxu('m2', [dose(orc: '', action: 'D')]));
      expect(cvxDates(), isEmpty);
    });

    test('D matching nothing deletes nothing and says so', () {
      service.handle(_vxu('m1', [dose()]));
      final ack = service.handle(_vxu('m2', [dose(orc: 'OTHER', action: 'D')]));
      expect(cvxDates(), ['20 20240110']);
      expect(_seg(ack, 'ERR')[4], startsWith('I'));
      expect(ack, contains('nothing deleted'));
    });

    test('a resent dose (A or U) replaces, never doubles', () {
      service
        ..handle(_vxu('m1', [dose()]))
        ..handle(_vxu('m2', [dose()]))
        ..handle(_vxu('m3', [dose(action: 'U')]));
      expect(cvxDates(), ['20 20240110']);
      final rsp = service.handle(_qbp('q1'));
      expect(
        _segments(rsp).where((s) => s.first == 'RXA' && s[5].startsWith('20^')),
        hasLength(1),
      );
    });

    test('two same-day partial doses with their own ORC-3 are both kept', () {
      service.handle(
        _vxu('m1', [
          dose(cvx: '116', orc: 'P1', amount: '1', status: 'PA'),
          dose(cvx: '116', orc: 'P2', amount: '1', status: 'PA'),
        ]),
      );
      expect(cvxDates(), ['116 20240110', '116 20240110']);
    });

    test('a VXU naming two held identifiers merges their doses', () {
      const b = (id: 'B1', authority: 'CLINIC', type: 'MR');
      String vxu(String id, String pid3, String d) => [
        _msh('VXU^V04^VXU_V04', id),
        'PID|1||$pid3||Doe^Jane||20231115|F',
        d,
      ].join('\r');
      service
        ..handle(vxu('m1', 'P1^^^CLINIC^MR', dose(orc: 'A')))
        ..handle(vxu('m2', 'B1^^^CLINIC^MR', dose(orc: 'B', date: '20240315')))
        ..handle(
          vxu(
            'm3',
            'P1^^^CLINIC^MR~B1^^^CLINIC^MR',
            dose(orc: 'C', date: '20240515'),
          ),
        );
      expect(identical(service.patient(_key), service.patient(b)), isTrue);
      expect(cvxDates(), ['20 20240110', '20 20240315', '20 20240515']);
    });

    test('a withdrawn OBX (OBX-11 W) asserts nothing (IZ-22)', () {
      final ack = service.handle(
        _vxu('m1', [
          'ORC|RE||9999^CLINIC',
          'RXA|0|1|20240115|20240115|998^No vaccine administered^CVX|999'
              '||||||||||||||NA',
          'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
              'VXC23^current fever^CDCPHINVS||||||W|||20230101',
        ]),
      );
      expect(_seg(ack, 'MSA')[1], 'AA');
      expect(ack, contains('OBX-11 is "W", not F'));
      expect(
        service
            .patient(_key)!
            .records
            .where((r) => r['resourceType'] == 'Condition'),
        isEmpty,
      );
    });
  });

  group('records under a placeholder dose', () {
    String visit(String date, {String obx14 = ''}) => _vxu('m$date', [
      'ORC|RE||9999^CLINIC',
      'RXA|0|1|$date|$date|998^No vaccine administered^CVX|999'
          '||||||||||||||NA',
      'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
          'VXC21^history of intussusception^CDCPHINVS||||||F|||$obx14',
    ]).replaceFirst('|20240115||', '|$date||');

    List<Object?> onsets() => [
      for (final r in service.patient(_key)!.records)
        if (r['resourceType'] == 'Condition') r['onsetDateTime'],
    ];

    test('dated only by its message, a resend keeps one, newest date', () {
      for (final d in ['20240601', '20240701', '20240801']) {
        expect(_seg(service.handle(visit(d)), 'MSA')[1], 'AA');
      }
      expect(onsets(), ['2024-08-01']);
    });

    test('an undated pregnancy 17 months later still contraindicates MMR', () {
      // A pregnancy counts only for 42 weeks 6 days from its date; keeping
      // the first date would forecast MMR to a pregnant patient.
      String pregnant(String date) => _vxu('m$date', [
        'ORC|RE||9999^CLINIC',
        'RXA|0|1|$date|$date|998^No vaccine administered^CVX|999'
            '||||||||||||||NA',
        'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
            '77386006^Pregnant^SCT||||||F',
      ]).replaceFirst('|20240115||', '|$date||');
      service
        ..handle(pregnant('20250101'))
        ..handle(pregnant('20260601'));
      expect(onsets(), ['2026-06-01']);
      final rsp = service.handle(
        _qbp('q1').replaceFirst('|20240115||', '|20260602||'),
      );
      // The forecast's vaccine group and its status share an OBX-4 sub-ID.
      final mmr = _segments(rsp).singleWhere(
        (s) =>
            s.first == 'OBX' &&
            s[3].startsWith('30956-7') &&
            s[5].startsWith('03^'),
      );
      final status = _segments(rsp).singleWhere(
        (s) => s.first == 'OBX' && s[3].startsWith('59783-1') && s[4] == mmr[4],
      );
      expect(status[5], startsWith('LA4216-3'), reason: rsp);
    });

    test('an undated resend never takes over a record with its own date', () {
      service
        ..handle(visit('20240601', obx14: '20240501'))
        ..handle(visit('20240701'));
      expect(onsets(), ['2024-05-01', '2024-07-01']);
    });

    test('dated by OBX-14, two different dates are two records', () {
      service
        ..handle(visit('20240601', obx14: '20240501'))
        ..handle(visit('20240701', obx14: '20240620'));
      expect(onsets(), ['2024-05-01', '2024-06-20']);
    });
  });

  group("CDC's reaction codes under a dose (V2-PLAN step 3b)", () {
    String reaction(String code) => _vxu('m1', [
      'ORC|RE||20240110-20^CLINIC\r'
          'RXA|0|1|20240110|20240110|20^DTaP^CVX|999|||01^Historical^NIP001'
          '||||||||PMC^^MVX|||CP|A',
      'OBX|1|CE|31044-1^Reaction^LN|1|$code^reaction^CDCPHINVS||||||F',
    ]);

    // OpenEvidence 2026-12-22 (v2-condition-codes-2026-12-22.md), B4: fever
    // over 40.5 C, "none"; before 2026-12-27 it made the DTaP record an
    // allergy to verify.
    test('fever after DTaP: no allergy to verify in the reply', () {
      service.handle(reaction('VXC12'));
      final rsp = service.handle(_qbp('q1'));
      expect(rsp, isNot(contains('may meet CDSi observation')));
    });

    // B9 rules a dated reaction apart from an undated one: the reaction's
    // own OBX-14 dates the reaction, never the message date.
    test('a reaction dated by its OBX-14 carries that date as its onset', () {
      service.handle(
        reaction('81308009').replaceFirst('|||||F', '|||||F|||20240113'),
      );
      Object? onset() => [
        for (final r in service.patient(_key)!.records)
          if (r['resourceType'] == 'AllergyIntolerance')
            ((r['reaction']! as List).first as Map)['onset'],
      ].single;
      expect(onset(), '2024-01-13');
    });

    // B9 end to end, coded as CDC's guide codes it (SNOMED CT): dated
    // within 7 days of the DTaP dose, 079 is met; undated, "possible,
    // verify".
    String brain({String? obx14}) => _vxu('m1', [
      'ORC|RE||20240110-20^CLINIC\r'
          'RXA|0|1|20240110|20240110|20^DTaP^CVX|999|||01^Historical^NIP001'
          '||||||||PMC^^MVX|||CP|A',
      'OBX|1|CE|31044-1^Reaction^LN|1|81308009^Disorder of brain^SCT'
          '||||||F${obx14 == null ? '' : '|||$obx14'}',
    ]);

    test('disorder of brain 3 days after DTaP: 079 met, nothing to verify', () {
      service.handle(brain(obx14: '20240113'));
      expect(service.handle(_qbp('q1')), isNot(contains('possible match')));
    });

    test('disorder of brain with no date: 079 to verify', () {
      service.handle(brain());
      expect(service.handle(_qbp('q1')), contains('possible match'));
    });

    // R1 pairs 30944-3 with its condition; R3's expiry is the sender's own.
    test('acute illness with an expiration date to come: no re-check', () {
      service.handle(
        _vxu('m1', [
          'ORC|RE||9999^CLINIC',
          'RXA|0|1|20240110|20240110|998^No vaccine administered^CVX|999'
              '||||||||||||||NA',
          'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
              'VXC23^current fever^CDCPHINVS||||||F',
          'OBX|2|DT|30946-8^Contraindication effective date^LN|1|'
              '20240110||||||F',
          'OBX|3|DT|30944-3^Contraindication expiration date^LN|1|'
              '20240201||||||F',
        ]),
      );
      final rsp = service.handle(_qbp('q1'));
      expect(rsp, isNot(contains('which has passed')));
      expect(rsp.toLowerCase(), contains('acute illness'));
    });

    test('an undated reaction has no reaction onset', () {
      service.handle(reaction('81308009'));
      final allergy = service
          .patient(_key)!
          .records
          .singleWhere((r) => r['resourceType'] == 'AllergyIntolerance');
      expect(
        ((allergy['reaction']! as List).first as Map).containsKey('onset'),
        isFalse,
      );
    });

    // C4: hepatitis A disease, "possible, verify": the note goes with the
    // hepatitis A recommendation, not into ERR.
    test('hepatitis A disease: the record to verify goes with HepA', () {
      service.handle(
        _vxu('m1', [
          'ORC|RE||9999^CLINIC',
          'RXA|0|1|20240110|20240110|998^No vaccine administered^CVX|999'
              '||||||||||||||NA',
          'OBX|1|CE|59784-9^Disease with presumed immunity^LN|1|'
              '40468003^Viral hepatitis, type A^SCT||||||F',
        ]),
      );
      final rsp = service.handle(_qbp('q1'));
      expect(rsp, contains('possible match'));
      final err = _segments(rsp).where((s) => s.first == 'ERR').join('|');
      expect(err, isNot(contains('possible match')));
    });

    // A7: "ACIP's acute-illness precaution, which applies to every vaccine".
    test('acute illness recorded today: the note in more than one set', () {
      service.handle(
        _vxu('m1', [
          'ORC|RE||9999^CLINIC',
          'RXA|0|1|20240115|20240115|998^No vaccine administered^CVX|999'
              '||||||||||||||NA',
          'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
              'VXC24^acute illness^CDCPHINVS||||||F',
        ]),
      );
      final rsp = service.handle(_qbp('q1'));
      expect(
        'acute illness'.allMatches(rsp.toLowerCase()).length,
        greaterThan(1),
      );
      final err = _segments(rsp).where((s) => s.first == 'ERR').join('|');
      expect(err.toLowerCase(), isNot(contains('acute illness')));
    });

    // B6: "display, only when the attached dose is tetanus-toxoid-containing
    // or influenza".
    test('GBS after DTaP: the note goes with the DTaP recommendation', () {
      service.handle(reaction('VXC13'));
      final rsp = service.handle(_qbp('q1'));
      expect(rsp, contains('Guillain-Barre syndrome within 6 weeks'));
      final err = _segments(rsp).where((s) => s.first == 'ERR').join('|');
      expect(err, isNot(contains('Guillain-Barre')));
    });
  });

  group('a dose without a date', () {
    test('a VXU whose RXA-3 is empty: AE 101 at RXA-3, nothing kept', () {
      final ack = service.handle(
        _vxu('m1', [
          _dose('20240110', '20', 'PMC'),
          'ORC|RE||X^CLINIC\rRXA|0|1|||08^HepB^CVX|999|||01^Historical^NIP001'
              '||||||||MSD^^MVX|||CP|A',
        ]),
      );
      expect(_seg(ack, 'MSA')[1], 'AE');
      expect(_seg(ack, 'ERR')[2], 'RXA^2^3');
      expect(_seg(ack, 'ERR')[3], startsWith('101'));
      expect(service.patient(_key), isNull);
      final rsp = service.handle(_qbp('q1'));
      expect(_seg(rsp, 'QAK')[2], 'NF');
    });
  });

  group('other messages', () {
    test('an unknown type: AR with ERR 200 at MSH-9', () {
      final ack = service.handle(
        [_msh('ADT^A01^ADT_A01', 'm9'), _pid].join('\r'),
      );
      expect(_seg(ack, 'MSA').sublist(1, 3), ['AR', 'm9']);
      final err = _seg(ack, 'ERR');
      expect(err[2], 'MSH^1^9');
      expect(err[3], startsWith('200^'));
    });

    test('text with no MSH is refused before any reply', () {
      expect(() => service.handle('PID|1||P1'), throwsFormatException);
    });
  });

  group('QBP Z44', () {
    test('a known patient: RSP K11 Z42 with the dose', () {
      service.handle(_vxu('m1', [_dose('20240110', '08', 'MSD')]));
      final rsp = service.handle(_qbp('q1'));
      expect(_seg(rsp, 'MSH')[8], 'RSP^K11^RSP_K11');
      expect(_seg(rsp, 'MSH')[20], startsWith('Z42^'));
      expect(_seg(rsp, 'MSA').sublist(1, 3), ['AA', 'q1']);
      expect(_seg(rsp, 'QAK')[2], 'OK');
      expect(_seg(rsp, 'RXA')[5], startsWith('08^'));
    });

    test('an unknown patient: Z33 with QAK NF', () {
      final rsp = service.handle(_qbp('q1', key: 'NOBODY'));
      expect(_seg(rsp, 'MSH')[20], startsWith('Z33^'));
      expect(_seg(rsp, 'QAK')[2], 'NF');
      expect(_segments(rsp).where((s) => s.first == 'PID'), isEmpty);
    });

    test('Z34 is not answered: Z33 with ERR 103 at QPD-1', () {
      service.handle(_vxu('m1', [_dose('20240110', '08', 'MSD')]));
      final rsp = service.handle(_qbp('q1', profile: 'Z34'));
      expect(_seg(rsp, 'MSH')[20], startsWith('Z33^'));
      expect(_seg(rsp, 'MSA')[1], 'AE');
      final err = _seg(rsp, 'ERR');
      expect(err[2], 'QPD^1^1');
      expect(err[3], startsWith('103^'));
    });
  });

  group('SOAP', () {
    String envelope(String body, {String ns = soap12Namespace}) =>
        '<?xml version="1.0"?><soap:Envelope xmlns:soap="$ns" '
        'xmlns:cdc="$cdcNamespace"><soap:Body>$body</soap:Body>'
        '</soap:Envelope>';

    XmlElement only(SoapReply r, String name) =>
        XmlDocument.parse(r.body).descendantElements
            .where((e) => e.name.local == name)
            .single;

    test('connectivityTest echoes echoBack', () {
      final r = handleSoap(
        envelope(
          '<cdc:connectivityTest><cdc:echoBack>hi &amp; bye'
          '</cdc:echoBack></cdc:connectivityTest>',
        ),
        service,
      );
      expect(r.status, 200);
      expect(r.contentType, startsWith('application/soap+xml'));
      final response = only(r, 'connectivityTestResponse');
      expect(response.namespaceUri, cdcNamespace);
      expect(response.getElement('return')!.innerText, 'hi & bye');
    });

    // AIRA's forecast reader (VaccineForecastConnector IISConnector
    // .sendRequest, ff8008ba) reads the reply as text, not XML: lines joined
    // with carriage returns, from "MSH|" to the next "</", "&amp;" undone,
    // "]]>" stripped. AIRA's reference CDC server writes the reply as CDATA
    // (smm-tester cdc/Processor.java, f48e5ae6).
    test("the HL7 reply reads as segments the way AIRA's reader takes it", () {
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>'
          '${_xml(_vxu('m1', [_dose('20240110', '08', 'MSD')]))}'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      final joined = '${r.body.split(RegExp('\r\n|\r|\n')).join('\r')}\r';
      var s = joined.substring(joined.indexOf('MSH|'));
      s = s.substring(0, s.indexOf('</')).replaceAll('&amp;', r'\&');
      if (s.endsWith(']]>')) s = s.substring(0, s.length - 3);
      final segments = s.split('\r').where((x) => x.isNotEmpty).toList();
      expect(segments.map((x) => x.substring(0, 3)), ['MSH', 'MSA']);
      expect(segments[1].split('|').sublist(1, 3), ['AA', 'm1']);
    });

    test('a "]]>" in the reply text survives the CDATA section', () {
      final r = handleSoap(
        envelope(
          '<cdc:connectivityTest><cdc:echoBack>a ]]&gt; b'
          '</cdc:echoBack></cdc:connectivityTest>',
        ),
        service,
      );
      expect(
        only(r, 'connectivityTestResponse').getElement('return')!.innerText,
        'a ]]> b',
      );
    });

    test('submitSingleMessage returns the HL7 reply, segments intact', () {
      final vxu = _vxu('m1', [_dose('20240110', '08', 'MSD')]);
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:username>u</cdc:username>'
          '<cdc:password>p</cdc:password><cdc:facilityID>f</cdc:facilityID>'
          '<cdc:hl7Message>${_xml(vxu)}'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      expect(r.status, 200);
      // An XML parser that follows XML 1.0 section 2.11 hands back a line
      // feed for each carriage return in the CDATA section (package:xml does
      // from some release on; CI's did on 2026-12-28), so either ends a
      // segment here.
      final reply = only(
        r,
        'submitSingleMessageResponse',
      ).getElement('return')!.innerText.replaceAll('\n', '\r');
      expect(reply.split('\r').first, startsWith(r'MSH|^~\&|'));
      expect(_seg(reply, 'MSA').sublist(1, 3), ['AA', 'm1']);
      // The query goes through the same service.
      final q = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>'
          '${_xml(_qbp('q1'))}'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      final rsp = only(
        q,
        'submitSingleMessageResponse',
      ).getElement('return')!.innerText.replaceAll('\n', '\r');
      expect(_seg(rsp, 'MSH')[20], startsWith('Z42^'));
    });

    test('an unknown operation: UnsupportedOperationFault, HTTP 400', () {
      final r = handleSoap(envelope('<cdc:submitBatch/>'), service);
      expect(r.status, 400);
      expect(only(r, 'Value').innerText, 'env:Sender');
      final f = only(r, 'UnsupportedOperationFault');
      expect(f.namespaceUri, cdcNamespace);
      expect(f.getElement('Reason')!.innerText, 'UnsupportedOperation');
    });

    test('two messages in one call: MessageTooLargeFault', () {
      final two = [
        _vxu('m1', [_dose('20240110', '08', 'MSD')]),
        _vxu('m2', [_dose('20240112', '08', 'MSD')]),
      ].join('\r');
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>'
          '${_xml(two)}'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      expect(r.status, 400);
      expect(
        only(r, 'MessageTooLargeFault').getElement('Reason')!.innerText,
        'MessageTooLarge',
      );
      expect(service.patient(_key), isNull);
    });

    test('text that is not HL7: a fault, not a crash', () {
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>hello'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      expect(r.status, 400);
      expect(only(r, 'fault').getElement('Reason')!.innerText, 'UnknownFault');
    });

    test('a SOAP 1.1 envelope: VersionMismatch, HTTP 500, Upgrade', () {
      final r = handleSoap(
        envelope(
          '<cdc:connectivityTest><cdc:echoBack>x</cdc:echoBack>'
          '</cdc:connectivityTest>',
          ns: 'http://schemas.xmlsoap.org/soap/envelope/',
        ),
        service,
      );
      expect(r.status, 500);
      expect(only(r, 'Value').innerText, 'env:VersionMismatch');
      expect(
        only(r, 'SupportedEnvelope').getAttribute('qname'),
        'ns1:Envelope',
      );
    });

    test('a must-understand header: MustUnderstand, HTTP 500', () {
      // SOAP 1.2 Part 1, 5.4.8; this service understands no header block.
      final r = handleSoap(
        '<?xml version="1.0"?><soap:Envelope xmlns:soap="$soap12Namespace" '
        'xmlns:cdc="$cdcNamespace" xmlns:w="urn:example:security">'
        '<soap:Header><w:Security soap:mustUnderstand="true"/></soap:Header>'
        '<soap:Body><cdc:connectivityTest><cdc:echoBack>x</cdc:echoBack>'
        '</cdc:connectivityTest></soap:Body></soap:Envelope>',
        service,
      );
      expect(r.status, 500);
      expect(only(r, 'Value').innerText, 'env:MustUnderstand');
      expect(
        only(r, 'NotUnderstood').getAttribute('qname'),
        endsWith(':Security'),
      );
    });

    test('a must-understand header in no namespace: a well-formed fault', () {
      // Namespaces in XML 1.0, "No Prefix Undeclaring": no xmlns:p="".
      final r = handleSoap(
        '<?xml version="1.0"?><soap:Envelope xmlns:soap="$soap12Namespace" '
        'xmlns:cdc="$cdcNamespace">'
        '<soap:Header><Security soap:mustUnderstand="true"/></soap:Header>'
        '<soap:Body><cdc:connectivityTest><cdc:echoBack>x</cdc:echoBack>'
        '</cdc:connectivityTest></soap:Body></soap:Envelope>',
        service,
      );
      expect(r.status, 500);
      expect(r.body, isNot(contains('=""')));
      final nu = only(r, 'NotUnderstood');
      expect(nu.getAttribute('qname'), 'Security');
    });

    test('a header not to be understood, or for no one, is ignored', () {
      for (final attrs in [
        '',
        'soap:mustUnderstand="false"',
        'soap:mustUnderstand="true" '
            'soap:role="$soap12Namespace/role/none"',
      ]) {
        final r = handleSoap(
          '<?xml version="1.0"?><soap:Envelope xmlns:soap="$soap12Namespace" '
          'xmlns:cdc="$cdcNamespace" xmlns:w="urn:example:security">'
          '<soap:Header><w:Security $attrs/></soap:Header>'
          '<soap:Body><cdc:connectivityTest><cdc:echoBack>x</cdc:echoBack>'
          '</cdc:connectivityTest></soap:Body></soap:Envelope>',
          service,
        );
        expect(r.status, 200, reason: attrs);
      }
    });

    test('a bare segment name is read, not a crash', () {
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>'
          '${_xml(_vxu('m1', ['RXA']))}'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        service,
      );
      expect(r.status, anyOf(200, 400));
      // The service still answers.
      final again = handleSoap(
        envelope(
          '<cdc:connectivityTest><cdc:echoBack>y</cdc:echoBack>'
          '</cdc:connectivityTest>',
        ),
        service,
      );
      expect(again.status, 200);
    });

    test('a failure of ours: env:Receiver, HTTP 500', () {
      final r = handleSoap(
        envelope(
          '<cdc:submitSingleMessage><cdc:hl7Message>MSH|x'
          '</cdc:hl7Message></cdc:submitSingleMessage>',
        ),
        _Failing(),
      );
      expect(r.status, 500);
      expect(only(r, 'Value').innerText, 'env:Receiver');
    });

    test('not XML: a fault', () {
      final r = handleSoap(r'MSH|^~\&|', service);
      expect(r.status, 400);
      expect(only(r, 'fault').getElement('Code')!.innerText, '54353');
    });

    test("every operation and element named is in CDC's WSDL", () {
      // A guard on the names this file and soap.dart use.
      const wsdlPath = 'third_party/cdc-iis-2011/cdc.wsdl';
      final wsdl = XmlDocument.parse(_read(wsdlPath));
      final names = {
        for (final e in wsdl.descendantElements)
          if (e.getAttribute('name') != null) e.getAttribute('name')!,
      };
      expect(
        names,
        containsAll([
          'connectivityTest',
          'connectivityTestResponse',
          'echoBack',
          'submitSingleMessage',
          'submitSingleMessageResponse',
          'hl7Message',
          'username',
          'password',
          'facilityID',
          'return',
          'fault',
          'UnsupportedOperationFault',
          'MessageTooLargeFault',
          'SecurityFault',
          'Code',
          'Reason',
          'Detail',
        ]),
      );
      expect(wsdl.rootElement.getAttribute('targetNamespace'), cdcNamespace);
    });
  });
}

/// A service whose own processing fails.
class _Failing extends V2Service {
  @override
  String handle(String text) => throw StateError('broken');
}

/// HL7 text as XML element content; a carriage return as a character
/// reference, since XML parsers turn a literal one into a line feed.
String _xml(String hl7) =>
    hl7.replaceAll('&', '&amp;').replaceAll('\r', '&#13;');

String _read(String path) => File(path).readAsStringSync();

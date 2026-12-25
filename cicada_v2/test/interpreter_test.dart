// The interpreter on the CDC guide's example VXU and on small messages, each
// assertion taken from the guide, HL7 Version 2 to FHIR 1.0.0 or FHIR R4,
// never from what the code happens to write. Where those leave a choice,
// OpenEvidence ruled 2026-12-24 (cicada_generator/lib/crosswalk/oe_answers/
// v2-mapping-2026-12-24.md and v2-followup-2026-12-24.md), cited by item.
// test/oe_rulings_test.dart holds the rest of those rulings.
// The tests walk decoded Bundle JSON, whose values are dynamic.
// ignore_for_file: avoid_dynamic_calls

import 'dart:io';

import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:test/test.dart';

ConversionResult _convert(String message) {
  var n = 0;
  return V2ToFhir(
    clock: () => DateTime.utc(2026, 12, 24, 12),
    newId: () => 'id-${++n}',
  ).convert(message);
}

List<Map<String, dynamic>> _all(ConversionResult r, String type) => [
  for (final e in r.bundle['entry']! as List)
    if ((e as Map)['resource']['resourceType'] == type)
      (e['resource'] as Map).cast<String, dynamic>(),
];

Map<String, dynamic> _byId(ConversionResult r, String fullUrl) {
  for (final e in r.bundle['entry']! as List) {
    if ((e as Map)['fullUrl'] == fullUrl) {
      return (e['resource'] as Map).cast<String, dynamic>();
    }
  }
  throw StateError('no $fullUrl');
}

List<String> _issues(ConversionResult r) => [for (final i in r.issues) '$i'];

/// A minimal VXU; [pid], [extra] segments and [rxa] can be replaced.
String _vxu({
  String pid = 'PID|1||1^^^X^MR||Doe^Jane||20200101|F',
  String extra = '',
  String rxa = 'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001',
}) => [
  r'MSH|^~\&|A|B|C|D|20200101120000+0000||VXU^V04^VXU_V04|1|P|2.5.1',
  pid,
  if (extra.isNotEmpty) extra,
  'ORC|RE||1^X',
  rxa,
].join('\r');

void main() {
  group('CDC immunization guide 1.5, Appendix B example VXU', () {
    final r = _convert(
      File('test/fixtures/cdc_ig_1_5/vxu_example.hl7').readAsStringSync(),
    );
    final imms = _all(r, 'Immunization');

    test('one Immunization per RXA, CVX coded', () {
      // RXA-5 85, 110 and 48 in the message; CVX's FHIR system is
      // http://hl7.org/fhir/sid/cvx (HL7 Terminology 7.5.0 NamingSystem CVX).
      expect(imms, hasLength(3));
      expect(
        [
          for (final i in imms) i['vaccineCode']['coding'][0]['code'],
        ],
        ['85', '110', '48'],
      );
      for (final i in imms) {
        expect(
          i['vaccineCode']['coding'][0]['system'],
          'http://hl7.org/fhir/sid/cvx',
        );
      }
    });

    test('RXA-9 information source sets primarySource', () {
      // NIP001 00 is a new record administered by the reporting
      // organization, 01 a historical record (CDC guide 1.5, NIP001). R4
      // Immunization.reportOrigin: "Should not be populated if primarySource
      // = True" (read 2026-12-24 from StructureDefinition-Immunization.json,
      // hl7.fhir.r4.core 4.0.1).
      expect(imms[0]['primarySource'], isFalse);
      expect(imms[0]['reportOrigin']['coding'][0]['code'], '01');
      expect(imms[1]['primarySource'], isTrue);
      expect(imms[1].containsKey('reportOrigin'), isFalse);
      expect(imms[2]['primarySource'], isTrue);
    });

    test('RXA-6 999 means the amount is unknown', () {
      // CDC guide 1.5 RXA-6: "When the administered amount is unknown, this
      // field should record the value 999" (read 2026-12-24 from the
      // guide's text).
      expect(imms[0].containsKey('doseQuantity'), isFalse);
      expect(imms[1]['doseQuantity']['value'], 0.5);
      expect(imms[1]['doseQuantity']['system'], 'http://unitsofmeasure.org');
    });

    test('lot, expiration and manufacturer', () {
      expect(imms[1]['lotNumber'], 'xy3939');
      expect(imms[1]['expirationDate'], '2014-12-12');
      final mfr = _byId(r, imms[1]['manufacturer']['reference'] as String);
      expect(mfr['identifier'][0]['value'], 'SKB');
      expect(mfr['identifier'][0]['system'], 'http://hl7.org/fhir/sid/mvx');
    });

    test('RXR route: HL70162 translated, NCIT kept; site HL70163 kept', () {
      // RXR-1 C28161^IM^NCIT^IM^^HL70162: the HL70162 triplet matches the
      // RouteOfAdministration map; NCIT has no row and is kept with its
      // system (Translator Logic).
      final route = imms[1]['route']['coding'] as List;
      expect(route, contains(containsPair('code', 'IM')));
      expect(
        route,
        contains(
          allOf(
            containsPair('code', 'C28161'),
            containsPair(
              'system',
              'http://ncicb.nci.nih.gov/xml/owl/EVS/Thesaurus.owl',
            ),
          ),
        ),
      );
      expect(imms[1]['site']['coding'][0], {
        'system': 'http://terminology.hl7.org/CodeSystem/v2-0163',
        'code': 'RT',
        'display': 'Right Thigh',
      });
    });

    test('patient demographics and race', () {
      final p = _all(r, 'Patient').single;
      expect(p['birthDate'], '2011-04-11');
      expect(p['gender'], 'male');
      expect(p['name'][0]['family'], 'Patient');
      // PID-10 1002-5 HL70005: the CDC race code under CDCREC's OID.
      final race =
          (p['extension'] as List).firstWhere(
                (e) => (e as Map)['url'].toString().endsWith('us-core-race'),
              )
              as Map;
      expect(
        race['extension'][0]['valueCoding']['system'],
        'urn:oid:2.16.840.1.113883.6.238',
      );
    });

    test('OBX stay Observations; the VIS bar code is coded', () {
      final obs = _all(r, 'Observation');
      expect(obs, hasLength(6));
      final elig = obs.firstWhere(
        (o) => o['code']['coding'][0]['code'] == '64994-7',
      );
      expect(elig['valueCodeableConcept']['coding'][0], {
        'system': 'http://terminology.hl7.org/CodeSystem/v2-0064',
        'code': 'V02',
        'display': 'Medicaid',
      });
      // cdcgs1vis codes are PHIN VADS value set 2.16.840.1.114222.4.11.6041
      // "VIS Bar Codes (IIS)", system urn:oid:2.16.840.1.114222.4.5.307
      // (read 2026-12-24 in us.cdc.phinvads 0.12.0). OpenEvidence A7: keep
      // the VIS bar code as a coding, its system by the A1 rule (a PHIN
      // VADS OID).
      final vis = obs.firstWhere(
        (o) => o['code']['coding'][0]['code'] == '69764-9',
      );
      expect(vis['valueCodeableConcept'], {
        'coding': [
          {
            'system': 'urn:oid:2.16.840.1.114222.4.5.307',
            'code': '253088698300026411121116',
            'display': 'Multivaccine VIS',
          },
        ],
      });
    });

    test('a malformed MSH-7 leaves recorded absent with a reason', () {
      // MSH-7 201201130000-500 has a three-digit zone, which DTM's +/-ZZZZ
      // does not allow. OpenEvidence A5: Provenance.recorded is required, so
      // it carries a data-absent-reason; "error" is ours for a value that is
      // not a version 2 date at all.
      final issues = _issues(r);
      expect(issues, contains(contains('MSH-7')));
      expect(
        issues,
        isNot(contains(contains('Provenance.recorded is required'))),
      );
      final source = _all(r, 'Provenance').firstWhere(
        (p) => p.containsKey('_recorded'),
      );
      expect(source['_recorded']['extension'][0]['valueCode'], 'error');
    });

    test('historical doses get no order; given doses a completed one', () {
      // OpenEvidence N6: no ServiceRequest for RXA-9 01 to 08. A6: RXA-20 CP
      // gives ServiceRequest.status completed. The first ORDER is 01.
      final orders = _all(r, 'ServiceRequest');
      expect(orders, hasLength(2));
      expect([for (final o in orders) o['status']], ['completed', 'completed']);
    });
  });

  group('rules', () {
    test('XPN.11 empty: order G, prefix given middle family suffix', () {
      // HL7 table 0444 G: "Prefix Given Middle Family Suffix" (read
      // 2026-12-24 from CodeSystem-v2-0444.json, hl7.terminology 7.5.0).
      final r = _convert(
        _vxu(pid: 'PID|1||1^^^X^MR||Doe^Jane|Smith^Ann^L^Jr^Dr|20200101|F'),
      );
      final p = _all(r, 'Patient').single;
      final maiden =
          (p['extension'] as List).firstWhere(
                (e) => (e as Map)['url'].toString().endsWith(
                  'mothersMaidenName',
                ),
              )
              as Map;
      expect(maiden['valueString'], 'Dr Ann L Smith Jr');
    });

    test('a cellular phone is system phone, use mobile', () {
      // TelecommunicationEquipmentType CP gives contact-point-use mobile,
      // which is a use, not a system. PID-40 has no use of its own.
      final r = _convert(
        _vxu(
          pid:
              'PID|1||1^^^X^MR||Doe^Jane||20200101|F'
              '${'|' * 32}^^CP^^^404^5551234',
        ),
      );
      final t = _all(r, 'Patient').single['telecom'][0] as Map;
      expect(t['system'], 'phone');
      expect(t['use'], 'mobile');
    });

    test('a cellular phone is mobile over the field default', () {
      // PID-14 Phone Number - Business assigns use work "IF PID-14.2 IS NOT
      // VALUED". OpenEvidence A4: "A default inferred from the field should
      // not override an explicit CP."
      final r = _convert(
        _vxu(
          pid: 'PID|1||1^^^X^MR||Doe^Jane||20200101|F||||||^^CP^^^404^5551234',
        ),
      );
      final t = _all(r, 'Patient').single['telecom'][0] as Map;
      expect(t['use'], 'mobile');
    });

    test('an explicit XTN-2 use wins over the cellular default', () {
      // XTN-2 PRN, Primary Residence Number; HL7's
      // TelecommunicationUseCode map gives home. A4: "An explicit XTN-2 may
      // win as a local policy"; ours keeps the sender's use.
      final r = _convert(
        _vxu(
          pid:
              'PID|1||1^^^X^MR||Doe^Jane||20200101|F|||||^PRN^CP^^^404^5551234',
        ),
      );
      final t = _all(r, 'Patient').single['telecom'][0] as Map;
      expect(t['system'], 'phone');
      expect(t['use'], 'home');
    });

    test('Narrative.div is escaped XHTML, with a status', () {
      // R4 Narrative.div is type xhtml and Narrative.status is 1..1 (read
      // 2026-12-24 from StructureDefinition-Narrative.json, 4.0.1).
      final r = _convert(
        // \T\ is the version 2 escape for the subcomponent separator &.
        _vxu(
          extra:
              'PV1|1|O'
              '\r'
              r'PV2||||||||||||Check <up> \T\ go',
        ),
      );
      final text = _all(r, 'Encounter').single['text'] as Map;
      expect(
        text['div'],
        '<div xmlns="http://www.w3.org/1999/xhtml">Check &lt;up&gt; '
        '&amp; go</div>',
      );
      expect(text['status'], 'additional');
    });

    test(
      'a vocabulary row with no FHIR code leaves the value untranslated',
      () {
        // The Religion map has a row for AME with no FHIR code.
        final r = _convert(
          _vxu(
            pid:
                'PID|1||1^^^X^MR||Doe^Jane||20200101|F|||||||||'
                'AME^Methodist^HL70006',
          ),
        );
        final ext = (_all(r, 'Patient').single['extension'] as List)
            .cast<Map<dynamic, dynamic>>()
            .firstWhere(
              (e) => e['url'].toString().endsWith('patient-religion'),
            );
        expect(ext['valueCodeableConcept']['coding'][0], {
          'system': 'http://terminology.hl7.org/CodeSystem/v2-0006',
          'code': 'AME',
          'display': 'Methodist',
        });
      },
    );

    test('a local code is scoped to the sending facility', () {
      // Table 0396 L, "Local general code". OpenEvidence A7: "Scope local
      // "L" codes to the sending facility"; A1: a system with no registered
      // OID gets a URI the engine owns. MSH-4 is B.
      final r = _convert(
        _vxu(
          extra:
              'PV1|1|O||||||||||||||||||||||||||||||||||||Vegan^Vegan diet^L',
        ),
      );
      final enc = _all(r, 'Encounter').single;
      expect(enc['hospitalization']['dietPreference'][0], {
        'coding': [
          {
            'system':
                'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/v2-local/B/L',
            'code': 'Vegan',
            'display': 'Vegan diet',
          },
        ],
      });
    });

    test('a code whose system has no URI is kept as text only', () {
      // A table 0396 name that is neither known nor local: the guide
      // carries a code over only "If an appropriate uri is known for the
      // code system" (implementation_considerations.md, read 2026-12-24).
      final r = _convert(
        _vxu(
          extra:
              'PV1|1|O||||||||||||||||||||||||||||||||||||Vegan^Vegan diet^ZZZ',
        ),
      );
      final enc = _all(r, 'Encounter').single;
      expect(enc['hospitalization']['dietPreference'][0], {
        'text': 'Vegan diet',
      });
    });

    test('PV1-37 builds the discharge Location through DLD', () {
      // DLD[Location-Discharge] maps DLD.1 to Location.type.
      final r = _convert(
        _vxu(extra: 'PV1|1|I|||||||||||||||||||||||||||||||||||22&Homes&FDK'),
      );
      final enc = _all(r, 'Encounter').single;
      final loc = _byId(
        r,
        enc['hospitalization']['destination']['reference'] as String,
      );
      expect(loc['type'], [
        {'text': 'Homes'},
      ]);
    });

    test('PatientClass displays come from their shifted column', () {
      // PatientClass[EncounterClass] P: PRENC "pre-admission", v3-ActCode.
      final r = _convert(_vxu(extra: 'PV1|1|P'));
      expect(_all(r, 'Encounter').single['class'], {
        'system': 'http://terminology.hl7.org/CodeSystem/v3-ActCode',
        'code': 'PRENC',
        'display': 'pre-admission',
      });
    });

    test('ORC-1 businessEvent uses the table 0119 code system', () {
      // CodeSystem v2-0119's url is http://terminology.hl7.org/CodeSystem/
      // v2-0119 (read 2026-12-24 from CodeSystem-v2-0119.json, 7.5.0).
      final sr = _all(_convert(_vxu()), 'ServiceRequest').single;
      final ext = (sr['extension'] as List).single as Map;
      expect(
        ext['extension'][0]['valueCodeableConcept']['coding'][0]['system'],
        'http://terminology.hl7.org/CodeSystem/v2-0119',
      );
    });

    test('identical resources are written once', () {
      // Implementation Considerations, Common References: reuse resources
      // where possible (read 2026-12-24 from
      // implementation_considerations.md). MSH-4 B and RXA-11's facility B
      // build the same Organization.
      final r = _convert(
        _vxu(
          rxa:
              'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001'
              '||^^^B',
        ),
      );
      final named = [
        for (final o in _all(r, 'Organization'))
          if ((o['identifier'] as List?)?.first['value'] == 'B') o,
      ];
      expect(named, hasLength(1));
    });

    test('a decimal FHIR cannot hold is refused, not written', () {
      // FHIR R4 decimal pattern (read 2026-12-24 from
      // StructureDefinition-decimal.json, 4.0.1) allows no NaN.
      final r = _convert(
        _vxu(rxa: 'RXA|0|1|20200101||08^HepB^CVX|NaN|mL^^UCUM||00^New^NIP001'),
      );
      expect(_all(r, 'Immunization').single['doseQuantity']?['value'], isNull);
      expect(_issues(r), contains(contains('"NaN" is not a number')));
    });

    test('a code with no system and no text is kept as text', () {
      // "We strongly encourage the retention of the original v2 value"
      // (implementation_considerations.md, read 2026-12-24).
      final r = _convert(
        _vxu(extra: 'NK1|1|Doe^Sam|MTH^Mother^HL70063${'|' * 17}ara'),
      );
      expect(_all(r, 'RelatedPerson').single['communication'], [
        {
          'language': {'text': 'ara'},
        },
      ]);
    });

    test('a building is part of the facility', () {
      // PL[Location]'s comment row: "Bed to Room to Floor to Point of Core
      // to Building to Facility" (map file, commit 873b331b).
      final r = _convert(_vxu(extra: 'PV1|1|I|W^1^A^Fac^^^Bld^3'));
      String urlOf(String v) =>
          ((r.bundle['entry']! as List).singleWhere(
                    (e) =>
                        ((e as Map)['resource']['identifier'] as List?)
                            ?.first['value'] ==
                        v,
                  )
                  as Map)['fullUrl']
              as String;
      expect(_byId(r, urlOf('Bld'))['partOf'], {'reference': urlOf('Fac')});
    });

    test('PV1-11 classification is coded in its own code system', () {
      // subject-locationClassification binds a value set whose code system
      // http://hl7.org/fhir/subject-locationClassification holds "temporary"
      // (read 2026-12-24 from hl7.fhir.uv.extensions.r4 5.4.1).
      final r = _convert(_vxu(extra: 'PV1|1|I|||||||||T1'));
      final loc = (_all(r, 'Encounter').single['location'] as List).single;
      expect(
        loc['extension'][0]['valueCodeableConcept']['coding'][0],
        {
          'code': 'temporary',
          'system': 'http://hl7.org/fhir/subject-locationClassification',
        },
      );
    });

    test('PV1-42 pending location is reserved', () {
      // HL7's PV1[Encounter] PV1-42 rows: the location, status "reserved".
      final r = _convert(_vxu(extra: 'PV1|1|I${'|' * 40}R1'));
      final loc = (_all(r, 'Encounter').single['location'] as List).single;
      expect(loc['status'], 'reserved');
      expect(loc['location']['reference'], isA<String>());
    });
  });
}

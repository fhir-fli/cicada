// OpenEvidence's 2026-12-24 rulings on the version 2 conversion
// (cicada_generator/lib/crosswalk/oe_answers/v2-mapping-2026-12-24.md, items
// A1-A10 and N1-N75), one test or more per item the converter applies. Each
// test names its item; the expected values come from the ruling and the
// specification it points to, never from what the code writes.
// The tests walk decoded Bundle JSON, whose values are dynamic.
// ignore_for_file: avoid_dynamic_calls

import 'package:cicada_v2/src/cdc_observation_codes.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:test/test.dart';

ConversionResult _convert(
  String message, {
  bool sftIsOriginalSource = true,
  Map<String, String> assigningAuthoritySystems = const {},
}) {
  var n = 0;
  return V2ToFhir(
    clock: () => DateTime.utc(2026, 12, 24, 12),
    newId: () => 'id-${++n}',
    sftIsOriginalSource: sftIsOriginalSource,
    assigningAuthoritySystems: assigningAuthoritySystems,
  ).convert(message);
}

List<Map<String, dynamic>> _all(ConversionResult r, String type) => [
  for (final e in r.bundle['entry']! as List)
    if ((e as Map)['resource']['resourceType'] == type)
      (e['resource'] as Map).cast<String, dynamic>(),
];

List<String> _issues(ConversionResult r) => [for (final i in r.issues) '$i'];

const _msh = r'MSH|^~\&|A|B|C|D|20200101120000+0000||VXU^V04^VXU_V04|1|P|2.5.1';
const _pid = 'PID|1||1^^^X^MR||Doe^Jane||20200101|F';
const _rxa = 'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001';

String _msg(List<String> segments) => segments.join('\r');

/// One ORDER group: ORC, [between], RXA, [after].
List<String> _order({
  String orc = 'ORC|RE||1^X',
  List<String> between = const [],
  String rxa = _rxa,
  List<String> after = const [],
}) => [orc, ...between, rxa, ...after];

void main() {
  group('A1 RXA-9 information source', () {
    test('a historical source is coded in NIP001 PHIN VADS system', () {
      // NIP001 is urn:oid:2.16.840.1.114222.4.5.293, the system of PHIN
      // VADS value set 2.16.840.1.113883.3.88.12.80.39.
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(
            rxa: 'RXA|0|1|20200101||08^HepB^CVX|999|||01^Historical^NIP001',
          ),
        ]),
      );
      final imm = _all(r, 'Immunization').single;
      expect(imm['primarySource'], isFalse);
      expect(imm['reportOrigin']['coding'][0], {
        'system': 'urn:oid:2.16.840.1.114222.4.5.293',
        'code': '01',
        'display': 'Historical',
      });
    });
  });

  group('A2 partial dose', () {
    test('RXA-20 PA is completed, subpotent, reason partial', () {
      // R4 immunization-subpotent-reason partial (4.0.1 package).
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(rxa: '$_rxa|||||||||||PA'),
        ]),
      );
      final imm = _all(r, 'Immunization').single;
      expect(imm['status'], 'completed');
      expect(imm['isSubpotent'], isTrue);
      expect(imm['subpotentReason'], [
        {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/'
                  'immunization-subpotent-reason',
              'code': 'partial',
              'display': 'Partial Dose',
            },
          ],
        },
      ]);
    });

    test('RXA-20 CP is not subpotent', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(rxa: '$_rxa|||||||||||CP'),
        ]),
      );
      final imm = _all(r, 'Immunization').single;
      expect(imm.containsKey('isSubpotent'), isFalse);
    });
  });

  group('A3 ethnicity from HL7 table 0189', () {
    Map<String, dynamic> ethnicity(String pid22) {
      final r = _convert(
        _msg([
          _msh,
          'PID|1||1^^^X^MR||Doe^Jane||20200101|F${'|' * 14}$pid22',
          ..._order(),
        ]),
      );
      return (_all(r, 'Patient').single['extension'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere(
            (e) => e['url'].toString().endsWith('us-core-ethnicity'),
          );
    }

    test('N with no display gets its CDC code and display as text', () {
      // US Core 3.0.0 us-core-ethnicity: text is 1..1.
      expect(ethnicity('N^^HL70189')['extension'], [
        {
          'url': 'ombCategory',
          'valueCoding': {
            'system': 'urn:oid:2.16.840.1.113883.6.238',
            'code': '2186-5',
            'display': 'Not Hispanic or Latino',
          },
        },
        {'url': 'text', 'valueString': 'Not Hispanic or Latino'},
      ]);
    });

    test('U is text only', () {
      expect(ethnicity('U^Unknown^HL70189')['extension'], [
        {'url': 'text', 'valueString': 'Unknown'},
      ]);
    });
  });

  group('A5 Provenance.recorded without seconds', () {
    test('zero-filled occurredDateTime and a data-absent-reason', () {
      // R4 dateTime: seconds "may be zero-filled"; an instant has no such
      // allowance. data-absent-reason not-permitted.
      final r = _convert(
        _msg([
          r'MSH|^~\&|A|B|C|D|202001011230+0000||VXU^V04^VXU_V04|1|P|2.5.1',
          _pid,
          ..._order(),
        ]),
      );
      final source = _all(r, 'Provenance').firstWhere(
        (p) => (p['activity']['coding'][0] as Map)['code'] == null,
      );
      expect(source['occurredDateTime'], '2020-01-01T12:30:00Z');
      expect(source.containsKey('recorded'), isFalse);
      expect(source['_recorded'], {
        'extension': [
          {
            'url': 'http://hl7.org/fhir/StructureDefinition/data-absent-reason',
            'valueCode': 'not-permitted',
          },
        ],
      });
      expect(
        _issues(r),
        isNot(contains(contains('Provenance.recorded is required'))),
      );
    });
  });

  group('A5 Provenance.recorded for other times', () {
    for (final (msh7, occurred) in const [
      ('20200101', '2020-01-01'),
      // No zone: R4 dateTime needs one with a time, so the date is kept.
      ('20200101123045', '2020-01-01'),
      ('2020010112+0000', '2020-01-01'),
    ]) {
      test('MSH-7 $msh7 gives occurredDateTime $occurred', () {
        final r = _convert(
          _msg([
            'MSH|^~\\&|A|B|C|D|$msh7||VXU^V04^VXU_V04|1|P|2.5.1',
            _pid,
            ..._order(),
          ]),
        );
        final source = _all(r, 'Provenance').firstWhere(
          (p) => p.containsKey('_recorded'),
        );
        expect(source['occurredDateTime'], occurred);
        expect(
          source['_recorded']['extension'][0]['valueCode'],
          'not-permitted',
        );
        expect(
          _issues(r),
          isNot(contains(contains('Provenance.recorded is required'))),
        );
      });
    }
  });

  group('A6 ServiceRequest.status from RXA-20', () {
    for (final (rxa20, status) in const [
      ('CP', 'completed'),
      ('PA', 'completed'),
      ('RE', 'unknown'),
      ('NA', 'unknown'),
    ]) {
      test('RXA-20 $rxa20 gives $status', () {
        final r = _convert(
          _msg([
            _msh,
            _pid,
            ..._order(rxa: '$_rxa|||||||||||$rxa20'),
          ]),
        );
        expect(_all(r, 'ServiceRequest').single['status'], status);
      });
    }
  });

  group('A8 codes with no system', () {
    test('an OBX-3 code on the CDC list is LOINC, reported inferred', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(after: ['OBX|1|CE|30945-0^Contraindication|1|91930004']),
        ]),
      );
      final obs = _all(r, 'Observation').single;
      expect(obs['code']['coding'][0], {
        'system': 'http://loinc.org',
        'code': '30945-0',
        'display': 'Contraindication',
      });
      expect(_issues(r), contains(contains('LOINC inferred')));
    });

    test('an OBX-3 code with a bad check digit stays text', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(after: ['OBX|1|CE|30945-1^Contraindication|1|91930004']),
        ]),
      );
      expect(_all(r, 'Observation').single['code'], {
        'text': 'Contraindication',
      });
    });

    test('an RXA-5 vaccine code with no system is an error', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(rxa: 'RXA|0|1|20200101||08^HepB|0.5|mL^^UCUM'),
        ]),
      );
      expect(
        r.issues.where((i) => i.error).map((i) => '$i'),
        contains(contains('RXA-5 vaccine code "08" has no coding system')),
      );
    });

    test('LOINC check digits of the CDC list', () {
      // Every code of CDC table NIP003 is a real LOINC code, so each check
      // digit must pass; changing it must fail.
      for (final c in cdcObservationLoincCodes) {
        expect(isValidLoinc(c), isTrue, reason: c);
        final d = int.parse(c.substring(c.length - 1));
        final wrong = '${c.substring(0, c.length - 1)}${(d + 1) % 10}';
        expect(isValidLoinc(wrong), isFalse, reason: wrong);
      }
      expect(cdcObservationLoincCodes, hasLength(28));
    });
  });

  group('A9 merging', () {
    test('two identical doses stay two Immunizations', () {
      final r = _convert(
        _msg([_msh, _pid, ..._order(), ..._order()]),
      );
      expect(_all(r, 'Immunization'), hasLength(2));
    });

    test('a clinician with only a name is not merged', () {
      const rxa =
          'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001'
          '|^Nurse^Ann';
      final r = _convert(
        _msg([_msh, _pid, ..._order(rxa: rxa), ..._order(rxa: rxa)]),
      );
      expect(_all(r, 'Practitioner'), hasLength(2));
    });

    test('a clinician with an identifier and authority is merged', () {
      const rxa =
          'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001'
          '|77^Nurse^Ann^^^^^^DCS';
      final r = _convert(
        _msg([_msh, _pid, ..._order(rxa: rxa), ..._order(rxa: rxa)]),
      );
      expect(_all(r, 'Practitioner'), hasLength(1));
    });
  });

  group('N2, N3 SFT', () {
    const sft = 'SFT|Acme^L|1.0|EHR|42';
    // The Device SFT[Device] builds carries SFT-1's organization name as
    // its manufacturer.
    List<Map<String, dynamic>> software(ConversionResult r) => [
      for (final d in _all(r, 'Device'))
        if (d['manufacturer'] == 'Acme') d,
    ];
    // The role of the Provenance entity naming the SFT Device: HL7's VXU
    // map gives "source" when SFT represents the original source system and
    // "derivation" when it does not.
    List<String> roles(ConversionResult r) {
      final id = 'urn:uuid:${software(r).single['id']}';
      return [
        for (final p in _all(r, 'Provenance'))
          for (final e in (p['entity'] as List?) ?? const [])
            if ((e as Map)['what']['reference'] == id) e['role'] as String,
      ];
    }

    test('by default SFT is the source system', () {
      final r = _convert(_msg([_msh, sft, _pid, ..._order()]));
      expect(roles(r), ['source']);
    });

    test('set per sender, SFT is not the source system', () {
      final r = _convert(
        _msg([_msh, sft, _pid, ..._order()]),
        sftIsOriginalSource: false,
      );
      expect(roles(r), ['derivation']);
    });
  });

  group('N5 Encounter', () {
    test('an Encounter whose class cannot be filled is not written', () {
      final r = _convert(_msg([_msh, _pid, 'PV1|1|', ..._order()]));
      expect(_all(r, 'Encounter'), isEmpty);
    });

    test('an outpatient visit is written', () {
      final r = _convert(_msg([_msh, _pid, 'PV1|1|O', ..._order()]));
      expect(_all(r, 'Encounter'), hasLength(1));
    });
  });

  group('N15, N39 Social Security number', () {
    test('PID-19 is not converted', () {
      final r = _convert(
        _msg([
          _msh,
          'PID|1||1^^^X^MR||Doe^Jane||20200101|F|||||||||||123456789',
          ..._order(),
        ]),
      );
      expect(r.bundle.toString(), isNot(contains('123456789')));
      expect(_issues(r), contains(contains('Social Security number')));
    });
  });

  group('N15 Social Security number in an identifier list', () {
    test('a PID-3 repetition typed SS is not converted', () {
      final r = _convert(
        _msg([
          _msh,
          'PID|1||1^^^X^MR~123456789^^^SSA^SS||Doe^Jane||20200101|F',
          ..._order(),
        ]),
      );
      expect(r.bundle.toString(), isNot(contains('123456789')));
      final ids = _all(r, 'Patient').single['identifier'] as List;
      expect([for (final i in ids) (i as Map)['value']], ['1']);
    });
  });

  group('N29-N37 ORC-4 by version', () {
    test('from 2.8 ORC-4 is EIP even without subcomponents', () {
      // HL7 v2.8 chapter 4, read 2026-12-24 at hl7.eu: "4.5.1.4 ORC-4
      // Placer Group Number (EIP)". EIP.2 is the filler's identifier.
      final r = _convert(
        _msg([
          r'MSH|^~\&|A|B|C|D|20200101120000+0000||VXU^V04^VXU_V04|1|P|2.8',
          _pid,
          ..._order(orc: 'ORC|RE||1^X|G1^SYS'),
        ]),
      );
      final ids =
          (_all(r, 'ServiceRequest').single['identifier'] as List)
              .cast<Map<dynamic, dynamic>>();
      final fgn = ids.where(
        (i) => i['type']['coding'][0]['code'] == 'FGN',
      );
      expect([for (final i in fgn) i['value']], ['SYS']);
    });

    test('in 2.5.1 a subcomponent in ORC-4 is malformed', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(orc: 'ORC|RE||1^X|7&A^9&B'),
        ]),
      );
      expect(
        r.issues.where((i) => i.error).map((i) => '$i'),
        contains(contains('ORC-4 carries subcomponents')),
      );
    });
  });

  group('N42, N46, N48 PRT-2', () {
    String prt(String action) =>
        'PRT||$action||AP^Administering Provider^HL70443|77^Nurse^Ann';

    for (final code in const ['DE', 'UN']) {
      test('PRT-2 $code (table 0287) writes no participation', () {
        final r = _convert(
          _msg([
            _msh,
            _pid,
            ..._order(between: [prt(code)]),
          ]),
        );
        expect(_all(r, 'PractitionerRole'), isEmpty);
      });
    }

    test('PRT-2 D writes no participation', () {
      final add = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(between: [prt('A')]),
        ]),
      );
      final del = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(between: [prt('D')]),
        ]),
      );
      expect(_all(add, 'PractitionerRole'), isNotEmpty);
      expect(_all(del, 'PractitionerRole'), isEmpty);
      expect(_issues(del), contains(contains('PRT-2 D')));
    });
  });

  group('N44 UDI', () {
    String device(String prt10) =>
        'PRT||A||EQUIP^Equipment^HL70443||||||$prt10';
    // The Device the Observation names (OBSERVATION.PRT: Observation[1]
    // .device).
    Map<String, dynamic> prtDevice(ConversionResult r) {
      final ref = _all(r, 'Observation').single['device']['reference'];
      return _all(r, 'Device').singleWhere((d) => 'urn:uuid:${d['id']}' == ref);
    }

    test('"(01)" text is a UDI carrier', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(
            after: [
              'OBX|1|CE|30945-0^Contraindication^LN|1|91930004^x^SCT',
              device('(01)00312345678901'),
            ],
          ),
        ]),
      );
      final d = prtDevice(r);
      expect(d['udiCarrier'], [
        {'deviceIdentifier': '(01)00312345678901'},
      ]);
      expect(d.containsKey('identifier'), isFalse);
    });

    test('a UDI issuer as the EI assigning authority is a UDI carrier', () {
      // R4 Device.udiCarrier.issuer names GS1, HIBCC and ICCBBA.
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(
            after: [
              'OBX|1|CE|30945-0^Contraindication^LN|1|91930004^x^SCT',
              device('00312345678901^GS1'),
            ],
          ),
        ]),
      );
      expect(prtDevice(r).containsKey('udiCarrier'), isTrue);
    });

    test('other text is an identifier', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(
            after: [
              'OBX|1|CE|30945-0^Contraindication^LN|1|91930004^x^SCT',
              device('SN-555'),
            ],
          ),
        ]),
      );
      final d = prtDevice(r);
      expect(d.containsKey('udiCarrier'), isFalse);
      expect(d['identifier'][0]['value'], 'SN-555');
    });
  });

  group('N55, N56, N68-N73 assigning authority', () {
    Map<String, dynamic> nurse(ConversionResult r) =>
        _all(r, 'Practitioner').single;
    String rxa(String xcn9) =>
        'RXA|0|1|20200101||08^HepB^CVX|0.5|mL^^UCUM||00^New^NIP001'
        '|77^Nurse^Ann^^^^^^$xcn9';

    test('a name alone is an organization', () {
      final r = _convert(_msg([_msh, _pid, ..._order(rxa: rxa('DCS'))]));
      final id = nurse(r)['identifier'][0] as Map;
      expect(id.containsKey('system'), isFalse);
      expect(id.containsKey('assigner'), isTrue);
    });

    test('a typed universal ID is the system', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(rxa: rxa('&2.16.840.1.113883.4.6&ISO')),
        ]),
      );
      final id = nurse(r)['identifier'][0] as Map;
      expect(id['system'], 'urn:oid:2.16.840.1.113883.4.6');
      expect(id.containsKey('assigner'), isFalse);
    });

    test('a name with a typed universal ID is both', () {
      // N55: "Both may be written".
      final r = _convert(
        _msg([
          _msh,
          'PID|1||1^^^MYREG&2.16.840.1.113883.19&ISO^MR||Doe^Jane||20200101|F',
          ..._order(),
        ]),
      );
      final id = (_all(r, 'Patient').single['identifier'] as List)
          .cast<Map<dynamic, dynamic>>()
          .firstWhere((i) => i['value'] == '1');
      expect(id['system'], 'urn:oid:2.16.840.1.113883.19');
      expect(id.containsKey('assigner'), isTrue);
    });

    for (final hd in const [
      '&reg.example.org&DNS',
      '&ABC123',
      '&2.16.840.1.113883.19&L',
    ]) {
      test(
        'a universal ID the ruling does not place ($hd) is the assigner',
        () {
          final r = _convert(
            _msg([
              _msh,
              'PID|1||1^^^$hd^MR||Doe^Jane||20200101|F',
              ..._order(),
            ]),
          );
          final id = (_all(r, 'Patient').single['identifier'] as List)
              .cast<Map<dynamic, dynamic>>()
              .firstWhere((i) => i['value'] == '1');
          expect(id.containsKey('system'), isFalse);
          expect(id.containsKey('assigner'), isTrue);
        },
      );
    }

    test('a configured name is the system', () {
      final r = _convert(
        _msg([_msh, _pid, ..._order(rxa: rxa('NPI'))]),
        assigningAuthoritySystems: const {
          'NPI': 'http://hl7.org/fhir/sid/us-npi',
        },
      );
      final id = nurse(r)['identifier'][0] as Map;
      expect(id['system'], 'http://hl7.org/fhir/sid/us-npi');
      expect(id.containsKey('assigner'), isFalse);
    });

    test('a patient identifier with a typed universal ID', () {
      // CX.4 to system, "IF CX.4 IN …identifier-registry.html".
      final r = _convert(
        _msg([
          _msh,
          'PID|1||1^^^&2.16.840.1.113883.19&ISO^MR||Doe^Jane||20200101|F',
          ..._order(),
        ]),
      );
      final id = (_all(r, 'Patient').single['identifier'] as List)
          .cast<Map<dynamic, dynamic>>()
          .firstWhere((i) => i['value'] == '1');
      expect(id['system'], 'urn:oid:2.16.840.1.113883.19');
      expect(id.containsKey('assigner'), isFalse);
    });
  });

  group('N57-N63 zero', () {
    test('a zero length of stay is reported, not an error', () {
      final r = _convert(
        _msg([_msh, _pid, 'PV1|1|O', 'PV2|||||||||||0', ..._order()]),
      );
      expect(_issues(r), contains(contains('zero')));
      expect(r.issues.where((i) => i.error && '$i'.contains('zero')), isEmpty);
    });
  });

  group('N64-N67 TQ.3', () {
    test('D5 is a five-day bounds duration in UCUM', () {
      // HL7 v2.5.1 2.A.1.76.3: D days.
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(orc: 'ORC|RE||1^X||||^^D5'),
        ]),
      );
      final sr = _all(r, 'ServiceRequest').single;
      // R4 drt-1: "There SHALL be a code if there is a value".
      expect(sr['occurrenceTiming']['repeat']['boundsDuration'], {
        'value': 5,
        'unit': 'd',
        'system': 'http://unitsofmeasure.org',
        'code': 'd',
      });
    });

    test('X3 is not a duration', () {
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(orc: 'ORC|RE||1^X||||^^X3'),
        ]),
      );
      final sr = _all(r, 'ServiceRequest').single;
      expect(sr.containsKey('occurrenceTiming'), isFalse);
    });
  });

  group('RXA-21 action code', () {
    test('D is entered-in-error', () {
      // HL7's RXA[Immunization] map: RXA-21 D gives status
      // entered-in-error.
      final r = _convert(
        _msg([
          _msh,
          _pid,
          ..._order(rxa: '$_rxa|||||||||||CP|D'),
        ]),
      );
      expect(_all(r, 'Immunization').single['status'], 'entered-in-error');
    });
  });
}

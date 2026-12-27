// CDC's patient-level OBX turned into the records the forecaster reads, each
// assertion from CDC's table NIP003 and OpenEvidence's ruling of 2026-12-22
// (cicada_generator/lib/crosswalk/oe_answers/v2-condition-codes-2026-12-22.md),
// cited by item. The last group runs whole messages through the service and
// the forecaster.
// HL7 text is joined with no space between pieces, which is the format.
// ignore_for_file: missing_whitespace_between_adjacent_strings
// A segment's text is split across lines.
// ignore_for_file: no_adjacent_strings_in_list
// The tests walk decoded JSON, whose values are dynamic.
// ignore_for_file: avoid_dynamic_calls

import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/cdc_records.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

const _msh =
    r'MSH|^~\&|EHR|CLINIC|CICADA|CICADA|20240115||VXU^V04^VXU_V04|m1|P|2.5.1'
    '|||ER|AL|||||Z22^CDCPHINVS';
const _pid = 'PID|1||P1^^^CLINIC^MR||Doe^Jane||20231115|F';
const _placeholder =
    'ORC|RE||9999^CLINIC\r'
    'RXA|0|1|20240115|20240115|998^No vaccine administered^CVX|999'
    '||||||||||||||NA';

String _vxu(List<String> segments) => [_msh, _pid, ...segments].join('\r');

CdcRecords _records(String text) {
  var n = 0;
  final bundle = V2ToFhir(newId: () => 'id-${++n}').convert(text).bundle;
  return cdcRecords(V2Message.parse(text), bundle);
}

Map<String, dynamic> _only(CdcRecords r) {
  expect(r.notes, isEmpty);
  return r.resources.single.cast<String, dynamic>();
}

void main() {
  group('the five questions', () {
    test('30945-0 is a Condition coded with the answer, dated by OBX-14', () {
      // A13-A21 rule on the answer codes; the record is the answer itself.
      final c = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
                '91930004^Allergy to eggs^SCT||||||F|||20231201',
          ]),
        ),
      );
      expect(c['resourceType'], 'Condition');
      expect(c['code']['coding'][0], {
        'system': 'http://snomed.info/sct',
        'code': '91930004',
        'display': 'Allergy to eggs',
      });
      expect(c['onsetDateTime'], '2023-12-01');
      expect(c['clinicalStatus']['coding'][0]['code'], 'active');
      expect(c.containsKey('abatementDateTime'), isFalse);
    });

    test('R3: with no OBX-14 the start is the message date (MSH-7)', () {
      final c = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
                'VXC21^Previous history of intussusception^CDCPHINVS||||||F',
          ]),
        ),
      );
      expect(c['onsetDateTime'], '2024-01-15');
    });

    test('R1: effective and expiration dates pair by sub-ID', () {
      final r = _records(
        _vxu([
          _placeholder,
          'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
              'VXC23^current fever^CDCPHINVS||||||F',
          'OBX|2|DT|30946-8^Contraindication effective date^LN|1|'
              '20240110||||||F',
          'OBX|3|DT|30944-3^Contraindication expiration date^LN|1|'
              '20240201||||||F',
          'OBX|4|CE|30945-0^Vaccination contraindication^LN|2|'
              'VXC21^Previous history of intussusception^CDCPHINVS||||||F',
        ]),
      );
      expect(r.notes, isEmpty);
      expect(r.resources, hasLength(2));
      final fever = r.resources[0].cast<String, dynamic>();
      expect(fever['onsetDateTime'], '2024-01-10');
      expect(fever['abatementDateTime'], '2024-02-01');
      // con-4: an abated Condition is inactive, resolved or in remission.
      expect(fever['clinicalStatus']['coding'][0]['code'], 'inactive');
      // Sub-ID 2 is another condition: the dates are not its own.
      final other = r.resources[1].cast<String, dynamic>();
      expect(other['onsetDateTime'], '2024-01-15');
      expect(other.containsKey('abatementDateTime'), isFalse);
      // The two dates are read, not left as Observations.
      expect(r.replaced, hasLength(4));
    });

    test('R2: a reaction under a dose is an allergy to that vaccine', () {
      final a = _only(
        _records(
          _vxu([
            'ORC|RE||1^CLINIC',
            'RXA|0|1|20231201|20231201|110^DTaP-HepB-IPV^CVX|0.5|mL^^UCUM'
                '||00^New^NIP001||||||||SKB^^MVX|||CP|A',
            'OBX|1|CE|31044-1^Reaction^LN|1|39579001^Anaphylaxis^SCT'
                '||||||F|||20231201',
          ]),
        ),
      );
      expect(a['resourceType'], 'AllergyIntolerance');
      expect(a['code']['coding'][0]['system'], 'http://hl7.org/fhir/sid/cvx');
      expect(a['code']['coding'][0]['code'], '110');
      expect(
        a['reaction'][0]['manifestation'][0]['coding'][0]['code'],
        '39579001',
      );
      expect(a['onsetDateTime'], '2023-12-01');
    });

    test('a reaction under the placeholder is a Condition (B8)', () {
      final c = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|31044-1^Reaction^LN|1|'
                'VXC15^Intussusception within 30 days of dose^CDCPHINVS'
                '||||||F',
          ]),
        ),
      );
      expect(c['resourceType'], 'Condition');
      expect(c['code']['coding'][0]['code'], 'VXC15');
    });

    test('VXC15 under a rotavirus dose is still a Condition (B8)', () {
      // "B8 VXC15 -> 028, whatever the attached vaccine."
      final c = _only(
        _records(
          _vxu([
            'ORC|RE||1^CLINIC',
            'RXA|0|1|20240101|20240101|116^Rotavirus^CVX|2|mL^^UCUM'
                '||00^New^NIP001||||||||MSD^^MVX|||CP|A',
            'OBX|1|CE|31044-1^Reaction^LN|1|'
                'VXC15^Intussusception within 30 days of dose^CDCPHINVS'
                '||||||F',
          ]),
        ),
      );
      expect(c['resourceType'], 'Condition');
      expect(c['code']['coding'][0]['code'], 'VXC15');
    });

    test('59784-9 is a Condition coded with the disease', () {
      final c = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|59784-9^Disease with presumed immunity^LN|1|'
                '38907003^Varicella^SCT||||||F',
          ]),
        ),
      );
      expect(c['resourceType'], 'Condition');
      expect(c['code']['coding'][0]['code'], '38907003');
    });

    test('75505-8 is a final Observation coded with the result', () {
      final o = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|75505-8^Serological evidence of immunity^LN|1|'
                '278971009^Hepatitis A immune^SCT||||||F|||20231101',
          ]),
        ),
      );
      expect(o['resourceType'], 'Observation');
      expect(o['status'], 'final');
      expect(o['code']['coding'][0]['code'], '278971009');
      expect(o['effectiveDateTime'], '2023-11-01');
    });

    test('59785-6 is a Condition coded with the answer', () {
      final c = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|59785-6^Special indication^LN|1|'
                'VXC7^Rabies exposure in previous 10 days^CDCPHINVS||||||F',
          ]),
        ),
      );
      expect(c['resourceType'], 'Condition');
      expect(c['code']['coding'][0]['code'], 'VXC7');
    });

    test('other OBX stay the Observations HL7 made', () {
      final r = _records(
        _vxu([
          _placeholder,
          'OBX|1|CE|72166-2^Tobacco smoking status^LN|1|'
              '77176002^Smoker^SCT||||||F',
        ]),
      );
      expect(r.resources, isEmpty);
      expect(r.replaced, isEmpty);
    });
  });

  group('the local pairing rule', () {
    test('an allergy and its reaction in one sub-ID are one allergy', () {
      final a = _only(
        _records(
          _vxu([
            _placeholder,
            'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
                '294847001^Gelatin allergy^SCT||||||F',
            'OBX|2|CE|31044-1^Reaction^LN|1|39579001^Anaphylaxis^SCT'
                '||||||F',
          ]),
        ),
      );
      expect(a['resourceType'], 'AllergyIntolerance');
      expect(a['code']['coding'][0]['code'], '294847001');
      expect(
        a['reaction'][0]['manifestation'][0]['coding'][0]['code'],
        '39579001',
      );
    });

    test('in different sub-IDs they stay two Conditions', () {
      final r = _records(
        _vxu([
          _placeholder,
          'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
              '294847001^Gelatin allergy^SCT||||||F',
          'OBX|2|CE|31044-1^Reaction^LN|2|39579001^Anaphylaxis^SCT||||||F',
        ]),
      );
      expect(
        [for (final x in r.resources) x['resourceType']],
        ['Condition', 'Condition'],
      );
    });
  });

  group('through the service and the forecaster', () {
    Parameters forecast(List<String> segments) {
      final service = V2Service();
      final ack = service.handle(_vxu(segments));
      expect(ack, contains('MSA|AA|m1'));
      final stored = service.patient((
        id: 'P1',
        authority: 'CLINIC',
        type: 'MR',
      ))!;
      return forecastFromParameters(
        parametersFor(stored, DateTime.utc(2024, 1, 15)),
      );
    }

    ImmunizationRecommendationRecommendation group(Parameters p, String g) {
      for (final x in p.parameter!) {
        final r = x.resource;
        if (r is! ImmunizationRecommendation) continue;
        for (final rec in r.recommendation) {
          if (rec.targetDisease?.text?.valueString == g) return rec;
        }
      }
      throw StateError('no $g recommendation');
    }

    String status(ImmunizationRecommendationRecommendation r) => r
        .forecastStatus
        .coding!
        .firstWhere(
          (c) =>
              c.system?.valueString ==
              'http://hl7.org/fhir/us/immds/CodeSystem/ForecastStatus',
        )
        .code
        .toString();

    test('VXC21 history of intussusception contraindicates rotavirus', () {
      // A5: VXC21 -> 028, the rotavirus contraindication.
      expect(
        status(
          group(
            forecast([
              _placeholder,
              'OBX|1|CE|30945-0^Vaccination contraindication^LN|1|'
                  'VXC21^Previous history of intussusception^CDCPHINVS'
                  '||||||F',
            ]),
            'Rotavirus',
          ),
        ),
        'contraindicated',
      );
    });

    test('without it rotavirus is due', () {
      expect(
        status(group(forecast([_placeholder]), 'Rotavirus')),
        'notComplete',
      );
    });

    test('R2: anaphylaxis after DTaP-HepB-IPV stops each component', () {
      // "A combination CVX gives the 'after previous dose' observation for
      // every component antigen."
      final p = forecast([
        'ORC|RE||1^CLINIC',
        'RXA|0|1|20240115|20240115|110^DTaP-HepB-IPV^CVX|0.5|mL^^UCUM'
            '||00^New^NIP001||||||||SKB^^MVX|||CP|A',
        'OBX|1|CE|31044-1^Reaction^LN|1|39579001^Anaphylaxis^SCT'
            '||||||F|||20240115',
      ]);
      for (final g in ['DTaP/Tdap/Td', 'HepB', 'Polio']) {
        expect(status(group(p, g)), 'contraindicated', reason: g);
      }
    });

    test('hepatitis A immune by serology: no hepatitis A dose', () {
      // D1-D6: yes.
      expect(
        status(
          group(
            forecast([
              _placeholder,
              'OBX|1|CE|75505-8^Serological evidence of immunity^LN|1|'
                  '278971009^Hepatitis A immune^SCT||||||F|||20231101',
            ]),
            'HepA',
          ),
        ),
        'immune',
      );
    });
  });
}

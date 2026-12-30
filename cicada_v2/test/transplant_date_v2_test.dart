// A stem cell transplant sent by HL7 version 2: what dates it.
// OpenEvidence 2026-12-29 (cicada_generator/lib/crosswalk/oe_answers/
// undated-transplant-hib-2026-12-29.md): "Code recorded less than 6 months
// ago, or its date is unknown: give no firm due date", and a note "in every
// undated case".
import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:test/test.dart';

const _cdsi =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';
const _contra = '30945-0^Vaccination contraindication^LN';

String _dose(String date) => [
  'ORC|RE||$date-48^CLINIC',
  [
    'RXA|0|1|$date|$date|48^Hib^CVX|999|||01^Historical^NIP001',
    '|||||||PMC^^MVX|||CP|A',
  ].join('|'),
].join('\r');

String _obx(int n, String value, [String date = '']) =>
    'OBX|$n|CE|$_contra|$n|$value||||||F|||$date';

ForecastResult _forecast(
  String sent,
  List<String> obx, {
  String system = _cdsi,
}) {
  final service = V2Service(
    converter: V2ToFhir(localCodingSystems: {'99CDSI': system}),
  );
  final msh = [
    r'MSH|^~\&|EHR|CLINIC|CICADA|CICADA',
    sent,
    '',
    'VXU^V04^VXU_V04|m1|P|2.5.1|||ER|AL|||||Z22^CDCPHINVS',
  ].join('|');
  final none = [
    'RXA|0|1',
    sent,
    sent,
    '998^No vaccine administered^CVX|999||||||||||||||NA',
  ].join('|');
  final ack = service.handle(
    [
      msh,
      'PID|1||P1^^^CLINIC^MR||Doe^Jane||19800101|F',
      _dose('20240705'),
      _dose('20240805'),
      _dose('20240905'),
      'ORC|RE||9999^CLINIC',
      none,
      ...obx,
    ].join('\r'),
  );
  expect(ack, contains('MSA|AA'));
  final stored = service.patient((id: 'P1', authority: 'CLINIC', type: 'MR'))!;
  return evaluateForForecast(
    parametersFor(stored, DateTime.parse('2026-12-29')),
  );
}

VaccineGroupForecast _hib(ForecastResult r) =>
    r.vaccineGroupForecasts['Hib']!.singleWhere((f) => f.isRiskForecast);

int _valid(ForecastResult r) => r.agMap['Hib']!.groups.values
    .expand((g) => g.series)
    .singleWhere((s) => s.series.seriesName == 'Hib risk 3-dose series')
    .evaluatedDoses
    .where((d) => d.evalStatus == EvalStatus.valid)
    .length;

void main() {
  const recipient = '004^HSCT recipient^99CDSI';
  const date = '171^Date of HSCT^99CDSI';

  test('a transplant date answer with no date of its own is not dated by '
      'the message', () {
    for (final sent in ['20240820', '20261201']) {
      final r = _forecast(sent, [_obx(1, recipient), _obx(2, date)]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        isNull,
        reason: sent,
      );
      // The other address the engine reads CDSi codes under.
      expect(
        observationEventDate(
          _forecast(
            sent,
            [_obx(1, recipient), _obx(2, date)],
            system: 'https://www.cdc.gov/vaccines/programs/iis/cdsi.html',
          ).patient.observations.observation,
          '171',
        ),
        isNull,
        reason: sent,
      );
      expect(
        r.patient.clinicalNotes.where(
          (n) => n.code == 'transplant-date-needed',
        ),
        hasLength(1),
        reason: sent,
      );
    }
    // Sent 2026-12-01: first recorded under 6 months ago, so held.
    final recent = _forecast('20261201', [_obx(1, recipient), _obx(2, date)]);
    expect(_valid(recent), 0);
    expect(_hib(recent).forecastReason, ForecastReason.transplantDateNeeded);
  });

  test('a transplant date answer with its own date is that date', () {
    final r = _forecast('20261201', [
      _obx(1, recipient),
      _obx(2, date, '20240820'),
    ]);
    expect(
      observationEventDate(r.patient.observations.observation, '171'),
      VaxDate(2024, 8, 20),
    );
    expect(_valid(r), 1);
  });

  test('a transplant date question answered yes with a local alternate code '
      'is dated by OBX-14', () {
    final r = _forecast('20261201', [
      _obx(1, recipient),
      'OBX|2|CE|$date|2|Y^Yes^HL70136^1^Yes^L||||||F|||20240110',
    ]);
    expect(
      observationEventDate(r.patient.observations.observation, '171'),
      VaxDate(2024, 1, 10),
    );
  });

  test('a value of a type the map has no row for is still read: a no is '
      'not dated by OBX-14, and a timestamp is the date', () {
    for (final answer in ['N', 'U']) {
      final r = _forecast('20261201', [
        _obx(1, recipient),
        'OBX|2|ID|$date|2|$answer||||||F|||20240110',
      ]);
      expect(
        observationEventDate(r.patient.observations.observation, '171'),
        isNull,
        reason: answer,
      );
      expect(_valid(r), 0, reason: answer);
    }
    final stamped = _forecast('20261201', [
      _obx(1, recipient),
      'OBX|2|TS|$date|2|20240110||||||F|||20260301',
    ]);
    expect(
      observationEventDate(stamped.patient.observations.observation, '171'),
      VaxDate(2024, 1, 10),
    );
  });

  test('a yes beside an alternate that says unknown is not a yes', () {
    final r = _forecast('20261201', [
      _obx(1, recipient),
      'OBX|2|CE|$date|2|Y^Yes^HL70136^UNK^unknown^NULLFL||||||F|||20240110',
    ]);
    expect(
      observationEventDate(r.patient.observations.observation, '171'),
      isNull,
    );
  });

  group('eleventh review of 2026-12-30', () {
    VaxDate? sent(String obx) => observationEventDate(
      _forecast('20261201', [
        _obx(1, recipient),
        obx,
      ]).patient.observations.observation,
      '171',
    );

    test('a repeated value names no one date', () {
      expect(sent('OBX|2|DT|$date|2|20240110~20250301||||||F'), isNull);
      expect(sent('OBX|2|TS|$date|2|20240110~20250301||||||F'), isNull);
    });

    test('a no on a result that is not final is not dated by OBX-14', () {
      for (final status in ['P', 'C']) {
        expect(
          sent('OBX|2|ID|$date|2|N||||||$status|||20240110'),
          isNull,
          reason: status,
        );
      }
    });

    test('a timestamp that is no calendar date is not a date, and does '
        'not stop the forecast', () {
      for (final stamp in ['20241301', '20240231', '00000000']) {
        expect(sent('OBX|2|TS|$date|2|$stamp||||||F'), isNull, reason: stamp);
      }
    });

    test('a timestamp of a year and month is that month, as a DT is', () {
      expect(sent('OBX|2|TS|$date|2|202401||||||F'), VaxDate(2024, 1, 31));
    });

    test('a timestamp is read whole or not at all', () {
      for (final stamp in [
        '2024-13-01',
        '2024/01/10',
        '2024ABCD',
        '20241',
        '2024011',
        '20250301~',
      ]) {
        expect(
          sent('OBX|2|TS|$date|2|$stamp||||||F|||20230110'),
          isNull,
          reason: stamp,
        );
      }
      expect(
        sent('OBX|2|TS|$date|2|20240110123000-0500||||||F'),
        VaxDate(2024, 1, 10),
      );
      expect(sent('OBX|2|TS|$date|2|2024||||||F'), VaxDate(2024, 12, 31));
      // Not final, and still read by its value.
      expect(
        sent('OBX|2|TS|$date|2|20250301||||||C|||20240110'),
        VaxDate(2025, 3, 1),
      );
    });

    test('thirteenth review: a value that is only a tilde is a value; a '
        'list with an empty member is a list; a timestamp keeps its '
        'nesting and its ranges', () {
      for (final (type, value) in [
        ('TS', r'\R\'),
        ('ID', r'\R\'),
        ('ID', '2025-03-01~'),
        ('TS', '2024.5'),
        ('TS', '20240110.5'),
        ('TS', '2024011025'),
        ('TS', '202401101260'),
        ('TS', '20240110+9999'),
      ]) {
        expect(
          sent('OBX|2|$type|$date|2|$value||||||F|||20230110'),
          isNull,
          reason: '$type $value',
        );
      }
    });

    test('fifteenth review: a kept timestamp takes the zones a FHIR '
        'dateTime takes', () {
      for (final zone in ['+1400', '-1359', '+0000']) {
        expect(
          sent('OBX|2|TS|$date|2|20240110123045$zone||||||F'),
          VaxDate(2024, 1, 10),
          reason: zone,
        );
      }
      for (final zone in ['+1401', '+1500', '-2359']) {
        expect(
          sent('OBX|2|TS|$date|2|20240110123045$zone||||||F|||20230110'),
          isNull,
          reason: zone,
        );
      }
    });

    test('blank displays repeat nothing', () {
      expect(
        sent('OBX|2|CE|$date|2|Y^ ^HL70136^N^ ^HL70136||||||F|||20240110'),
        isNull,
      );
    });
  });
}

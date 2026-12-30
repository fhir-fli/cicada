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

ForecastResult _forecast(String sent, List<String> obx) {
  final service = V2Service(
    converter: V2ToFhir(localCodingSystems: const {'99CDSI': _cdsi}),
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

  test('an OBX-14 of a year or a month is kept, and read as its last '
      'day', () {
    // Recorded "2024": the latest the transplant can have been is
    // 2024-12-31, so the 2024 doses do not count and dose 1 is due.
    final year = _forecast('20261201', [_obx(1, recipient, '2024')]);
    expect(_valid(year), 0);
    expect(_hib(year).earliestDate, VaxDate(2025, 7, 1));
    final month = _forecast('20261201', [_obx(1, recipient, '202401')]);
    // 2024-01-31 plus 6 months is 2024-07-31: the doses of 2024-08-05 and
    // 2024-09-05 count, the one of 2024-07-05 does not.
    expect(_valid(month), 2);
  });
}

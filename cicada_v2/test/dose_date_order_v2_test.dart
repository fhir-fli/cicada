// Doses sent newest first by HL7 version 2 are evaluated by date. Logic
// specification 4.6, section 4.2 step 3 (logic-spec-acip-rec-4.6.txt line
// 2273): records are sorted "by antigen and then by ascending date order".
import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:test/test.dart';

const _msh =
    r'MSH|^~\&|EHR|CLINIC|CICADA|CICADA|20260420||VXU^V04^VXU_V04|m1|P|2.5.1'
    '|||ER|AL|||||Z22^CDCPHINVS';

String _dose(String date) => [
  'ORC|RE||$date-10^CLINIC',
  [
    'RXA|0|1|$date|$date|10^IPV^CVX|999|||01^Historical^NIP001',
    '|||||||PMC^^MVX|||CP|A',
  ].join('|'),
].join('\r');

void main() {
  for (final dates in [
    ['20200215', '20200415', '20200915', '20240415'],
    ['20240415', '20200915', '20200415', '20200215'],
  ]) {
    test('four polio doses sent from ${dates.first} on are complete', () {
      final service = V2Service(converter: V2ToFhir());
      final ack = service.handle(
        [
          _msh,
          'PID|1||P1^^^CLINIC^MR||Doe^Jane||20200101|F',
          for (final d in dates) _dose(d),
        ].join('\r'),
      );
      expect(ack, contains('MSA|AA'));
      final stored = service.patient((
        id: 'P1',
        authority: 'CLINIC',
        type: 'MR',
      ))!;
      final r = evaluateForForecast(
        parametersFor(stored, DateTime.parse('2026-04-20')),
      );
      expect(
        r.vaccineGroupForecasts['Polio']!.map((f) => f.status),
        contains(SeriesStatus.complete),
      );
    });
  }
}

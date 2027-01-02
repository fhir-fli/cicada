// An OBX that names a condition and answers no, sent by HL7 version 2. Until
// 2027-01-02 the answer was not read and the condition counted.
import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/v2_service.dart';
import 'package:test/test.dart';

Set<String?> _asserted(String type, String value, {String flag = ''}) {
  final service = V2Service();
  final msh = [
    r'MSH|^~\&|EHR|CLINIC|CICADA|CICADA|20260420|',
    'VXU^V04^VXU_V04|m1|P|2.5.1|||ER|AL|||||Z22^CDCPHINVS',
  ].join('|');
  final none = [
    'RXA|0|1|20260420|20260420',
    '998^No vaccine administered^CVX|999||||||||||||||NA',
  ].join('|');
  final ack = service.handle(
    [
      msh,
      'PID|1||P1^^^CLINIC^MR||Doe^Jane||19960710|F',
      'ORC|RE||9999^CLINIC',
      none,
      'OBX|1|$type|86406008^HIV infection^SCT|1|$value|||$flag|||F|||20260210',
    ].join('\r'),
  );
  expect(ack, contains('MSA|AA'));
  final stored = service.patient((id: 'P1', authority: 'CLINIC', type: 'MR'))!;
  return {
    for (final o in evaluateForForecast(
      parametersFor(stored, DateTime.parse('2026-04-20')),
    ).patient.observations.observation!)
      o.observationCode,
  };
}

void main() {
  test('a no is read from every value type', () {
    for (final (type, value) in [
      ('CE', 'N^No^HL70136'), ('CE', 'N'), ('CE', 'N^No^L'), ('CE', '^No'), //
      ('CE', '260385009^Negative^SCT'), ('CWE', 'N^No^HL70532'),
      ('ST', 'N'), ('ST', 'Negative'), ('TX', 'Not detected'),
      ('IS', 'N'), ('ID', 'N'),
    ]) {
      expect(
        _asserted(type, value),
        isNot(contains('186')),
        reason: '$type $value',
      );
    }
    expect(_asserted('ST', '', flag: 'NEG'), isNot(contains('186')));
  });

  test('a negative flag decides when the value says neither', () {
    expect(_asserted('CE', '^See report'), contains('186'));
    expect(_asserted('CE', '^See report', flag: 'NEG'), isNot(contains('186')));
    expect(_asserted('CE', '^None detected'), isNot(contains('186')));
    expect(
      _asserted('CE', 'NEG^Negative, confirmation pending^99LAB'),
      isNot(contains('186')),
    );
    expect(
      _asserted('CE', 'Y^Yes, on treatment', flag: 'NEG'),
      contains('186'),
    );
    expect(_asserted('CE', '^See report', flag: 'N'), contains('186'));
  });

  test('a yes counts, whatever the flag', () {
    for (final (type, value) in [
      ('CE', 'Y^Yes^HL70136'), ('ID', 'Y'), ('ST', 'Positive'), //
      ('CE', '10828004^Positive^SCT'),
    ]) {
      for (final flag in ['', 'NEG']) {
        expect(
          _asserted(type, value, flag: flag),
          contains('186'),
          reason: '$type $value $flag',
        );
      }
    }
  });
}

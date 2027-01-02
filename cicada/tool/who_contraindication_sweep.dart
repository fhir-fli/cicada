// WHO mode: give a patient each observation WHO data uses as a
// contraindication, one at a time, at several ages with no doses on record,
// and list every forecast that is due yet names no vaccine to give.
//
// Usage (from cicada/): dart run tool/who_contraindication_sweep.dart
// ignore_for_file: avoid_print
import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

const _own =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

// Living where, or doing what, makes the other vaccines due.
const _due = ['1010', '1011', '1012', '1013', '1014', '1015', '1020', '1027'];

ForecastResult _run(String born, String? code) => evaluateForForecast(
  Parameters.fromJson({
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': '2026-04-20'},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': 'p',
          'gender': 'female',
          'birthDate': born,
        },
      },
      for (final code in {?code, ..._due})
        {
          'name': 'condition',
          'resource': {
            'resourceType': 'Condition',
            'id': 'c$code',
            'code': {
              'coding': [
                {'system': _own, 'code': code},
              ],
            },
            'subject': {'reference': 'Patient/p'},
          },
        },
    ],
  }),
  mode: ForecastMode.who,
);

Set<String> _unnamed(ForecastResult r) => {
  for (final e in r.vaccineGroupForecasts.entries)
    for (final f in e.value)
      if (f.status == SeriesStatus.notComplete && f.forecastCvxCodes.isEmpty)
        e.key,
};

void main() {
  final codes = <String>{};
  for (final a in whoAntigenSupportingDataMap.values) {
    for (final c
        in a.contraindications?.vaccineGroup?.contraindication ??
            const <GroupContraindication>[]) {
      if (c.observationCode != null) codes.add(c.observationCode!);
    }
    for (final c
        in a.contraindications?.vaccine?.contraindication ??
            const <VaccineContraindication>[]) {
      if (c.observationCode != null) codes.add(c.observationCode!);
    }
  }
  const births = {
    '15 weeks': '2026-01-05',
    '10 months': '2025-06-10',
    '5 years': '2021-01-10',
    '12 years': '2014-01-10',
    '36 years': '1990-01-10',
  };
  var runs = 0;
  for (final MapEntry(key: age, value: born) in births.entries) {
    final base = _unnamed(_run(born, null));
    if (base.isNotEmpty) print('$age, nothing recorded: ${base.join(', ')}');
    for (final code in codes.toList()..sort()) {
      runs++;
      final extra = _unnamed(_run(born, code)).difference(base);
      if (extra.isNotEmpty) print('$age, $code: ${extra.join(', ')}');
    }
  }
  print('$runs patients, ${codes.length} observations');
}

// Times the forecast engine per case and per stage, to find where a case's
// time goes before anyone tries to run cicada over a registry.
//
// Usage (from cicada/):
//   dart run tool/bench_forecast.dart <cases.ndjson> <out.tsv> [rounds]
//
// Each round runs every case once. Round 1 is warm-up (JIT compiling) and is
// written but marked; later rounds are the measurement. One TSV row per case
// per round is written and flushed as it happens. Stages:
//   decode     jsonDecode of the NDJSON line
//   fromJson   Parameters.fromJson
//   patient    ProviderContainer + patientForAssessmentProvider (parse input)
//   antigens   antigenMap(patient): build antigens/groups/series, place doses
//   evaluate   VaxAntigen.evaluate() over all antigens
//   forecast   VaxAntigen.forecast() over all antigens
//   whole      evaluateForForecast() end to end, run separately
//   response   buildImmdsResponse(result)
//   toJson     the response Parameters to a JSON string
// 'whole' minus patient+antigens+evaluate+forecast is the Chapter 9 vaccine
// group aggregation, which is private to forecast.dart. The slowest antigen's
// evaluate+forecast time is also written.
import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:riverpod/riverpod.dart';

int _us(Stopwatch s) => s.elapsedMicroseconds;

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln(
      'usage: bench_forecast.dart <cases.ndjson> <out.tsv> [rounds]',
    );
    exit(2);
  }
  final lines = File(args[0])
      .readAsLinesSync()
      .where((l) => l.trim().isNotEmpty)
      .toList();
  final rounds = args.length > 2 ? int.parse(args[2]) : 3;
  final out = File(args[1]).openSync(mode: FileMode.write)
    ..writeStringSync(
      'round\tcase\tdoses\tdecode_us\tfromJson_us\tpatient_us\tantigens_us\t'
      'evaluate_us\tforecast_us\twhole_us\tresponse_us\ttoJson_us\t'
      'slowest_antigen\tslowest_antigen_us\n',
    );

  for (var round = 1; round <= rounds; round++) {
    final roundWatch = Stopwatch()..start();
    for (var i = 0; i < lines.length; i++) {
      final s = Stopwatch()..start();
      final decoded = jsonDecode(lines[i]) as Map<String, dynamic>;
      // The same fix-up the CDC suite makes: CDC's rows omit status.
      for (final p in (decoded['parameter'] as List<dynamic>? ?? const [])) {
        final r = (p as Map<String, dynamic>)['resource'];
        if (r is Map<String, dynamic> &&
            r['resourceType'] == 'Immunization' &&
            !r.containsKey('status')) {
          r['status'] = 'completed';
        }
      }
      final tDecode = _us(s);

      s.reset();
      final parameters = Parameters.fromJson(decoded);
      final tFromJson = _us(s);

      // Stage by stage, the way evaluateForForecast does it.
      setForecastMode(ForecastMode.cdc);
      s.reset();
      final container = ProviderContainer();
      final patient = container.read(patientForAssessmentProvider(parameters));
      container
          .read(observationsProvider.notifier)
          .setValue(patient.observations);
      final tPatient = _us(s);

      s.reset();
      final agMap = antigenMap(patient);
      final tAntigens = _us(s);

      final completion = <String, Map<String, bool>>{};
      final completionDate = <String, Map<String, VaxDate>>{};
      agMap.forEach((k, v) {
        completion[k] = <String, bool>{};
        completionDate[k] = <String, VaxDate>{};
        v.groups.forEach((key, group) {
          completion[k]![key] = false;
          for (final series in group.series) {
            series
              ..allPatientDoses = patient.pastDoses
              ..observations = patient.observations
              ..seriesGroupKey = key
              ..seriesGroupCompletion = completion
              ..seriesGroupCompletionDate = completionDate;
          }
        });
      });

      final perAntigen = <String, int>{};
      s.reset();
      for (final e in agMap.entries) {
        final a = Stopwatch()..start();
        e.value.evaluate();
        perAntigen[e.key] = _us(a);
      }
      final tEvaluate = _us(s);

      s.reset();
      for (final e in agMap.entries) {
        final a = Stopwatch()..start();
        e.value.forecast();
        perAntigen[e.key] = perAntigen[e.key]! + _us(a);
      }
      final tForecast = _us(s);
      container.dispose();

      var slowest = '';
      var slowestUs = -1;
      perAntigen.forEach((k, v) {
        if (v > slowestUs) {
          slowest = k;
          slowestUs = v;
        }
      });

      s.reset();
      final result = evaluateForForecast(parameters);
      final tWhole = _us(s);

      s.reset();
      final response = buildImmdsResponse(result);
      final tResponse = _us(s);

      s.reset();
      jsonEncode(response.toJson());
      final tToJson = _us(s);

      final id =
          parameters.parameter
              ?.map((p) => p.resource)
              .whereType<Patient>()
              .firstOrNull
              ?.id
              ?.toString() ??
          'case-$i';
      out
        ..writeStringSync(
          '$round\t$id\t${patient.pastDoses.length}\t$tDecode\t$tFromJson\t'
          '$tPatient\t$tAntigens\t$tEvaluate\t$tForecast\t$tWhole\t'
          '$tResponse\t$tToJson\t$slowest\t$slowestUs\n',
        )
        ..flushSync();
    }
    stdout.writeln(
      'round $round: ${lines.length} cases in '
      '${roundWatch.elapsedMilliseconds} ms',
    );
  }
  out.closeSync();
}

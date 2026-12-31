// ignore_for_file: avoid_print, lines_longer_than_80_chars
// A command-line tool: it prints its table, and the rows are kept whole.
// Prints, for one CDC test case and one antigen, every series the engine
// evaluated: its series group, type, status, whether it was prioritized, best
// (Table 8-14) and behind a forecast, and each dose's evaluation.
//
//   dart run tool/case_series.dart <case id>[@<assessment date>] <antigen> ...
//
// With @2032-11-09 the case is run as sent but assessed on that date, to see
// a patient CDC's cases do not hold (older, aged out, before a minimum age).
import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

import '../test/cdc_suite.dart';

void main(List<String> args) {
  for (final file in [
    'test/healthyTestCases.ndjson',
    'test/conditionTestCases.ndjson',
  ]) {
    final all = loadCdcTestCases(file);
    for (var i = 0; i < all.length; i++) {
      final id = cdcCaseId(all[i], i);
      final wanted = args[0].split('@');
      if (id != wanted[0]) continue;
      var input = all[i];
      if (wanted.length > 1) {
        final json =
            jsonDecode(jsonEncode(input.toJson())) as Map<String, dynamic>;
        for (final p
            in (json['parameter'] as List).cast<Map<String, dynamic>>()) {
          if (p['name'] != 'assessmentDate') continue;
          for (final k in ['valueDate', 'valueDateTime']) {
            if (p.containsKey(k)) p[k] = wanted[1];
          }
        }
        input = Parameters.fromJson(json);
      }
      final r = evaluateForForecast(input);
      final reported = Set<VaxSeries>.identity()..addAll(reportedSeries(r));
      print(
        '== $id dob=${r.patient.birthdate} assess=${r.patient.assessmentDate} '
        'obs=${r.patient.observations.observation?.map((o) => o.observationCode).toList()}',
      );
      for (final d in r.patient.pastDoses) {
        print('  dose ${d.doseId} cvx=${d.cvx} ${d.dateGiven}');
      }
      for (final a in args.skip(1)) {
        final antigen = r.agMap[a]!;
        print('  $a contraindicated=${antigen.contraindication}');
        for (final f
            in r.vaccineGroupForecasts[antigen.vaccineGroupName] ??
                const <VaccineGroupForecast>[]) {
          print(
            '  FORECAST risk=${f.isRiskForecast} status=${f.status} '
            'dose#=${f.doseNumber} earliest=${f.earliestDate} '
            'series=${f.contributingSeries.map((s) => s.series.seriesName).toList()}',
          );
        }
        antigen.groups.forEach((key, g) {
          for (final s in g.series) {
            print(
              '  g=$key equiv=${s.series.equivalentSeriesGroups} '
              '${s.series.seriesType} "${s.series.seriesName}" '
              'priority=${s.series.selectSeries?.seriesPriority} '
              'status=${s.seriesStatus} reason=${s.forecastReason} '
              'target=${s.targetDose} score=${s.score} '
              'earliest=${s.candidateEarliestDate} '
              'pri=${g.prioritizedSeries.contains(s)} '
              'best=${r.bestPatientSeries[a]!.contains(s)} '
              'reported=${reported.contains(s)} doses='
              '${s.doses.map((d) => '${d.doseId.split('_').last}:${d.evalStatus}/${d.evalReasons.join(",")}').toList()}',
            );
          }
        });
      }
    }
  }
}

// The one comparison both CDSi workbook suites run. condition_test.dart and
// healthy_test.dart used to be two copies of it (healthy "derived by
// substitution"), which is how the healthy suite once ran with the conditions
// group map and reported 621 phantom "no forecast produced". Only the data
// differs between them, so only the data is a parameter.

import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:collection/collection.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

import 'cdc_row_collapse.dart';
import 'rulings.dart';

/// Loads NDJSON test cases, fixing up missing required fields.
List<Parameters> loadCdcTestCases(String path) {
  final lines = File(path).readAsLinesSync();
  final result = <Parameters>[];

  for (final line in lines) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;

    final decoded = jsonDecode(trimmed) as Map<String, dynamic>;
    final paramList = decoded['parameter'] as List<dynamic>?;
    if (paramList == null) continue;

    for (final p in paramList) {
      final param = p as Map<String, dynamic>;
      if (param.containsKey('resource')) {
        final resource = param['resource'] as Map<String, dynamic>;
        if (resource['resourceType'] == 'Immunization' &&
            !resource.containsKey('status')) {
          resource['status'] = 'completed';
        }
      }
    }

    result.add(Parameters.fromJson(decoded));
  }

  return result;
}

/// The CDC test id a case carries: its Patient's id.
String cdcCaseId(Parameters parameters, int index) {
  final patient =
      parameters.parameter
              ?.firstWhereOrNull((e) => e.resource is Patient)
              ?.resource
          as Patient?;
  final id = patient?.id?.toString();
  if (id == null || id == 'null') return 'case-$index';
  return id;
}

/// Checks internal consistency of dose sub-step fields against evalStatus
/// and evalReason. Returns a list of violation descriptions (empty = ok).
List<String> checkDoseConsistency(VaxDose dose) {
  final violations = <String>[];

  if (dose.evalReason == EvalReason.ageTooYoung &&
      dose.validAgeReason != ValidAgeReason.tooYoung) {
    violations.add(
      'evalReason=ageTooYoung but validAgeReason=${dose.validAgeReason}',
    );
  }

  if (dose.evalReason == EvalReason.ageTooOld &&
      dose.validAgeReason != ValidAgeReason.tooOld) {
    violations.add(
      'evalReason=ageTooOld but validAgeReason=${dose.validAgeReason}',
    );
  }

  if (dose.evalReason == EvalReason.intervalTooShort &&
      dose.allowedIntervalReason != IntervalReason.tooShort &&
      dose.preferredIntervalReason != IntervalReason.tooShort) {
    violations.add(
      'evalReason=intervalTooShort but '
      'allowedIntervalReason=${dose.allowedIntervalReason}, '
      'preferredIntervalReason=${dose.preferredIntervalReason}',
    );
  }

  if (dose.evalReason == EvalReason.liveVirusConflict &&
      dose.conflict != true) {
    violations.add(
      'evalReason=liveVirusConflict but conflict=${dose.conflict}',
    );
  }

  if (dose.evalReason == EvalReason.notPreferableOrAllowable &&
      dose.allowedVaccine != false) {
    violations.add(
      'evalReason=notPreferableOrAllowable but '
      'allowedVaccine=${dose.allowedVaccine}',
    );
  }

  if (dose.evalStatus == EvalStatus.valid) {
    if (dose.validAgeReason == ValidAgeReason.tooYoung ||
        dose.validAgeReason == ValidAgeReason.tooOld) {
      violations.add(
        'evalStatus=valid but validAgeReason=${dose.validAgeReason}',
      );
    }
    if (dose.conflict == true) {
      violations.add('evalStatus=valid but conflict=true');
    }
    if (dose.allowedVaccine == false) {
      violations.add('evalStatus=valid but allowedVaccine=false');
    }
  }

  return violations;
}

/// Every way one case's answer differs from CDC's row, in a fixed order:
/// dose evaluations in row order, then forecasts in row order. Empty when
/// the engine matches the row.
List<String> cdcMismatches({
  required Parameters parameters,
  required List<Map<String, Object>>? expectedDoseMaps,
  required List<Map<String, String>>? expectedForecasts,
  required Map<String, String> excelToEngine,
}) {
  final result = evaluateForForecast(parameters);
  final mismatches = <String>[];
  final reported = reportedEvaluations(result);
  final rowGroups = {
    for (final f in expectedForecasts ?? const <Map<String, String>>[])
      excelToEngine[f['vaccineGroup']!.trim()] ?? f['vaccineGroup']!.trim(),
  };

  // --- Dose evaluation ---
  if (expectedDoseMaps != null) {
    for (final doseMap in expectedDoseMaps) {
      final expectedDose = VaxDose.fromJson(doseMap);
      final expectedSeriesType = doseMap['seriesType'] as String?;
      var foundStatusMatch = false;
      var foundReasonMatch = false;
      var foundAnyEval = false;
      final hasExpectedReason = expectedDose.evalReason != null;
      final actualReasons = <EvalReason?>{};

      // What the engine REPORTS for this dose ([reportedEvaluations], the
      // list the FHIR reply serializes), not whatever some series holds.
      // Until 2026-12-30 this looked through every series of every antigen
      // and passed on any match, while the reply reported from another
      // series: 217 doses passed here and went out with a different status.
      final entries = reportedEvaluationsOfDose(
        reported,
        doseId: expectedDose.doseId,
        antigens: expectedDose.antigens,
        vaccineGroups: rowGroups,
        seriesType: expectedSeriesType,
      );

      foundAnyEval = entries.isNotEmpty;
      for (final entry in entries) {
        final actualDose = entry.dose;
        for (final v in checkDoseConsistency(actualDose)) {
          mismatches.add('consistency: ${actualDose.doseId} $v');
        }
        actualReasons.addAll(actualDose.evalReasons);
      }
      // A dose has an evaluation for each best patient series (section 4.4:
      // "a status ... per dose per relevant patient series. An administered
      // dose that is 'valid' for one relevant patient series may be 'not
      // valid' for a different relevant patient series"). CDC's row holds
      // one, and does not name the series, so it is met when one reported
      // series of the row's series type carries CDC's status, with CDC's
      // reason among its reasons (Table 6-31 sets the status "with
      // evaluation reasons", plural, and CDC's column holds one of them).
      // Until 2026-12-30 every reported evaluation had to match, which holds
      // only if a single series speaks for the antigen.
      foundStatusMatch =
          foundAnyEval &&
          entries.any((e) => e.dose.evalStatus == expectedDose.evalStatus);
      foundReasonMatch =
          foundStatusMatch &&
          hasExpectedReason &&
          entries.any(
            (e) =>
                e.dose.evalStatus == expectedDose.evalStatus &&
                e.dose.evalReasons.contains(expectedDose.evalReason),
          );

      final seriesTypeNote = expectedSeriesType == null
          ? ''
          : 'seriesType=$expectedSeriesType';
      if (!foundAnyEval && expectedDose.evalStatus != null) {
        mismatches.add(
          'dose ${expectedDose.doseId}: '
          'not found in any evaluated series '
          '(expected ${expectedDose.evalStatus}'
          '${seriesTypeNote.isEmpty ? '' : ', $seriesTypeNote'})',
        );
      } else if (foundAnyEval && !foundStatusMatch) {
        mismatches.add(
          'dose ${expectedDose.doseId}: '
          'evalStatus expected=${expectedDose.evalStatus} '
          'reason=${expectedDose.evalReason}'
          '${seriesTypeNote.isEmpty ? '' : ' $seriesTypeNote'}',
        );
      }
      if (foundAnyEval &&
          foundStatusMatch &&
          hasExpectedReason &&
          !foundReasonMatch) {
        mismatches.add(
          'dose ${expectedDose.doseId}: '
          'evalReason expected=${expectedDose.evalReason} '
          'actual=${actualReasons.join(",")}',
        );
      }
    }
  }

  // --- Forecast ---
  if (expectedForecasts != null) {
    for (final expected in expectedForecasts) {
      final excelVg = expected['vaccineGroup']!.trim();
      final engineVg = excelToEngine[excelVg] ?? excelVg;

      // CDC's workbook holds one row for a vaccine group; the engine makes
      // one forecast for each best patient series (DEFFORECAST-012, -016).
      // The row is met when one of those forecasts matches it in every
      // field compared. When none does, the differences reported are those
      // of the forecast `collapseForComparison` picks, so a ruled case's
      // recorded differences stay stable.
      final candidates =
          result.vaccineGroupForecasts[engineVg] ??
          const <VaccineGroupForecast>[];
      if (candidates.isEmpty) {
        mismatches.add('[$excelVg] no forecast produced');
        continue;
      }
      List<String> against(VaccineGroupForecast vgForecast) {
        final found = <String>[];
        // Series status
        final expectedStatus = expected['seriesStatus']!.toLowerCase();
        final actualStatus = vgForecast.status.toString().toLowerCase();
        if (expectedStatus != actualStatus) {
          found.add(
            '[$excelVg] status: '
            'expected=$expectedStatus actual=$actualStatus',
          );
        }

        // Dose number
        final expectedDoseNum = expected['forecastNum'] ?? '';
        if (expectedDoseNum.isNotEmpty && expectedDoseNum != '-') {
          final actualDoseNum = vgForecast.doseNumber?.toString() ?? '';
          if (expectedDoseNum != actualDoseNum) {
            found.add(
              '[$excelVg] doseNum: '
              'expected=$expectedDoseNum actual=$actualDoseNum',
            );
          }
        }

        // Dates
        final expectedEarliest = expected['earliestDate'] ?? '';
        final expectedRecommended = expected['recommendedDate'] ?? '';
        final expectedPastDue = expected['pastDueDate'] ?? '';

        final actualEarliest = vgForecast.earliestDate?.toString() ?? '';
        final actualRecommended = vgForecast.recommendedDate?.toString() ?? '';
        final actualPastDue = vgForecast.pastDueDate?.toString() ?? '';

        if (expectedEarliest.isNotEmpty && expectedEarliest != actualEarliest) {
          found.add(
            '[$excelVg] earliest: '
            'expected=$expectedEarliest actual=$actualEarliest',
          );
        }
        if (expectedRecommended.isNotEmpty &&
            expectedRecommended != actualRecommended) {
          found.add(
            '[$excelVg] recommended: '
            'expected=$expectedRecommended actual=$actualRecommended',
          );
        }
        if (expectedPastDue.isNotEmpty && expectedPastDue != actualPastDue) {
          found.add(
            '[$excelVg] pastDue: '
            'expected=$expectedPastDue actual=$actualPastDue',
          );
        }
        return found;
      }

      if (!candidates.any((f) => against(f).isEmpty)) {
        mismatches.addAll(against(collapseForComparison(candidates)!));
      }
    }
  }

  return mismatches;
}

/// Written by tool/write_forecast_sets.dart.
const forecastSetsPath = 'test/forecast_sets.tsv';

/// Every forecast the engine makes for the vaccine group of each CDC row in
/// [casesPath], one line each, in the engine's order: case, group, risk or
/// standard, status, dose number, earliest, recommended, past due and latest
/// date, and the series behind it.
Iterable<String> forecastSets(
  String casesPath,
  Map<String, List<Map<String, String>>> expectedForecasts,
  Map<String, String> excelToEngine,
) sync* {
  final all = loadCdcTestCases(casesPath);
  for (var i = 0; i < all.length; i++) {
    final id = cdcCaseId(all[i], i);
    final groups = {
      for (final row in expectedForecasts[id] ?? const <Map<String, String>>[])
        excelToEngine[row['vaccineGroup']!.trim()] ??
            row['vaccineGroup']!.trim(),
    };
    if (groups.isEmpty) continue;
    final result = evaluateForForecast(all[i]);
    for (final group in groups) {
      final forecasts =
          result.vaccineGroupForecasts[group] ?? const <VaccineGroupForecast>[];
      // Ruled rows 2022-UC-0030 and -0031: no Orthopoxvirus series applies.
      if (forecasts.isEmpty) yield '$id\t$group\tno forecast';
      for (final f in forecasts) {
        yield [
          id,
          group,
          if (f.isRiskForecast) 'risk' else 'standard',
          f.status,
          f.doseNumber ?? '-',
          f.earliestDate ?? '-',
          f.recommendedDate ?? '-',
          f.pastDueDate ?? '-',
          f.latestDate ?? '-',
          f.contributingSeries.map((s) => s.series.seriesName).join(' + '),
        ].join('\t');
      }
    }
  }
}

/// One CDSi workbook suite: [caseCount] cases from [casesPath], each compared
/// against its row in [expectedDoses] and [expectedForecasts], or against
/// the project's ruling where one exists (see rulings.dart).
void runCdcSuite({
  required String name,
  required String casesPath,
  required int caseCount,
  required Map<String, List<Map<String, Object>>> expectedDoses,
  required Map<String, List<Map<String, String>>> expectedForecasts,
  required Map<String, String> excelToEngine,
}) {
  final allParameters = loadCdcTestCases(casesPath);

  group(name, () {
    test('loaded ${allParameters.length} test cases', () {
      expect(allParameters.length, caseCount);
    });

    // Every case must be a real case that this suite actually checks.
    //
    // The conditions workbook carries ghost rows after its last real case —
    // cells that exist with no value — and the generator used to turn each one
    // into a test case, because `null.toString()` is the string "null": the
    // empty-row guard did not see them as empty and the patient came out with
    // the id "null". 439 of the 776 cases loaded here were those stubs. Each
    // got a test, none matched an expectation key, so each asserted nothing
    // and passed: the headline 752/777 counted 439 no-ops as passes. Assert
    // the property that was violated, not just the count.
    test('every case has an id and expectations to be checked against', () {
      final unusable = <String>[];
      for (var i = 0; i < allParameters.length; i++) {
        final id = cdcCaseId(allParameters[i], i);
        if (id.startsWith('case-')) {
          unusable.add('index $i has no patient id');
        } else if (expectedForecasts[id] == null && expectedDoses[id] == null) {
          unusable.add('$id has no expected doses or forecasts');
        }
      }
      expect(
        unusable,
        isEmpty,
        reason:
            '${unusable.length} of ${allParameters.length} cases assert '
            'nothing:\n${unusable.take(20).join("\n")}',
      );
    });

    // A row passes when one of the patient's forecasts matches it, so a row
    // alone cannot see an extra forecast, or a wrong one beside the right one
    // (outside review, 2026-12-31: a false "Complete" forecast added to every
    // group failed 3 of 1,425 cases). The recorded sets can. They are the
    // engine's own output, so they catch a change, not an old mistake: read
    // each changed line against Table 8-14 before recording it.
    test('each row has exactly the recorded forecasts', () {
      final ids = {
        for (var i = 0; i < allParameters.length; i++)
          cdcCaseId(allParameters[i], i),
      };
      final recorded = [
        for (final line in File(forecastSetsPath).readAsLinesSync())
          if (ids.contains(line.split('\t').first)) line,
      ];
      final now = forecastSets(
        casesPath,
        expectedForecasts,
        excelToEngine,
      ).toList();
      final before = recorded.toSet();
      final after = now.toSet();
      expect(
        [
          for (final l in recorded)
            if (!after.contains(l)) 'gone: $l',
          for (final l in now)
            if (!before.contains(l)) 'new:  $l',
        ],
        isEmpty,
        reason: 'dart run tool/write_forecast_sets.dart records a new set',
      );
      expect(now, hasLength(recorded.length));
      expect(
        now.map((l) => l.split('\t').first).toSet(),
        ids
            .where((id) => (expectedForecasts[id] ?? const []).isNotEmpty)
            .toSet(),
        reason: 'a row with a forecast has at least one recorded',
      );
    });

    for (var i = 0; i < allParameters.length; i++) {
      final parameters = allParameters[i];
      final id = cdcCaseId(parameters, i);

      test(id, () {
        final mismatches = cdcMismatches(
          parameters: parameters,
          expectedDoseMaps: expectedDoses[id],
          expectedForecasts: expectedForecasts[id],
          excelToEngine: excelToEngine,
        );

        final ruling = rulings[id];
        if (ruling == null) {
          if (mismatches.isNotEmpty) {
            fail('${mismatches.length} mismatches:\n${mismatches.join('\n')}');
          }
          return;
        }
        // A ruled case asserts the ruling: the engine must differ from CDC's
        // row in exactly the recorded way. Matching the row now means the
        // ruling is stale and must be deleted; differing in a new way is a
        // regression against the ruling. Either is a failure someone reads.
        final now = mismatches.isEmpty
            ? 'It now matches the row: delete the ruling.'
            : 'It now differs as:\n${mismatches.join('\n')}';
        expect(
          mismatches,
          ruling.mismatches,
          reason:
              "$id is ruled (${ruling.citation}) to differ from CDC's row "
              'in exactly these ways:\n${ruling.mismatches.join('\n')}\n'
              '$now',
        );
      });
    }
  });
}

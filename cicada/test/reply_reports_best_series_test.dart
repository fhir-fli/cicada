// The FHIR reply's dose evaluations are the engine's, one for one.
//
// Until 2026-12-30 nothing read the reply's evaluations against the engine's
// answer. The reply took the first series of the first series group, the CDC
// suites looked inside the engine and passed on any series, and 217 of the
// 2,931 doses CDC states a status for went out with another status
// (cicada_generator/results/dose_match_census.txt).
//
// Two parts. The three named cases assert CDC's own expected status on the
// serialized reply (CDC's rows, not our output). The sweep asserts, for every
// CDC case, that the reply holds exactly [reportedEvaluations]; the CDC
// suites (cdc_suite.dart) compare those with CDC's rows.

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

import 'cdc_suite.dart';

/// The reply's evaluations as plain rows:
/// (dose id, SNOMED-or-text disease key, series name, status code).
List<(String, String, String)> _replyRows(Parameters reply) {
  final rows = <(String, String, String)>[];
  for (final p in reply.parameter ?? const <ParametersParameter>[]) {
    final r = p.resource;
    if (r is! ImmunizationEvaluation) continue;
    final dose = r.immunizationEvent.reference!.valueString!.replaceFirst(
      'Immunization/',
      '',
    );
    // The last coding is the most specific: 'valid'/'notvalid' first, then
    // the engine's own code when HL7 has none (extraneous, sub-standard).
    final status = r.doseStatus.coding!.last.code!.valueString!;
    rows.add((dose, r.series!.valueString!, status));
  }
  return rows;
}

String _code(EvalStatus status) => switch (status) {
  EvalStatus.valid => 'valid',
  EvalStatus.notValid => 'notvalid',
  EvalStatus.extraneous => 'extraneous',
  EvalStatus.subStandard => 'substandard',
};

void main() {
  final healthy = loadCdcTestCases('test/healthyTestCases.ndjson');
  final condition = loadCdcTestCases('test/conditionTestCases.ndjson');

  Parameters caseById(String id) {
    for (final all in [healthy, condition]) {
      for (var i = 0; i < all.length; i++) {
        if (cdcCaseId(all[i], i) == id) return all[i];
      }
    }
    throw StateError('no CDC case $id');
  }

  // Series name -> (target disease, series type), from CDC's supporting data.
  final seriesByName = <String, (String, String)>{
    for (final entry in antigenSupportingDataMap.entries)
      for (final series in entry.value.series ?? const <Series>[])
        series.seriesName!: (
          entry.key,
          series.seriesType.toString().toLowerCase(),
        ),
  };

  group("the reply carries CDC's expected status for the dose", () {
    // (case, dose, antigen, CDC's Series_Type or null, CDC's
    // Evaluation_Status), from CDC's workbooks. Before 2026-12-30 the reply
    // sent "not valid" for each from another series of the same antigen.
    const rows = <(String, String, String, String?, String)>[
      ('2022-0003', '2022-0003_dose1', 'Pneumococcal', null, 'valid'),
      ('2016-UC-0063', '2016-UC-0063_dose1', 'Hib', 'risk', 'valid'),
      ('2016-UC-0108', '2016-UC-0108_dose1', 'Meningococcal', 'risk', 'valid'),
    ];
    for (final (id, dose, antigen, type, status) in rows) {
      test('$id $dose ($antigen, ${type ?? 'no'} series type) is $status', () {
        final reply = forecastFromParameters(caseById(id));
        final sent = _replyRows(reply).where((r) {
          final (disease, seriesType) = seriesByName[r.$2]!;
          return r.$1 == dose &&
              disease == antigen &&
              (type == null || seriesType == type);
        }).toList();
        expect(sent, isNotEmpty, reason: 'the reply evaluates $dose');
        // One evaluation for each best patient series (section 4.4); CDC's
        // row holds one of them.
        expect(
          sent.where((r) => r.$3 == status),
          isNotEmpty,
          reason: 'CDC expects $status for $dose',
        );
      });
    }
  });

  test("an adult's dose is reported from each best series, by name", () {
    // CDC healthy case 2022-0003: a 65-year-old's PCV dose. The childhood
    // series (Aged Out) reads it extraneous and the 50+ series valid; both
    // are best patient series and both go out under their own names.
    final reply = forecastFromParameters(caseById('2022-0003'));
    expect(_replyRows(reply).toSet(), {
      ('2022-0003_dose1', 'Pneumococcal 4-dose series', 'extraneous'),
      ('2022-0003_dose1', 'Pneumococcal 50+ 1-dose PCV series', 'valid'),
    });
  });

  test('for every CDC case the reply holds exactly the reported '
      'evaluations', () {
    var cases = 0;
    var evaluations = 0;
    for (final all in [healthy, condition]) {
      for (var i = 0; i < all.length; i++) {
        final id = cdcCaseId(all[i], i);
        final result = evaluateForForecast(all[i]);
        final expected = [
          for (final e in reportedEvaluations(result))
            (
              e.dose.doseId,
              e.series.series.seriesName!,
              _code(e.dose.evalStatus!),
            ),
        ];
        final reply = buildImmdsResponse(result);
        final sent = _replyRows(reply);
        expect(sent, expected, reason: id);
        // DEFFORECAST-017: "A series group may contain only one best patient
        // series." And what is reported is the best patient series, no
        // more and no fewer, wherever an antigen has one (a single-antigen
        // vaccine group; the multiple antigen groups blend by Table 9-4).
        for (final entry in result.bestPatientSeries.entries) {
          final groups = [
            for (final s in entry.value) s.series.selectSeries?.seriesGroup,
          ];
          expect(groups.toSet().length, groups.length, reason: '$id groups');
          if (entry.value.isEmpty) continue;
          expect(
            reportedSeries(result).toSet().containsAll(entry.value),
            isTrue,
            reason: '$id ${entry.key}: every best series is reported',
          );
        }
        // Sections 7.4 and 7.5: dates, a dose number and vaccines are
        // generated only "for the next target dose". A forecast whose
        // status is not Not Complete has none.
        for (final f in result.vaccineGroupForecasts.values.expand((l) => l)) {
          if (f.status == SeriesStatus.notComplete) continue;
          expect(
            [f.earliestDate, f.recommendedDate, f.pastDueDate, f.latestDate],
            everyElement(isNull),
            reason: '$id ${f.vaccineGroupName} ${f.status}: dates',
          );
          expect(
            f.doseNumber,
            isNull,
            reason: '$id ${f.vaccineGroupName} ${f.status}: dose number',
          );
          expect(
            f.forecastCvxCodes,
            isEmpty,
            reason: '$id ${f.vaccineGroupName} ${f.status}: vaccines',
          );
          expect(
            f.antigensNeedingDose,
            isEmpty,
            reason: '$id ${f.vaccineGroupName} ${f.status}: needs a dose',
          );
          // Table 7-10 gives a Contraindicated series its reason.
          if (f.status == SeriesStatus.contraindicated &&
              f.contributingSeries.length == 1) {
            expect(
              f.forecastReason,
              ForecastReason.patientHasAContraindication,
              reason: '$id ${f.vaccineGroupName}: contraindicated reason',
            );
          }
        }
        // No dose loses its evaluation: a dose some series of an antigen
        // evaluated is reported for that antigen by some series. (A series
        // group with no default whose started series are all Aged Out would
        // select no series, Table 8-3 and section 8.3; no patient in CDC's
        // 4.66 data reaches that, and this fails the day one does.)
        final reported = {
          for (final e in reportedEvaluations(result))
            '${e.dose.doseId}|${e.series.targetDisease}',
        };
        for (final antigen in result.agMap.values) {
          for (final series in antigen.groups.values.expand((g) => g.series)) {
            for (final dose in series.doses) {
              if (dose.evalStatus == null) continue;
              expect(
                reported,
                contains('${dose.doseId}|${antigen.targetDisease}'),
                reason: '$id ${series.series.seriesName}',
              );
            }
          }
        }
        // Each evaluation has its own id, and the id names dose, disease
        // and series group.
        final ids = [
          for (final p in reply.parameter ?? const <ParametersParameter>[])
            if (p.resource is ImmunizationEvaluation)
              p.resource!.id!.valueString!,
        ];
        expect(ids.toSet(), hasLength(ids.length), reason: id);
        // R4B's id type (hl7.fhir.r4b.core 4.3.0, StructureDefinition-id).
        expect(
          ids.every(RegExp(r'^eval-[A-Za-z0-9\-.]{1,56}-g[0-9a-z]+$').hasMatch),
          isTrue,
          reason: '$id $ids',
        );
        expect(ids.every((i) => i.length <= 64), isTrue, reason: '$id $ids');
        cases++;
        evaluations += sent.length;
      }
    }
    // The sweep must have swept: 1,088 healthy and 337 condition cases.
    expect(cases, 1425);
    expect(evaluations, greaterThan(5000));
  });

  test('an evaluation id is a valid FHIR id whatever the Immunization id', () {
    final fhirId = RegExp(r'^[A-Za-z0-9\-.]{1,64}$');
    // A UUID fits and stays readable.
    const uuid = '3f2b8c1e-9a4d-4e7b-8c2a-1d5e6f7a8b9c';
    expect(evaluationId(uuid, 'Hib', '1'), 'eval-$uuid-hib-g1');
    // The longest id R4B allows, with the longest disease name, does not.
    final long = 'a' * 64;
    for (final dose in [uuid, long, '2013-0002_dose1', 'a b/c']) {
      for (final disease in antigenSupportingDataMap.keys) {
        final id = evaluationId(dose, disease, '12');
        expect(fhirId.hasMatch(id), isTrue, reason: id);
      }
    }
    // Different doses keep different ids when the dose id is digested.
    expect(
      evaluationId('${long}1'.substring(1), 'Hib', '1'),
      isNot(evaluationId('${long}2'.substring(1), 'Hib', '1')),
    );
    expect(
      evaluationId('case_dose1', 'Hib', '1'),
      isNot(evaluationId('case-dose1', 'Hib', '1')),
    );
  });
}

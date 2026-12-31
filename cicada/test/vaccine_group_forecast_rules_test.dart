// Chapter 9 of the logic specification (v4.6), the rules about what a
// vaccine group forecast carries.
import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:test/test.dart';

import 'cdc_suite.dart';

const _cdsi =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes';

Parameters _case(String id) {
  final all = loadCdcTestCases('test/healthyTestCases.ndjson');
  for (var i = 0; i < all.length; i++) {
    if (cdcCaseId(all[i], i) == id) return all[i];
  }
  throw StateError('no CDC case $id');
}

/// [id] with a Condition carrying the CDSi observation [code].
Parameters _withObservation(String id, String code) {
  final json =
      jsonDecode(jsonEncode(_case(id).toJson())) as Map<String, dynamic>;
  (json['parameter'] as List).add({
    'name': 'condition',
    'resource': {
      'resourceType': 'Condition',
      'id': 'added-$code',
      'code': {
        'coding': [
          {'system': _cdsi, 'code': code},
        ],
      },
      'subject': {'reference': 'Patient/$id'},
    },
  });
  return Parameters.fromJson(json);
}

void main() {
  test('FORECASTVG-7: a vaccine group forecast carries the reasons of all '
      'its series forecasts', () {
    // CDC healthy case 2013-0524 (two valid MMR doses) with laboratory
    // evidence of immunity for measles (CDSi observation 020) added. The
    // measles series is Immune ("Patient has evidence of immunity"); the
    // mumps and rubella series are Complete ("Patient series is complete").
    // Until 2026-12-30 the forecast and the reply kept only the first.
    final input = _withObservation('2013-0524', '020');
    final result = evaluateForForecast(input);
    final mmr = result.vaccineGroupForecasts['MMR']!.single;
    expect(mmr.forecastReasons.toSet(), {
      ForecastReason.patientHasEvidenceOfImmunity,
      ForecastReason.patientSeriesIsComplete,
    });
    expect(mmr.forecastReason, mmr.forecastReasons.first);

    final reply = buildImmdsResponse(result);
    final recommendation =
        [
          for (final p in reply.parameter ?? const <ParametersParameter>[])
            if (p.resource is ImmunizationRecommendation)
              ...(p.resource! as ImmunizationRecommendation).recommendation,
        ].singleWhere(
          (r) => (r.vaccineCode ?? const <CodeableConcept>[]).any(
            (c) => (c.coding ?? const <Coding>[]).any(
              (coding) => coding.display?.valueString == 'MMR',
            ),
          ),
          orElse: () => throw StateError('no MMR recommendation'),
        );
    expect(recommendation.forecastReason, hasLength(greaterThanOrEqualTo(2)));
  });

  test('sections 7.4 and 7.5: a forecast that needs no dose has no dates, '
      'dose number or vaccines', () {
    // CDC healthy case 2015-0024: MMR is Immune. Until 2026-12-30 the
    // forecast still carried dose number 1.
    final result = evaluateForForecast(_case('2015-0024'));
    final mmr = result.vaccineGroupForecasts['MMR']!.single;
    expect(mmr.status, isNot(SeriesStatus.notComplete));
    expect(mmr.doseNumber, isNull);
    expect(mmr.earliestDate, isNull);
    expect(mmr.forecastCvxCodes, isEmpty);
    expect(mmr.antigensNeedingDose, isEmpty);
  });
}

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

  test('an antigen contraindicated in the group does not take the dates off '
      'the antigens still due', () {
    // CDSi observation 086, severe reaction to pertussis vaccine, one DTaP.
    // The group is Contraindicated (Table 9-4); diphtheria and tetanus are
    // due. No chapter 9 date rule asks for the group's status.
    final dtap = _patient(
      born: '2024-01-10',
      assessed: '2024-05-20',
      observations: ['086'],
      doses: [('20', '2024-03-10')],
    ).vaccineGroupForecasts['DTaP/Tdap/Td']!.single;
    expect(dtap.status, SeriesStatus.contraindicated);
    expect(dtap.antigensNeedingDose.toSet(), {'Diphtheria', 'Tetanus'});
    expect(dtap.earliestDate, VaxDate(2024, 4, 7));
    expect(dtap.recommendedDate, VaxDate(2024, 5, 10));
    expect(dtap.pastDueDate, VaxDate(2024, 7, 7));
    expect(dtap.doseNumber, 2);
  });

  test('DEFFORECAST-012: each series group of a multiple antigen group has '
      'its own forecast', () {
    // An infant who travels (048, series group 2) and was vaccinated before
    // antiretroviral therapy (026, series group 3). Blended, the forecast had
    // an earliest date a day after its latest date.
    final mmr = _patient(
      born: '2024-01-10',
      assessed: '2024-09-20',
      observations: ['048', '026'],
    ).vaccineGroupForecasts['MMR']!;
    final travel = mmr.singleWhere(
      (f) => f.contributingSeries.any(
        (s) => s.series.seriesName == 'Measles risk 1-dose series',
      ),
    );
    expect(travel.contributingSeries, hasLength(3));
    expect(travel.earliestDate, VaxDate(2024, 7, 10));
    expect(travel.seriesGroupName!.split(' / ').toSet(), {
      'Increased Risk Infant',
      'Increased Risk',
    });
    expect(mmr.where((f) => f.isRiskForecast), hasLength(2));
    for (final f in mmr) {
      if (f.earliestDate == null || f.latestDate == null) continue;
      expect(f.earliestDate! <= f.latestDate!, isTrue);
    }
  });

  test('FORECASTDN-1: a risk forecast is numbered by its own series', () {
    // Four childhood polio doses, poliovirus laboratory worker (054): none
    // counts in "Polio risk adult series" (CDC-REPORT.md finding 21).
    final polio = _patient(
      born: '1977-11-23',
      assessed: '2016-04-04',
      observations: ['054'],
      doses: [
        ('10', '1978-01-23'),
        ('10', '1978-02-20'),
        ('10', '1978-11-23'),
        ('10', '1982-02-02'),
      ],
    ).vaccineGroupForecasts['Polio']!;
    expect(polio.singleWhere((f) => f.isRiskForecast).doseNumber, 1);
  });

  test('a woman of 65 with heart disease and an undated pregnancy record '
      'keeps the RSV 50-74 dose', () {
    // Both risk series are in series group 2; the undated one was the
    // prioritized series and the dose due disappeared.
    final result = _patient(
      born: '1961-05-01',
      assessed: '2026-10-15',
      observations: ['007', '254'],
    );
    final due = result.vaccineGroupForecasts['RSV']!.singleWhere(
      (f) => f.seriesName == 'RSV risk 50-74 years 1-dose series',
    );
    expect(due.status, SeriesStatus.notComplete);
    expect(due.earliestDate, VaxDate(2011, 5, 1));
    // She may be pregnant: only Abrysvo, the reason, and CDC's guidance.
    expect(due.forecastCvxCodes, ['305']);
    expect(due.forecastReasons, [ForecastReason.pregnancyTimingUnknown]);
    expect(
      due.administrativeGuidance,
      contains('not licensed for pregnant women'),
    );
    expect(
      jsonEncode(buildImmdsResponse(result).toJson()),
      contains('pregnancy-timing-unknown'),
      reason: 'the note still asks for the due date',
    );
  });

  test('the RSV 50-74 dose names only Abrysvo whenever she is recorded as '
      'pregnant, dated or not, in season or out', () {
    for (final (assessed, onset) in [
      ('2026-10-15', null),
      ('2027-02-01', null),
      ('2026-10-15', '2026-08-01'),
      ('2026-10-15', '2026-01-15'),
    ]) {
      final result = _patient(
        born: '1976-05-01',
        assessed: assessed,
        observations: ['007', '254', if (onset != null) '170'],
        dates: {'170': ?onset},
      );
      final why = '$assessed, onset $onset';
      final due = result.vaccineGroupForecasts['RSV']!.singleWhere(
        (f) => f.seriesName == 'RSV risk 50-74 years 1-dose series',
        orElse: () => throw StateError(why),
      );
      expect(due.forecastCvxCodes, ['305'], reason: why);
      expect(
        due.forecastReasons.contains(ForecastReason.pregnancyTimingUnknown),
        onset == null,
        reason: why,
      );
      expect(
        due.administrativeGuidance,
        contains('not licensed for pregnant women'),
        reason: why,
      );
      expect(
        result.patient.clinicalNotes.map((n) => n.code),
        contains('rsv-vaccine-in-pregnancy'),
        reason: why,
      );
    }
    // A pregnancy dated only by a third-trimester code still asks for the
    // gestational age when the 50-74 series is the one forecast.
    final reply = jsonEncode(
      buildImmdsResponse(
        _patient(
          born: '1976-05-01',
          assessed: '2026-10-15',
          observations: ['254'],
          conditions: {'Z34.93': '2026-10-01'},
        ),
      ).toJson(),
    );
    expect(reply, contains('rsv-vaccine-in-pregnancy'));
    expect(
      reply,
      contains(
        '32 weeks 0 days through 36 weeks 6 days (September through January '
        'in most of the continental United States)',
      ),
    );
    expect(reply, contains('confirm-gestational-age'));
    final notPregnant = _patient(
      born: '1976-05-01',
      assessed: '2026-10-15',
      observations: ['254'],
    );
    expect(
      notPregnant.patient.clinicalNotes.map((n) => n.code),
      isNot(contains('rsv-vaccine-in-pregnancy')),
    );
  });

  test('the reply numbers the dose still due in a contraindicated group', () {
    final reply = buildImmdsResponse(
      _patient(
        born: '2024-01-10',
        assessed: '2024-05-20',
        observations: ['086'],
        doses: [('20', '2024-03-10')],
      ),
    );
    final numbers = [
      for (final p in reply.parameter!)
        if (p.resource case final ImmunizationRecommendation r)
          for (final x in r.recommendation)
            if (jsonEncode(x.toJson()).contains('Diphtheria'))
              x.doseNumberString?.valueString,
    ];
    expect(numbers, ['2']);
  });

  test('a woman over 75 with an undated pregnancy record keeps the RSV dose '
      'that is due, in season too', () {
    final rsv = _patient(
      born: '1949-04-15',
      assessed: '2026-10-15',
      observations: ['007'],
    ).vaccineGroupForecasts['RSV']!;
    final routine = rsv.singleWhere(
      (f) => f.seriesName == 'RSV 75 years+ 1-dose series',
    );
    expect(routine.status, SeriesStatus.notComplete);
    expect(routine.earliestDate, VaxDate(2024, 4, 15));
    expect(rsv, hasLength(greaterThan(1)));
  });

  test('FORECASTVG-9: the vaccines of every antigen that needs a dose', () {
    // WHO mode: CDC marks no DTaP/Tdap/Td or MMR vaccine for forecasting.
    // Three DT doses (CVX 28) leave pertussis on dose 1. Until 2027-01-01 the
    // patient had four doses of CVX 120, which our WHO data wrongly refused
    // for tetanus.
    final dtp = _patient(
      born: '2025-08-14',
      assessed: '2026-10-14',
      doses: [('28', '2025-10-14'), ('28', '2025-12-14'), ('28', '2026-02-14')],
      mode: ForecastMode.who,
    ).vaccineGroupForecasts['DTP']!.single;
    expect(dtp.forecastCvxCodes.toSet(), {'01', '198'});
  });
}

ForecastResult _patient({
  required String born,
  required String assessed,
  List<String> observations = const [],
  List<(String, String)> doses = const [],
  ForecastMode mode = ForecastMode.cdc,
  Map<String, String> dates = const {},
  Map<String, String> conditions = const {},
}) => evaluateForForecast(
  Parameters.fromJson({
    'resourceType': 'Parameters',
    'parameter': [
      {'name': 'assessmentDate', 'valueDate': assessed},
      {
        'name': 'patient',
        'resource': {
          'resourceType': 'Patient',
          'id': 'p',
          'gender': 'female',
          'birthDate': born,
        },
      },
      for (final (i, (cvx, date)) in doses.indexed)
        {
          'name': 'immunization',
          'resource': {
            'resourceType': 'Immunization',
            'id': 'd$i',
            'status': 'completed',
            'patient': {'reference': 'Patient/p'},
            'occurrenceDateTime': date,
            'vaccineCode': {
              'coding': [
                {'system': 'http://hl7.org/fhir/sid/cvx', 'code': cvx},
              ],
            },
          },
        },
      for (final MapEntry(key: code, value: recorded) in conditions.entries)
        {
          'name': 'condition',
          'resource': {
            'resourceType': 'Condition',
            'id': 'c1',
            'code': {
              'coding': [
                {'system': 'http://hl7.org/fhir/sid/icd-10-cm', 'code': code},
              ],
            },
            'recordedDate': recorded,
            'subject': {'reference': 'Patient/p'},
          },
        },
      for (final code in observations)
        {
          'name': 'observation',
          'resource': {
            'resourceType': 'Observation',
            'id': 'o$code',
            'status': 'final',
            'code': {
              'coding': [
                {'system': _cdsi, 'code': code},
              ],
            },
            'subject': {'reference': 'Patient/p'},
            'effectiveDateTime': ?dates[code],
          },
        },
    ],
  }),
  mode: mode,
);

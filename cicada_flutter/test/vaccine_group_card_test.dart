import 'package:cicada/cicada.dart';
import 'package:cicada_ehr/cicada_ehr.dart';
import 'package:cicada_flutter/src/services/forecast_service.dart';
import 'package:cicada_flutter/src/widgets/vaccine_group_card.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A pregnant adult with no doses: the DTaP/Tdap/Td vaccine group holds a
/// standard and a risk series group, and the engine returned two forecasts for
/// it (CDSi Logic Specification v4.6, Table 9-2 FORECASTVG-1). Found on
/// Epic's sandbox 2026-11-20: the dashboard showed two "DTaP/Tdap/Td" cards
/// that only the antigen line told apart.
Parameters _pregnantAdult() => Parameters.fromJson(<String, dynamic>{
  'resourceType': 'Parameters',
  'parameter': <Map<String, dynamic>>[
    {'name': 'assessmentDate', 'valueDate': '2026-11-20'},
    {
      'name': 'patient',
      'resource': <String, dynamic>{
        'resourceType': 'Patient',
        'id': '1',
        'birthDate': '1983-09-09',
        'gender': 'female',
      },
    },
    {
      'name': 'condition',
      'resource': <String, dynamic>{
        'resourceType': 'Condition',
        'id': 'preg',
        'clinicalStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-clinical',
              'code': 'active',
            },
          ],
        },
        'verificationStatus': {
          'coding': [
            {
              'system':
                  'http://terminology.hl7.org/CodeSystem/condition-ver-status',
              'code': 'confirmed',
            },
          ],
        },
        'subject': {'reference': 'Patient/1'},
        'code': {
          'coding': [
            {
              'system': 'http://snomed.info/sct',
              'code': '77386006',
              'display': 'Pregnancy',
            },
          ],
        },
      },
    },
  ],
});

/// A 4-month-old with a severe reaction to pertussis vaccine (CDSi observation
/// 086) and one DTaP: DTaP/Tdap/Td is Contraindicated, diphtheria and tetanus
/// are due.
Parameters _pertussisAllergy() => Parameters.fromJson(<String, dynamic>{
  'resourceType': 'Parameters',
  'parameter': <Map<String, dynamic>>[
    {'name': 'assessmentDate', 'valueDate': '2024-05-20'},
    {
      'name': 'patient',
      'resource': <String, dynamic>{
        'resourceType': 'Patient',
        'id': 'p',
        'birthDate': '2024-01-10',
        'gender': 'female',
      },
    },
    {
      'name': 'immunization',
      'resource': <String, dynamic>{
        'resourceType': 'Immunization',
        'id': 'd1',
        'status': 'completed',
        'patient': {'reference': 'Patient/p'},
        'occurrenceDateTime': '2024-03-10',
        'vaccineCode': {
          'coding': [
            {'system': 'http://hl7.org/fhir/sid/cvx', 'code': '20'},
          ],
        },
      },
    },
    {
      'name': 'observation',
      'resource': <String, dynamic>{
        'resourceType': 'Observation',
        'id': 'o1',
        'status': 'final',
        'subject': {'reference': 'Patient/p'},
        'code': {
          'coding': [
            {
              'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
              'code': '086',
            },
          ],
        },
      },
    },
  ],
});

Map<String, dynamic> _observation(String code) => {
  'name': 'observation',
  'resource': <String, dynamic>{
    'resourceType': 'Observation',
    'id': 'o$code',
    'status': 'final',
    'subject': {'reference': 'Patient/p'},
    'code': {
      'coding': [
        {
          'system': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
          'code': code,
        },
      ],
    },
  },
};

/// A woman of 50 recorded as pregnant (007) with chronic cardiovascular
/// disease (254): her RSV dose comes from the age 50-74 series.
Parameters _pregnantAt50() => Parameters.fromJson(<String, dynamic>{
  'resourceType': 'Parameters',
  'parameter': <Map<String, dynamic>>[
    {'name': 'assessmentDate', 'valueDate': '2026-10-15'},
    {
      'name': 'patient',
      'resource': <String, dynamic>{
        'resourceType': 'Patient',
        'id': 'p',
        'birthDate': '1976-05-01',
        'gender': 'female',
      },
    },
    _observation('007'),
    _observation('254'),
  ],
});

Future<void> _pump(WidgetTester tester, List<VaccineGroupForecast> fs) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ListView(
          children: [
            for (final f in fs)
              VaccineGroupCard(
                forecast: f,
                assessmentDate: VaxDate(2026, 11, 20),
                category: categorize(f, VaxDate(2026, 11, 20)),
              ),
          ],
        ),
      ),
    ),
  );
}

void main() {
  late List<VaccineGroupForecast> dtap;

  setUpAll(() {
    final result = ForecastService.runForecastOnChart(_pregnantAdult());
    dtap = result.vaccineGroupForecasts.values
        .expand((l) => l)
        .where((f) => f.vaccineGroupName == 'DTaP/Tdap/Td')
        .toList();
  });

  test(
    'the engine returns one standard and one risk DTaP/Tdap/Td forecast',
    () {
      expect(dtap.map((f) => f.isRiskForecast).toList()..sort(_falseFirst), [
        false,
        true,
      ]);
    },
  );

  testWidgets('the risk card says it is the risk series and why', (
    tester,
  ) async {
    await _pump(tester, dtap.where((f) => f.isRiskForecast).toList());
    final risk = dtap.firstWhere((f) => f.isRiskForecast);
    expect(
      find.text('${risk.seriesGroupName}: Pregnancy'),
      findsOneWidget,
      reason: 'the chart entry that put the patient on the risk series',
    );
  });

  testWidgets('the standard card claims no risk', (tester) async {
    await _pump(tester, dtap.where((f) => !f.isRiskForecast).toList());
    expect(find.textContaining('Pregnancy'), findsNothing);
    expect(find.textContaining('Risk'), findsNothing);
  });

  testWidgets('a pregnancy that cannot be dated is on the card', (
    tester,
  ) async {
    final rsv = ForecastService.runForecastOnChart(_pregnantAdult())
        .vaccineGroupForecasts['RSV']!
        .where((f) => f.isRiskForecast)
        .toList();
    await _pump(tester, rsv);
    await tester.tap(find.text('RSV'));
    await tester.pumpAndSettle();
    expect(
      find.text(ForecastReason.pregnancyTimingUnknown.toString()),
      findsOneWidget,
    );
    expect(find.text('Note'), findsOneWidget);
    expect(find.text('On hold'), findsNothing);
    expect(find.textContaining('(CVX 305)'), findsOneWidget);
  });

  testWidgets('an RSV card for a woman recorded as pregnant says when it may '
      'be given', (tester) async {
    await _pump(
      tester,
      ForecastService.runForecastOnChart(_pregnantAt50())
          .vaccineGroupForecasts['RSV']!,
    );
    await tester.tap(find.text('RSV'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('32 weeks 0 days through 36 weeks 6 days'),
      findsOneWidget,
    );
  });

  testWidgets('a contraindicated card names the antigens still due and their '
      'dates', (tester) async {
    final forecast = ForecastService.runForecastOnChart(_pertussisAllergy())
        .vaccineGroupForecasts['DTaP/Tdap/Td']!
        .single;
    expect(forecast.status, SeriesStatus.contraindicated);
    await _pump(tester, [forecast]);
    await tester.tap(find.text('DTaP/Tdap/Td'));
    await tester.pumpAndSettle();
    expect(find.text('Still needed'), findsOneWidget);
    expect(find.text(forecast.antigensNeedingDose.join(', ')), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
    expect(find.text('Dose #2'), findsOneWidget);
  });
}

int _falseFirst(bool a, bool b) => (a ? 1 : 0) - (b ? 1 : 0);

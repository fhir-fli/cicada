# Cicada

An immunization forecasting engine in Dart that evaluates past vaccine doses and recommends future immunizations based on clinical decision support logic.

Cicada implements the CDC's [Clinical Decision Support for Immunization (CDSi)](https://www.cdc.gov/iis/cdsi/) specification (v4.66-508) and WHO Expanded Programme on Immunization (EPI) recommendations. It accepts FHIR R4 input and produces FHIR R4 output, making it interoperable with any FHIR-compliant system.

## Features

- Evaluates administered vaccine doses against series requirements (age, intervals, live virus conflicts, vaccine type)
- Forecasts future immunization needs with earliest, recommended, past-due, and latest dates
- Supports 30+ CDC antigens and 22 WHO antigens
- Handles clinical conditions, contraindications, immunity evidence, and risk-based series
- Multi-antigen vaccine group aggregation (DTaP/Tdap/Td, MMR, DTP, MR)
- FHIR R4 `Parameters` in, FHIR R4 `Parameters` out
- Built-in HTTP server with `$immds-forecast` (CDC) and `$immds-forecast-who` (WHO) endpoints (JSON and XML)
- 1087/1088 on the CDC healthy suite and 303/337 on the conditions suite; NIST FITS forecasts pass, FITS evaluations do not match (see Test Results)

Cicada is for developers and informaticists who need an immunization
forecast from FHIR data: an EHR integration, a registry, or an offline app
(FHIR ANT embeds it). It is a library and a small HTTP server, not an app.

## Try it in two minutes

You need the [Dart SDK](https://dart.dev/get-dart) 3.x and `git`.

```bash
git clone https://github.com/fhir-fli/cicada.git
cd cicada/cicada
dart pub get
dart run bin/server.dart -p 8080
```

In a second terminal, from the same `cicada/cicada` directory, forecast for
the example infant (born 2025-07-01, HepB at birth, DTaP at two months,
assessed 2026-01-15):

```bash
curl -s -X POST 'http://localhost:8080/$immds-forecast' \
  -H 'Content-Type: application/fhir+json' \
  -d @example/forecast-input.json
```

The reply is a FHIR `Parameters` resource: one `ImmunizationEvaluation` per
dose and antigen, and one `ImmunizationRecommendation` with a forecast per
vaccine group. Swap in `$immds-forecast-who` for the WHO schedule (see the
warning under "CDC vs WHO Mode").

## Use it as a library

```yaml
dependencies:
  cicada:
    git:
      url: https://github.com/fhir-fli/cicada.git
      path: cicada
```

```dart
import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';

/// Run from cicada/cicada: dart run example/forecast_example.dart
void main() {
  final input = jsonDecode(
    File('example/forecast-input.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  final cdc = forecastFromMap(input); // CDC schedule (default)
  final who = forecastFromMap(input, mode: ForecastMode.who);
  // An example prints its result.
  // ignore: avoid_print
  print(jsonEncode(cdc.toJson()));
  // ignore: avoid_print
  print(jsonEncode(who.toJson()));
}
```

The same program is `example/forecast_example.dart`.

The input is the ImmDS `$immds-forecast` `Parameters` resource
(`hl7.fhir.us.immds` 1.0.0):
- `assessmentDate` (`valueDate`): the date to forecast for
- `patient`: a `Patient` (birth date, sex)
- `immunization`: one per past dose, CVX in `vaccineCode`, the maker in
  `manufacturer`
- Clinical history, one parameter per resource: `Condition`,
  `AllergyIntolerance`, `Observation`, `Procedure`, `MedicationStatement`,
  `MedicationRequest`, `MedicationAdministration`, `Organization`

Cicada also reads the other forms published guides use: the manufacturer
as an identifier, a contained or referenced `Organization`, a name only, or
an MVX code in `vaccineCode`; a positive lab `Observation` as evidence of
immunity; refuted or entered-in-error records are ignored. A `Bundle` of
the same resources (the Swiss `ch-vacd` request shape) is accepted too.
`test/input_forms_test.dart` has one test per form.

The output `Parameters` resource contains:
- `ImmunizationEvaluation` resources (one per evaluated dose per antigen)
- `ImmunizationRecommendation` resources (one per patient, with one recommendation entry per vaccine-group forecast)

## ImmDS Server

Cicada includes an HTTP server that implements the FHIR `$immds-forecast` operation:

```bash
dart run bin/server.dart -p 8080
```

The server accepts JSON or XML FHIR Parameters and returns the forecast result:
- `POST /$immds-forecast` — CDC/CDSi schedule
- `POST /$immds-forecast-who` — WHO EPI schedule

Both endpoints accept identical input. The server supports CORS headers for browser clients and has been tested against [NIST FITS](https://fits.nist.gov). NIST FITS: forecasts pass (70 values correct, 0 errors over 22 cases, 2026-08-29). FITS evaluations have never matched — see Test Results.

```bash
# WHO forecast
curl -X POST http://localhost:8080/\$immds-forecast-who \
  -H 'Content-Type: application/fhir+json' \
  -d @input.json
```

To expose the server for external testing (e.g., FITS):
```bash
ngrok http 8080
```

## CDC vs WHO Mode

Cicada supports two forecasting modes:

| Feature | CDC (CDSi) | WHO (EPI) |
|---------|-----------|-----------|
| Schedule | U.S. immunization schedule | WHO global recommendations |
| Antigens | 30+ (U.S. formulations) | 22 (global formulations) |
| Vaccines | DTaP, IPV, MMR, etc. | DTP, OPV+IPV, MR, pentavalent, etc. |
| Dose timing | 2/4/6 months | 6/10/14 weeks |
| Spec version | CDSi v4.66-508 | WHO position papers (2025) |
| Tested against | CDC's 1,425 published cases (1,088 healthy, 337 conditions); NIST FITS forecasts | No external test cases |

**WHO mode is unvalidated.** CDC publishes test cases. We found no WHO
equivalent (the WHO SMART immunization guide, draft v0.2.0, carries logic but
no expected forecasts), and cicada's WHO forecasts have not been checked
against an outside answer. Until
2026-11-01 WHO mode also used the CDC antigen list, so it returned the U.S.
schedule (zoster, RSV, MenB, varicella; no BCG). Treat WHO output as a draft
for review, not a recommendation.

Switch modes at runtime:
```dart
// Programmatic
setForecastMode(ForecastMode.who);
final result = forecastFromParameters(parameters, mode: ForecastMode.who);

// Or use the lower-level API
final forecastResult = evaluateForForecast(parameters, mode: ForecastMode.who);
```

## Architecture

```
FHIR Parameters
       │
       ▼
   ┌───────────┐     ┌──────────────────┐
   │   Parse    │────▶│   VaxPatient     │
   └───────────┘     │  (demographics,  │
                     │   doses, obs)    │
                     └──────────────────┘
                              │
                              ▼
                     ┌──────────────────┐
                     │   Antigen Map    │  CVX → disease mapping
                     └──────────────────┘
                              │
                  ┌───────────┼───────────┐
                  ▼           ▼           ▼
            ┌──────────┐┌──────────┐┌──────────┐
            │VaxAntigen││VaxAntigen││VaxAntigen│  One per disease
            │ Measles  ││ Tetanus  ││  HepB    │
            └──────────┘└──────────┘└──────────┘
                  │           │           │
                  ▼           ▼           ▼
            ┌──────────┐┌──────────┐┌──────────┐
            │ VaxGroup ││ VaxGroup ││ VaxGroup │  Vaccine groups
            │   MMR    ││DTaP/Tdap ││   HepB   │
            └──────────┘└──────────┘└──────────┘
                  │           │           │
                  ▼           ▼           ▼
            ┌──────────┐┌──────────┐┌──────────┐
            │VaxSeries ││VaxSeries ││VaxSeries │  Series + scoring
            └──────────┘└──────────┘└──────────┘
                  │           │           │
                  ▼           ▼           ▼
            ┌──────────┐┌──────────┐┌──────────┐
            │ VaxDose  ││ VaxDose  ││ VaxDose  │  Dose evaluation
            └──────────┘└──────────┘└──────────┘
                              │
                              ▼
                     ┌──────────────────┐
                     │ Vaccine Group    │  Aggregate across
                     │ Forecasts        │  multi-antigen groups
                     └──────────────────┘
                              │
                              ▼
                     FHIR Parameters (output)
```

## Generator

The supporting data (antigen definitions, schedule rules) is generated from source specifications:

```bash
# Full CDC pipeline
./generate.sh

# Or step by step:
dart cicada_generator/lib/xml_to_json.dart    # CDSi XML → JSON
dart cicada_generator/lib/main.dart           # Excel/JSON → Dart

# WHO pipeline (Excel → JSON → Dart)
dart cicada_generator/lib/main.dart --who
```

Generated files are written to `cicada/lib/generated_files/` (CDC) and `cicada/lib/generated_files/who/` (WHO). Do not hand-edit these files.

## Testing

```bash
cd cicada

# CDC healthy childhood and adult test cases (1,088 cases, v4.47 test data)
dart run test/healthy_test.dart

# CDC underlying-conditions test cases (337 cases, v4.6 test data)
dart run test/condition_test.dart
```

Results against CDSi supporting data 4.66-508 (2026-11-21):
- **Healthy**: 1087/1088 — one disagreement, `2018-0022`
- **Condition**: 303/337 (89.9%) — 34 disagreements (3 found 2026-12-30, when the suite began comparing the dose evaluations the engine reports; 6 on 2026-12-31, when a dose-number step that no rule states was removed)
- **FITS (external)**: **forecasts only.** 22 cases run 2026-08-29: **70
  forecast values correct, 0 errors.** **Evaluations have never matched** —
  every vaccination event comes back `Assessment: NO_MATCH` with 0 correct,
  including 2026-02-23 runs that predate all current work. 🛑 **The old
  "167/169 (98.8%)" counted forecasts only — do not quote it as an overall
  score.** The response was checked element-for-element against the ImmDS
  canonical `Parameters-parameters-out-example.json` and matches, including the
  OperationDefinition's `evaluation` 0..* / `recommendation` 1..1 parameter
  names. Four candidate causes were tested against FITS and **falsified**:
  targetDisease coding order (NO_MATCH with CVX first *and* with SNOMED first),
  `date` semantics, the `seriesDoses` choice type, and missing `id`/`meta`.
  Each was a real defect and was fixed anyway. The remaining cause is inside
  the FITS connector: NIST confirmed on 2026-08-31 that the bug is in their FHIR R4
  connector. **Do not reshape the response;** re-run once their fix is deployed.

Every one of the 35 disagreements is written up case by case in
`CDSI-DISPUTED-CASES.md`, with the clinical adjudication in `CDSI-OE-ADJUDICATED.md`.
23 have been put to an evidence review against current ACIP: most rule for
cicada against a stale CDC test row, three are defects in CDC's supporting data,
and where the review ruled against cicada the engine was fixed. One more fails deliberately: a rule that had made it pass appeared in no CDSi
specification and was removed rather than kept for the sake of the score.

The condition figure is out of **337**, not 777: the conditions workbook carries
439 empty rows after its last real case, and those were previously loaded as
test cases that matched no expectation and so asserted nothing. Both suites now
fail if any case has no id or no expectations to compare against.

## Implementation Guide

A FHIR Implementation Guide built with FSH is available in `cicada_ig/`. It defines profiles, code systems, value sets, and concept maps for the immunization forecasting domain.

View the published IG at: https://fhir-fli.github.io/fhir_fli_documentation/cicada_ig/index.html

## Credits

100% credit goes to the CDC and their [Clinical Decision Support for Immunization (CDSi)](https://www.cdc.gov/iis/cdsi/) team for the immunization logic specification, and to the WHO for their [Expanded Programme on Immunization](https://www.who.int/teams/immunization-vaccines-and-biologicals/essential-programme-on-immunization) position papers.

## Contact

[grey@fhirfli.dev](mailto:grey@fhirfli.dev)

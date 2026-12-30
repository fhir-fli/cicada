import 'package:cicada/cicada.dart';

/// One administered dose as one patient series evaluated it, for output.
typedef ReportedEvaluation = ({
  VaxDose dose,
  VaxSeries series,
  VaccineGroupForecast forecast,
});

/// The patient series whose dose evaluations speak for the patient: those each
/// vaccine group forecast was made from, in the order of the forecasts.
///
/// FORECASTVG-1 (Logic Specification v4.6, Table 9-2): a vaccine group
/// forecast contains the patient series forecasts "made from a patient series
/// that is identified as a best patient series" (section 8.8, Table 8-14).
/// A dose's evaluation is reported from those same series, so the evaluation
/// and the recommendation in one answer never come from different series.
/// Where a vaccine group has more than one forecast (Chapter 9: a patient
/// "may end up with more than 1 vaccine group forecast"), each one's series
/// is reported, naming itself.
///
/// Until 2026-12-30 the reply, the chart page and the app each took the first
/// prioritized series of the first series group instead. Against CDC's
/// expected evaluations that reported another status for 217 of 2,931 doses
/// (cicada_generator/results/dose_match_census.txt): an adult's pneumococcal
/// dose, valid in the series its forecast came from, read "not valid, too
/// old" from the childhood series.
List<VaxSeries> reportedSeries(ForecastResult result) {
  final seen = Set<VaxSeries>.identity();
  return [
    for (final forecasts in result.vaccineGroupForecasts.values)
      for (final forecast in forecasts)
        for (final series in forecast.contributingSeries)
          if (seen.add(series)) series,
  ];
}

/// Every evaluated dose of every series in [reportedSeries]: what the FHIR
/// reply sends as ImmunizationEvaluation, and what a display lists.
List<ReportedEvaluation> reportedEvaluations(ForecastResult result) {
  final seen = Set<VaxSeries>.identity();
  return [
    for (final forecasts in result.vaccineGroupForecasts.values)
      for (final forecast in forecasts)
        for (final series in forecast.contributingSeries)
          if (seen.add(series))
            for (final dose in series.doses)
              if (dose.evalStatus != null)
                (dose: dose, series: series, forecast: forecast),
  ];
}

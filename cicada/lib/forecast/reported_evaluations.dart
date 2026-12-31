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
/// One case is not a best patient series: when Table 8-14 selects none and
/// every series group's prioritized series is Aged Out, Not Recommended or
/// Contraindicated, the engine still makes a forecast saying so (a labelled
/// deviation in forecast.dart), and it stands on those prioritized series.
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

/// Every evaluated dose of every series in [reportedSeries] (FORECASTVG-1):
/// what the FHIR reply sends as ImmunizationEvaluation, and what a display
/// lists.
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

/// The reported evaluations of one dose that a published expectation is
/// about: those for the named antigens, within the named vaccine groups when
/// the dose was evaluated in one of them, and of the named series type.
///
/// CDC's test workbooks give a dose row the antigens of its vaccine, the
/// vaccine group of the case and, for the conditions workbook, a Series_Type.
/// A combination vaccine's other antigens are not the row's subject, and a
/// dose of another vaccine group entirely (the varicella dose in an MMR
/// live-virus case) is read in its own group. The CDC suites, the disputed
/// case report and the case audit all compare through this one function.
///
/// A query over [reportedEvaluations] (FORECASTVG-1); it decides nothing.
List<ReportedEvaluation> reportedEvaluationsOfDose(
  List<ReportedEvaluation> reported, {
  required String doseId,
  required Iterable<String> antigens,
  Set<String> vaccineGroups = const {},
  String? seriesType,
}) {
  final wanted = antigens.map((a) => a.toLowerCase()).toSet();
  var entries = reported
      .where(
        (e) =>
            e.dose.doseId == doseId &&
            wanted.contains(e.series.targetDisease.toLowerCase()),
      )
      .toList();
  final inGroups = entries
      .where((e) => vaccineGroups.contains(e.forecast.vaccineGroupName))
      .toList();
  if (inGroups.isNotEmpty) entries = inGroups;
  if (seriesType != null) {
    entries = entries
        .where(
          (e) =>
              e.series.series.seriesType == null ||
              e.series.series.seriesType.toString().toLowerCase() ==
                  seriesType.toLowerCase(),
        )
        .toList();
  }
  return entries;
}

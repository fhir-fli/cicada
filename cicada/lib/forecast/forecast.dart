import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:riverpod/riverpod.dart';

typedef ForecastResult = ({
  VaxPatient patient,
  Map<String, VaxAntigen> agMap,
  Map<String, List<VaccineGroupForecast>> vaccineGroupForecasts,

  /// The best patient series of each antigen, by target disease (Logic
  /// Specification v4.6 section 8.8, Table 8-14), decided once. Everything
  /// that speaks for the patient after selection (the forecast, a dose's
  /// reported evaluation, a display) reads this and never picks a series of
  /// its own.
  Map<String, List<VaxSeries>> bestPatientSeries,
});

class VaccineGroupForecast {
  new({
    required this.vaccineGroupName,
    required this.status,
    this.earliestDate,
    this.recommendedDate,
    this.pastDueDate,
    this.latestDate,
    required this.antigenNames,
    this.forecastCvxCodes = const [],
    this.forecastVaccineDescriptions = const [],
    this.doseNumber,
    this.isRiskForecast = false,
    this.seriesGroupName,
    this.seriesName,
    this.antigensNeedingDose = const [],
    this.supportingReferences = const <SupportingResource>[],
    this.forecastReason,
    this.administrativeGuidance,
    this.contraindicatedCvxCodes = const <String>[],
    this.contributingSeries = const <VaxSeries>[],
  });

  final String vaccineGroupName;
  final SeriesStatus status;
  final VaxDate? earliestDate;
  final VaxDate? recommendedDate;
  final VaxDate? pastDueDate;
  final VaxDate? latestDate;
  final List<String> antigenNames;

  /// CVX codes from preferableVaccine where forecastVaccineType == 'Y'
  final List<String> forecastCvxCodes;

  /// Corresponding vaccineType descriptions for each CVX code
  final List<String> forecastVaccineDescriptions;

  /// Target dose number (1-indexed)
  final int? doseNumber;

  /// Whether this forecast came from risk series.
  ///
  /// CDSi Chapter 9 intro blends "risk with risk and standard with standard",
  /// so a vaccine group holding both kinds of series group yields one forecast
  /// of each. This says which one this is.
  final bool isRiskForecast;

  /// The series group this forecast is scoped to (FORECASTVG-1), when it came
  /// from a single series group. Null when it aggregates several.
  final String? seriesGroupName;

  /// Why the engine forecast what it did, when it has a reason.
  ///
  /// Emitted as `recommendation.forecastReason`, whose ImmDS binding is
  /// example strength, so reasons outside that value set travel on a second
  /// coding rather than being dropped.
  final ForecastReason? forecastReason;

  /// The series' own administrative guidance from the CDSi supporting data.
  /// Emitted in `recommendation.description`.
  final String? administrativeGuidance;

  /// The series this forecast was built from.
  ///
  /// A vaccine group forecast reports one status and four dates, taken as the
  /// aggregate over these. Each series also has its own status, its own dates,
  /// and the component dates (minimum age, recommended age and interval
  /// windows, seasonal start) that produced them — all worked out and then
  /// merged away. They travel back in a per-series extension.
  final List<VaxSeries> contributingSeries;

  /// CVX codes ruled out for this patient by a vaccine contraindication.
  /// Emitted as `recommendation.contraindicatedVaccineCode`.
  final List<String> contraindicatedCvxCodes;

  /// The CDSi series name this forecast came from, verbatim, when it came from
  /// a single series. This is what goes in
  /// `ImmunizationRecommendation.recommendation.series` — "one possible path to
  /// achieve presumed immunity against a disease".
  final String? seriesName;

  /// FHIR references to the patient information that made this forecast's
  /// series apply — the Condition or Observation carrying the risk indication
  /// (CDSi Table 5-4). Empty for a standard series, which needs no indication.
  /// Emitted as `ImmunizationRecommendation.recommendation`
  /// `.supportingPatientInformation`.
  final List<SupportingResource> supportingReferences;

  /// Target diseases in this forecast whose best patient series still needs
  /// another dose. A fact about the series, reported so callers can see which
  /// antigens drive the forecast rather than only the blended status.
  final List<String> antigensNeedingDose;
}

/// The patient information that made [series] apply: for each risk series, the
/// resources asserting the observations its applicable indications name.
///
/// Uses [applicableIndications], the same Table 5-4 test that made the series
/// relevant in the first place, strict bound first and the relaxed bound only
/// if nothing passes — mirroring `relevantSeries`, so this reports the
/// indications the engine actually acted on rather than a second guess at them.
List<SupportingResource> _supportingReferences(
  VaxPatient patient,
  Iterable<VaxSeries> series,
) {
  final refs = <SupportingResource>{};
  for (final s in series) {
    if (s.series.seriesType != SeriesType.risk) continue;
    var applicable = applicableIndications(
      patient,
      s.series,
      requireBeginAge: true,
    );
    if (applicable.isEmpty) {
      applicable = applicableIndications(
        patient,
        s.series,
        requireBeginAge: false,
      );
    }
    for (final ind in applicable) {
      final code = ind.observationCode?.code;
      if (code == null) continue;
      refs.addAll(
        patient.observationSources[code] ?? const <SupportingResource>{},
      );
    }
  }
  final out = refs.toList()
    ..sort(
      (a, b) => '${a.reference}|${a.display}'.compareTo(
        '${b.reference}|${b.display}',
      ),
    );
  return out;
}

/// Multi-antigen vaccine groups derived from the active schedule data.
/// Falls back to CDSi defaults if the map is not available.
Map<String, List<String>> get _multiAntigenGroups {
  final derived = activeMultiAntigenGroups;
  if (derived.isNotEmpty) return derived;
  // CDSi fallback
  return const {
    'DTaP/Tdap/Td': ['Diphtheria', 'Tetanus', 'Pertussis'],
    'MMR': ['Measles', 'Mumps', 'Rubella'],
  };
}

/// CDSi Section 8.8 — Determine Best Patient Series (Table 8-14).
///
/// For each series group that has a prioritized patient series (from steps
/// 8.1–8.7), determines whether that prioritized series qualifies as a
/// "best patient series." Returns ALL best patient series for the antigen.
///
/// Multiple best series can coexist when they come from non-equivalent
/// series groups (e.g., a completed standard series and a not-complete risk
/// series). Table 8-14 rules:
///   Rule 1: Complete → best.
///   Rule 2: Not complete, not Evaluation Only, series type Risk → best.
///   Rule 3: Not complete, not Evaluation Only, not Risk, and no Risk
///           prioritized series in an equivalent series group → best.
///   Default: No best patient series for the series group.
/// The series groups Table 8-14 treats as "an equivalent series group" of a
/// prioritized patient series: the groups that series' own Equivalent Series
/// Groups value names.
///
/// Logic Specification v4.6, Table A-1 (page 110): an Equivalent Series Group
/// is "a series group which provides protection equivalent to an antigen
/// series". The supporting data stores the value per series, under a column
/// headed "Series Groups", and CDC's change history states the direction:
/// Polio 4.65, on the standard series' value 2, "Completion of a risk series
/// negates the need for completion of this series." The relation is one way
/// and per series: "Polio risk adult series" names no group, so a complete
/// standard series does not replace it, and HPV 4.45 took the value off the
/// risk 3-dose series because "These are not equivalent series groups."
///
/// Until 2026-12-30 two series groups counted as equivalent when their series
/// carried the same value. No CDC text says that, and it made a standard and
/// a risk series group equivalent in none of the 11 antigens that carry the
/// field (cicada/tool/equivalent_groups_census.dart: 15 of 17 group pairs
/// read the other way), so rule 3 of Table 8-14 never dropped a standard
/// series for a risk one and 202 of CDC's 337 condition cases held two
/// forecasts for one vaccine group. Under this reading 91 do
/// (cicada/tool/multi_forecast_census.dart).
Set<String> _equivalentSeriesGroups(VaxSeries prioritized, VaxAntigen antigen) {
  final named = prioritized.series.equivalentSeriesGroups;
  if (named == null || named == EquivalentSeriesGroups.none) return const {};
  final key = named.toString();
  return antigen.groups.containsKey(key) ? {key} : const {};
}

/// KNOWN DEVIATION from Table 8-14 (section 8.8), which has no such step:
/// when a risk series group's prioritized series is Aged Out or Not
/// Recommended, another risk series of the group that is Not Complete stands
/// for the group (scoring picked an age-restricted product series the
/// patient is outside of). The latest candidate earliest date wins. Null when
/// there is none, or [pri] is not a risk series.
VaxSeries? _riskFallback(VaxSeries pri, VaxGroup? group) {
  if (group == null || pri.series.seriesType != SeriesType.risk) return null;
  VaxSeries? fallback;
  for (final c in group.series) {
    if (c == pri ||
        c.series.seriesType != SeriesType.risk ||
        c.seriesStatus != SeriesStatus.notComplete) {
      continue;
    }
    if (fallback == null ||
        (c.candidateEarliestDate != null &&
            (fallback.candidateEarliestDate == null ||
                c.candidateEarliestDate! > fallback.candidateEarliestDate!))) {
      fallback = c;
    }
  }
  return fallback;
}

/// KNOWN DEVIATION from Table 8-14 (section 8.8): whether the engine keeps
/// the series group of [pri] from having a best patient series, where the
/// table's rule 2 would make a risk [pri] best whatever its status. Aged Out
/// and Not Recommended series are dismissed (with [_riskFallback] none stands
/// in), and so is a contraindicated series the patient is too young to start
/// (Table A-1, Minimum Age To Start).
bool _setAside(VaxSeries pri, VaxGroup? group) =>
    ((pri.seriesStatus == SeriesStatus.agedOut ||
            pri.seriesStatus == SeriesStatus.notRecommended) &&
        _riskFallback(pri, group) == null) ||
    (pri.seriesStatus == SeriesStatus.contraindicated &&
        pri.beforeMinimumAgeToStart);

/// Section 8.8, Table 8-14: which prioritized patient series are best patient
/// series. The equivalence it asks about is [_equivalentSeriesGroups].
List<VaxSeries> _determineBestPatientSeries(VaxAntigen antigen) {
  // One prioritized patient series per series group, from sections 8.1 to
  // 8.7 (VaxGroup.selectPrioritizedSeries, run for contraindicated antigens
  // too). Table 8-14 applies only to a group that has one.
  final prioritizedByGroup = <String, VaxSeries>{
    for (final entry in antigen.groups.entries)
      if (entry.value.prioritizedSeries.isNotEmpty)
        entry.key: entry.value.prioritizedSeries.first,
  };

  // Apply Table 8-14 to each prioritized series.
  final bestSeries = <VaxSeries>[];
  prioritizedByGroup.forEach((groupKey, pri) {
    ForecastTrace.current?.log(
      '8.14 best patient series',
      '${antigen.targetDisease} group $groupKey',
      'prioritized="${pri.series.seriesName}" type=${pri.series.seriesType} '
          'status=${pri.seriesStatus} '
          'equivalent=${_equivalentSeriesGroups(pri, antigen)}',
    );
  });

  for (final entry in prioritizedByGroup.entries) {
    final groupKey = entry.key;
    final pri = entry.value;

    // Rule 1: Is the prioritized patient series a complete patient series?
    if (pri.seriesStatus == SeriesStatus.complete ||
        pri.seriesStatus == SeriesStatus.immune) {
      bestSeries.add(pri);
      continue;
    }

    // The series groups this prioritized series names as equivalent.
    final equivalentGroupKeys = _equivalentSeriesGroups(pri, antigen);

    // Is there a prioritized patient series that is a complete patient
    // series in an equivalent series group?
    var completeInEquivalent = false;
    for (final eqKey in equivalentGroupKeys) {
      final eqPri = prioritizedByGroup[eqKey];
      if (eqPri != null &&
          (eqPri.seriesStatus == SeriesStatus.complete ||
              eqPri.seriesStatus == SeriesStatus.immune)) {
        completeInEquivalent = true;
        break;
      }
    }

    if (completeInEquivalent) {
      // Default: no best (equivalent group already complete).
      continue;
    }

    // Is the series type 'Evaluation Only'?
    if (pri.series.seriesType == SeriesType.evaluationOnly) {
      // Default: no best.
      continue;
    }

    // KNOWN DEVIATION (Table 8-14 has no such step; see [_setAside]).
    // Series that are Aged Out or Not Recommended are not active — they
    // represent dismissed series (patient outside age range or conditions
    // not met) and should not propagate to the vaccine group level.
    // However, when the prioritized series in a risk group is aged out but
    // other non-aged-out risk series exist in the same group, use one of
    // those as a fallback (the patient still qualifies for the risk series
    // but the scoring picked an age-restricted product series).
    // A contraindicated series never reached the minimum age to start gate
    // in VaxSeries.forecast (Table A-1, CDC-REPORT.md finding 15), so it is
    // asked here: a series the patient cannot start does not speak for them.
    if (pri.seriesStatus == SeriesStatus.contraindicated &&
        pri.beforeMinimumAgeToStart) {
      continue;
    }
    if (pri.seriesStatus == SeriesStatus.agedOut ||
        pri.seriesStatus == SeriesStatus.notRecommended) {
      final fallback = _riskFallback(pri, antigen.groups[groupKey]);
      if (fallback != null) bestSeries.add(fallback);
      continue;
    }

    // Rule 2: Is the series type 'Risk'?
    if (pri.series.seriesType == SeriesType.risk) {
      bestSeries.add(pri);
      continue;
    }

    // Rule 3: Is there a prioritized patient series with a series type
    // of 'Risk' in an equivalent series group?
    var riskInEquivalent = false;
    for (final eqKey in equivalentGroupKeys) {
      final eqPri = prioritizedByGroup[eqKey];
      // KNOWN DEVIATION, the other half of the one above: a risk series
      // this function has itself set aside (Aged Out or Not Recommended
      // with no other risk series to stand for the group, or one the
      // patient is too young to start) does not take a routine series'
      // place. By the table's letter it would, and the patient would be
      // told "Not Recommended" for a routine dose that is due: a woman
      // over 75 whose record still says pregnant lost "RSV 75 years+
      // 1-dose series" to "RSV risk pregnant 1-dose series".
      if (eqPri != null &&
          eqPri.series.seriesType == SeriesType.risk &&
          !_setAside(eqPri, antigen.groups[eqKey])) {
        riskInEquivalent = true;
        break;
      }
    }

    if (!riskInEquivalent) {
      // Rule 3: No risk in equivalent → this is a best series.
      bestSeries.add(pri);
      continue;
    }

    // Default: no best (a risk series in an equivalent group takes
    // precedence over this non-complete standard series).
  }

  ForecastTrace.current?.log(
    '8.14 best patient series',
    antigen.targetDisease,
    'best=${bestSeries.map((e) => e.series.seriesName).toList()}',
  );
  return bestSeries;
}

/// FORECASTPRIORITY-1: A patient series forecast is a priority forecast if
/// the target dose includes at least one preferable interval and each
/// preferable interval has an interval priority flag of 'Y'.
/// Note: CDSi v4.64 supporting data uses "override" instead of "Y" for all
/// interval priorities, so we treat both values as satisfying the condition.
/// FORECASTPRIORITY-1: a patient series forecast is a *priority* forecast when
/// the target dose it forecasts includes at least one preferable interval and
/// every preferable interval for that dose has an interval priority flag of
/// 'Y'.
bool _isPriorityForecast(VaxSeries series) {
  final td = series.targetDose;
  if (td >= (series.series.seriesDose?.length ?? 0)) return false;
  final seriesDose = series.series.seriesDose![td];
  final prefIntervals = seriesDose.preferableInterval;
  if (prefIntervals == null || prefIntervals.isEmpty) return false;
  return prefIntervals.every(
    (i) => i.intervalPriority == 'Y' || i.intervalPriority == 'override',
  );
}

/// Table 9-4: what is the vaccine group status of a vaccine group forecast for
/// a multiple antigen vaccine group? Its condition rows are asked in this
/// order — Contraindicated, then Aged Out, then Not Recommended, then Not
/// Complete — and the tests below follow them.
///
/// Previously labelled FORECASTVG-1, which is a different rule: that one says
/// which patient series forecasts are *contained in* a vaccine group forecast,
/// and says nothing about deriving a status.
SeriesStatus _aggregateStatus(List<SeriesStatus> statuses) {
  // Contraindicated if any
  if (statuses.any((s) => s == SeriesStatus.contraindicated)) {
    return SeriesStatus.contraindicated;
  }
  // Aged out if any
  if (statuses.any((s) => s == SeriesStatus.agedOut)) {
    return SeriesStatus.agedOut;
  }
  // Not recommended if any
  if (statuses.any((s) => s == SeriesStatus.notRecommended)) {
    return SeriesStatus.notRecommended;
  }
  // Not complete if any
  if (statuses.any((s) => s == SeriesStatus.notComplete)) {
    return SeriesStatus.notComplete;
  }
  // Immune if all immune
  if (statuses.every((s) => s == SeriesStatus.immune)) {
    return SeriesStatus.immune;
  }
  // Complete if all complete or immune
  if (statuses.every(
    (s) => s == SeriesStatus.complete || s == SeriesStatus.immune,
  )) {
    return SeriesStatus.complete;
  }
  return SeriesStatus.notComplete;
}

/// Extracts forecast CVX codes, descriptions, and dose number from a series.
///
/// FORECASTRECVAC-1: a series dose vaccine is a *recommended* series dose
/// vaccine only if it is a preferable vaccine, its forecast vaccine type flag
/// is 'Y', no vaccine contraindication involves its vaccine type, and the
/// forecast's earliest or adjusted recommended date falls inside its begin/end
/// age range. Table 7-12 assumes that flag is 'N' when empty, so a vaccine that
/// is not marked is deliberately not recommended.
///
/// There is deliberately no fallback when nothing carries the flag: the
/// recommended set is empty, which is what FORECASTRECVAC-1 gives. A fallback
/// to the first preferable vaccine used to sit here, justified by NIST FITS
/// expecting at least one vaccineCode per recommendation — a conformance
/// tester's requirement, not a rule — and it recommended vaccines the
/// supporting data does not mark as forecastable. Removed 2026-08-28; revisit
/// only against FITS itself, and as a response-shaping concern rather than by
/// changing what the engine recommends.
({List<String> cvx, List<String> desc, int? doseNum})
_extractForecastVaccineInfo(VaxSeries series) {
  final td = series.targetDose;
  final seriesDoses = series.series.seriesDose;
  if (seriesDoses == null || td >= seriesDoses.length) {
    return (cvx: <String>[], desc: <String>[], doseNum: null);
  }
  final prefVaccines = seriesDoses[td].preferableVaccine;
  final cvxCodes = <String>[];
  final descriptions = <String>[];
  if (prefVaccines != null) {
    for (final v in prefVaccines) {
      if (v.forecastVaccineType == 'Y' && v.cvx != null) {
        cvxCodes.add(v.cvx!);
        descriptions.add(v.vaccineType ?? '');
      }
    }
  }
  // FORECASTDN-1: the forecast dose number is the count of satisfied target
  // doses plus 1; for a series dose with a seasonal recommendation start date,
  // only target doses whose dose administered is on or after that date.
  //
  // Chapter 6 step 5a: satisfying a recurring target dose initialises "a new
  // target dose identical to the current target dose", so every recurrence is
  // its own target dose and counts. `evaluatedTargetDose` is keyed by series
  // dose position and holds a recurring position once however often it was
  // satisfied, so counting its entries undercounted: 8 valid DTaP/Tdap/Td
  // doses with two adult boosters forecast dose 8, not 9. `evaluatedDoses`
  // holds exactly one dose per satisfied target dose (markDoseValid, Table
  // 6-31), so count those.
  var satisfiedCount = 0;
  for (final dose in series.evaluatedDoses) {
    final tdIdx = dose.targetDoseSatisfied;
    if (tdIdx < 0) continue;
    final sdose = tdIdx < seriesDoses.length ? seriesDoses[tdIdx] : null;
    final seasonalStart = sdose?.seasonalRecommendation?.startDate;
    if (seasonalStart != null &&
        seasonalStart.isNotEmpty &&
        dose.dateGiven < VaxDate.fromString(seasonalStart)) {
      continue;
    }
    satisfiedCount++;
  }
  final doseNum = satisfiedCount + 1;
  return (cvx: cvxCodes, desc: descriptions, doseNum: doseNum);
}

/// Build vaccine group forecasts from per-antigen results
/// The reason, guidance and contraindicated products carried by a set of
/// series, for the forecast that covers them.
///
/// A vaccine group forecast can blend several best patient series. Take the
/// first reason present, join distinct guidance, and union the contraindicated
/// CVX codes, so nothing the engine worked out is dropped on aggregation.
({ForecastReason? reason, String? guidance, List<String> contraCvx})
_forecastDetail(Iterable<VaxSeries> series) {
  ForecastReason? reason;
  final guidance = <String>{};
  final contraCvx = <String>{};
  for (final s in series) {
    // A dose on hold speaks for the group over any other reason
    // (OpenEvidence 2026-12-28, [ForecastReason.isOnHold]).
    if (s.forecastReason?.isOnHold ?? false) {
      reason = s.forecastReason;
    }
    reason ??= s.forecastReason;
    if (s.administrativeGuidance.trim().isNotEmpty) {
      guidance.add(s.administrativeGuidance.trim());
    }
    contraCvx.addAll(s.contraindicatedCvxCodes);
  }
  return (
    reason: reason,
    guidance: guidance.isEmpty ? null : guidance.join('\n'),
    contraCvx: contraCvx.toList()..sort(),
  );
}

Map<String, List<VaccineGroupForecast>> _aggregateVaccineGroupForecasts(
  Map<String, VaxAntigen> agMap,
  VaxPatient patient,
  Map<String, List<VaxSeries>> bestPatientSeries,
) {
  // Group antigens by vaccineGroupName
  final byGroup = <String, List<VaxAntigen>>{};
  for (final antigen in agMap.values) {
    byGroup.putIfAbsent(antigen.vaccineGroupName, () => []).add(antigen);
  }

  final result = <String, List<VaccineGroupForecast>>{};

  for (final entry in byGroup.entries) {
    final groupName = entry.key;
    final antigens = entry.value;
    final isMultiAntigen = _multiAntigenGroups.containsKey(groupName);

    if (!isMultiAntigen || antigens.length <= 1) {
      // Single-antigen group: collect all best patient series (Table 8-14).
      // Multiple best series can exist from non-equivalent groups.
      final antigen = antigens.first;
      final bestList = bestPatientSeries[antigen.targetDisease]!;
      if (bestList.isEmpty) {
        // KNOWN DEVIATION: Table 8-14 selected no best patient series, so by
        // FORECASTVG-1 the vaccine group has no forecast. One is made all
        // the same when every series group's prioritized series (sections
        // 8.1 to 8.7) is Aged Out, Not Recommended or Contraindicated, so
        // the reader is told that, and the doses still have an evaluation.
        // It stands on each group's prioritized series, the series CDSi
        // itself chose to represent the group; never on a series picked
        // here (until 2026-12-30 a group with none lent its first series).
        // A series the patient is too young to start (Table A-1, Minimum Age
        // To Start; CDC-REPORT.md finding 15) does not speak for them while
        // another does: a 19-month-old's RSV dose is not reported from "RSV
        // 75 years+ 1-dose series".
        final everyPrioritized = <VaxSeries>[
          for (final group in antigen.groups.values)
            if (group.prioritizedSeries.isNotEmpty)
              group.prioritizedSeries.first,
        ];
        final startable = everyPrioritized
            .where(
              (s) =>
                  !(s.forecastReason ==
                          ForecastReason
                              .patientHasNotReachedTheMinimumAgeToStart ||
                      (s.seriesStatus == SeriesStatus.contraindicated &&
                          s.beforeMinimumAgeToStart)),
            )
            .toList();
        final allPrioritized = startable.isEmpty ? everyPrioritized : startable;
        if (allPrioritized.isNotEmpty) {
          final statuses = everyPrioritized.map((s) => s.seriesStatus).toList();
          final aggregated = _aggregateStatus(statuses);
          if (aggregated == SeriesStatus.agedOut ||
              aggregated == SeriesStatus.notRecommended ||
              aggregated == SeriesStatus.contraindicated) {
            final detail = _forecastDetail(allPrioritized);
            (result[groupName] ??= <VaccineGroupForecast>[]).add(
              VaccineGroupForecast(
                vaccineGroupName: groupName,
                status: aggregated,
                antigenNames: [antigen.targetDisease],
                forecastReason: detail.reason,
                administrativeGuidance: detail.guidance,
                contraindicatedCvxCodes: detail.contraCvx,
                contributingSeries: allPrioritized,
                // A forecast that stands only on risk series is a risk
                // forecast (Chapter 9 intro: risk with risk, standard with
                // standard); one that mixes them describes the whole
                // vaccine group and is left unmarked.
                isRiskForecast: allPrioritized.every(
                  (s) => s.series.seriesType == SeriesType.risk,
                ),
              ),
            );
          }
        }
        continue;
      }

      // CDSi Chapter 9 intro: "For antigens which contain non-equivalent
      // series groups (e.g., multiple best patient series), it is important
      // to only blend best patient series of the same series type (e.g.,
      // risk with risk and standard with standard). Patients in this
      // situation may end up with more than 1 vaccine group forecast."
      //
      // So partition the best patient series by series type and emit one
      // vaccine group forecast per partition. The engine does not choose
      // between them — the spec says the patient has both, and FORECASTVG-1
      // scopes a forecast to a series group, not to a vaccine group.
      final riskBest = bestList
          .where((s) => s.series.seriesType == SeriesType.risk)
          .toList();
      final standardBest = bestList
          .where((s) => s.series.seriesType != SeriesType.risk)
          .toList();

      // When both kinds are present the risk series may not see childhood
      // doses, which were given before its minimum age. Count its dose
      // number from the union of valid doses across all best series so a
      // prior valid dose counts whichever series evaluated it.
      //
      // Not for the series after a stem cell transplant, dated or not: CDC's
      // data gives it "regardless of vaccination history", and the childhood
      // doses are the ones that did not count in it (OpenEvidence 2026-12-29:
      // "Earlier doses do not substitute"), so it keeps its own dose number.
      int? riskUnionDoseNum;
      final afterTransplant = riskBest.any(
        (s) => intervalFromTransplantDate(s.series) != null,
      );
      if (riskBest.isNotEmpty && standardBest.isNotEmpty && !afterTransplant) {
        final uniqueValidDoseIds = <String>{};
        for (final s in bestList) {
          for (final d in s.evaluatedDoses) {
            uniqueValidDoseIds.add(d.doseId);
          }
        }
        riskUnionDoseNum = uniqueValidDoseIds.length + 1;
      }

      final partitions = <List<VaxSeries>>[];
      if (riskBest.isNotEmpty) partitions.add(riskBest);
      if (standardBest.isNotEmpty) {
        // Exclude aged-out series from the standard forecast unless every
        // standard series is aged out.
        final nonAgedOut = standardBest
            .where((s) => s.seriesStatus != SeriesStatus.agedOut)
            .toList();
        partitions.add(nonAgedOut.isNotEmpty ? nonAgedOut : standardBest);
      }

      for (final part in partitions) {
        final partIsRisk = part.first.series.seriesType == SeriesType.risk;
        final partDoseNum = partIsRisk ? riskUnionDoseNum : null;

        if (part.length == 1) {
          // SINGLEANTVG-1: single best → use its status and dates directly.
          final best = part.first;
          final vaxInfo = _extractForecastVaccineInfo(best);
          final detail = _forecastDetail(<VaxSeries>[best]);
          (result[groupName] ??= <VaccineGroupForecast>[]).add(
            VaccineGroupForecast(
              vaccineGroupName: groupName,
              status: best.seriesStatus,
              earliestDate: best.candidateEarliestDate,
              recommendedDate: best.adjustedRecommendedDate,
              pastDueDate: best.adjustedPastDueDate,
              latestDate: best.latestDate,
              antigenNames: [antigen.targetDisease],
              forecastCvxCodes: vaxInfo.cvx,
              forecastVaccineDescriptions: vaxInfo.desc,
              doseNumber: partDoseNum ?? vaxInfo.doseNum,
              isRiskForecast: partIsRisk,
              seriesGroupName: best.series.selectSeries?.seriesGroupName,
              seriesName: best.series.seriesName,
              supportingReferences: _supportingReferences(patient, <VaxSeries>[
                best,
              ]),
              antigensNeedingDose: best.shouldRecieveAnotherDose
                  ? <String>[antigen.targetDisease]
                  : const <String>[],
              forecastReason: detail.reason,
              administrativeGuidance: detail.guidance,
              contraindicatedCvxCodes: detail.contraCvx,
              contributingSeries: <VaxSeries>[best],
            ),
          );
        } else {
          // Several best series of the SAME type from non-equivalent series
          // groups. Aggregate status per Table 9-4, dates per SINGLEANTVG-2.
          final statuses = part.map((s) => s.seriesStatus).toList();
          final status = _aggregateStatus(statuses);

          VaxDate? earliest;
          VaxDate? recommended;
          VaxDate? pastDue;
          VaxDate? latest;
          for (final s in part) {
            if (s.candidateEarliestDate != null &&
                (earliest == null || s.candidateEarliestDate! < earliest)) {
              earliest = s.candidateEarliestDate;
            }
            if (s.adjustedRecommendedDate != null &&
                (recommended == null ||
                    s.adjustedRecommendedDate! < recommended)) {
              recommended = s.adjustedRecommendedDate;
            }
            if (s.adjustedPastDueDate != null &&
                (pastDue == null || s.adjustedPastDueDate! < pastDue)) {
              pastDue = s.adjustedPastDueDate;
            }
            if (s.latestDate != null &&
                (latest == null || s.latestDate! < latest)) {
              latest = s.latestDate;
            }
          }

          final partSeriesNames = <String>{};
          final partSeriesGroupNames = <String>{};
          for (final s in part) {
            final n = s.series.seriesName;
            if (n != null) partSeriesNames.add(n);
            final g = s.series.selectSeries?.seriesGroupName;
            if (g != null) partSeriesGroupNames.add(g);
          }

          // Table 9-4 and SINGLEANTVG-2 take the status and dates from the
          // series that still need a dose, so the dose number, the vaccine
          // and the reason are read from those first. Until 2026-12-30 they
          // came from the first series listed: an adult with a complete
          // childhood pneumococcal series and the 50+ dose due read "Not
          // Complete, overdue" with the reason "Patient series is complete"
          // and no dose number.
          final needing = part
              .where((s) => s.shouldRecieveAnotherDose)
              .toList();
          final vaxInfo = _extractForecastVaccineInfo(
            needing.isEmpty ? part.first : needing.first,
          );
          final detail = _forecastDetail(part);
          // A series that needs a dose may carry no reason; a finished
          // series' reason must not stand in for it.
          final blendedReason = needing.isEmpty
              ? detail.reason
              : _forecastDetail(needing).reason;
          (result[groupName] ??= <VaccineGroupForecast>[]).add(
            VaccineGroupForecast(
              vaccineGroupName: groupName,
              status: status,
              earliestDate: earliest,
              recommendedDate: recommended,
              pastDueDate: pastDue,
              latestDate: latest,
              antigenNames: [antigen.targetDisease],
              forecastCvxCodes: vaxInfo.cvx,
              forecastVaccineDescriptions: vaxInfo.desc,
              doseNumber: partDoseNum ?? vaxInfo.doseNum,
              isRiskForecast: partIsRisk,
              antigensNeedingDose: part.any((s) => s.shouldRecieveAnotherDose)
                  ? <String>[antigen.targetDisease]
                  : const <String>[],
              // `series` is 0..1, so name it only when these agree on one.
              seriesName: partSeriesNames.length == 1
                  ? partSeriesNames.first
                  : null,
              seriesGroupName: partSeriesGroupNames.length == 1
                  ? partSeriesGroupNames.first
                  : null,
              supportingReferences: _supportingReferences(patient, part),
              forecastReason: blendedReason,
              administrativeGuidance: detail.guidance,
              contraindicatedCvxCodes: detail.contraCvx,
              contributingSeries: part,
            ),
          );
        }
      }
      continue;
    }

    // Multi-antigen group: aggregate per CDSi Chapter 9

    // Cache best series per antigen for reuse in priority check.
    final bestByAntigen = <String, List<VaxSeries>>{};
    for (final antigen in antigens) {
      bestByAntigen[antigen.targetDisease] =
          bestPatientSeries[antigen.targetDisease]!;
    }

    // CDSi Chapter 9 intro, and section 4.4 for this exact vaccine group:
    // "For vaccine groups which contain non-equivalent series groups, it is
    // important to only blend best patient series of the same series type
    // (e.g., risk with risk and standard with standard). Patients in this
    // situation may end up with more than 1 vaccine group forecast."
    //
    // Blending across types produced nonsense. A 28-year-old pregnant patient
    // has a pertussis risk series forecasting during the pregnancy and a
    // childhood standard series that can never age out — its doses carry no
    // maxAge — still forecasting from her 7th birthday in 1995. Blending took
    // the earliest of the two, so the vaccine group answered 1995.
    //
    // So run the aggregation once per series type present and emit a forecast
    // for each. The engine does not choose between them; the last sentence of
    // the passage says the patient has both.
    bool typePresent({required bool risk}) => antigens.any(
      (a) => bestByAntigen[a.targetDisease]!.any(
        (s) => (s.series.seriesType == SeriesType.risk) == risk,
      ),
    );
    final passes = <bool>[
      if (typePresent(risk: true)) true,
      if (typePresent(risk: false)) false,
    ];

    for (final forRisk in passes) {
      final passBest = <String, List<VaxSeries>>{
        for (final VaxAntigen a in antigens)
          a.targetDisease: bestByAntigen[a.targetDisease]!
              .where((s) => (s.series.seriesType == SeriesType.risk) == forRisk)
              .toList(),
      };

      final statuses = <SeriesStatus>[];
      final earliestDates = <VaxDate>[];
      final recommendedDates = <VaxDate>[];
      final pastDueDates = <VaxDate>[];
      final latestDates = <VaxDate>[];
      final antigenNames = <String>[];
      final antigensNeedingDose = <String>[];
      // ImmunizationRecommendation.recommendation.series is 0..1, so it can
      // name the series only when every antigen in this pass agrees on one.
      final passSeriesNames = <String>{};
      final passSeriesGroupNames = <String>{};

      for (final antigen in antigens) {
        final bestList = passBest[antigen.targetDisease]!;
        if (bestList.isEmpty) continue;
        antigenNames.add(antigen.targetDisease);
        if (bestList.any((s) => s.shouldRecieveAnotherDose)) {
          antigensNeedingDose.add(antigen.targetDisease);
        }
        for (final s in bestList) {
          final n = s.series.seriesName;
          if (n != null) passSeriesNames.add(n);
          final g = s.series.selectSeries?.seriesGroupName;
          if (g != null) passSeriesGroupNames.add(g);
        }
        for (final best in bestList) {
          statuses.add(best.seriesStatus);
          if (best.candidateEarliestDate != null) {
            earliestDates.add(best.candidateEarliestDate!);
          }
          if (best.adjustedRecommendedDate != null) {
            recommendedDates.add(best.adjustedRecommendedDate!);
          }
          if (best.adjustedPastDueDate != null) {
            pastDueDates.add(best.adjustedPastDueDate!);
          }
          if (best.latestDate != null) {
            latestDates.add(best.latestDate!);
          }
        }
      }

      ForecastTrace.current?.log(
        '9 vaccine group aggregation',
        groupName,
        'antigens=${antigens.map((a) => a.targetDisease).toList()} '
            'statuses=$statuses earliest=$earliestDates '
            'recommended=$recommendedDates',
      );
      if (statuses.isEmpty) continue;

      // FORECASTVG-1: status
      final vgStatus = _aggregateStatus(statuses);

      // MULTIANTVG-1: earliest date per CDSi Table 9-5.
      // Two branches depending on whether any forecast is a "priority
      // patient series forecast" (FORECASTPRIORITY-1).
      //
      // Branch 1 (any priority): the later of
      //   (a) the earliest date of all patient series forecasts, and
      //   (b) the latest dose date administered for a vaccine in this group.
      //
      // Branch 2 (no priority): the latest earliest date of all patient
      //   series forecasts (i.e., max of per-antigen earliest dates).
      var anyPriority = false;
      for (final antigen in antigens) {
        for (final best in passBest[antigen.targetDisease]!) {
          if (_isPriorityForecast(best)) {
            anyPriority = true;
            break;
          }
        }
        if (anyPriority) break;
      }

      VaxDate? vgEarliest;
      if (earliestDates.isNotEmpty) {
        if (anyPriority) {
          // Branch 1: min of all earliests, floored at latest dose date
          vgEarliest = earliestDates.reduce((a, b) => a < b ? a : b);
          VaxDate? latestDoseDate;
          for (final antigen in antigens) {
            for (final group in antigen.groups.values) {
              for (final s in group.series) {
                for (final dose in s.doses) {
                  if (latestDoseDate == null ||
                      dose.dateGiven > latestDoseDate) {
                    latestDoseDate = dose.dateGiven;
                  }
                }
              }
            }
          }
          if (latestDoseDate != null && vgEarliest < latestDoseDate) {
            vgEarliest = latestDoseDate;
          }
        } else {
          // Branch 2: max of all earliests (latest earliest date)
          vgEarliest = earliestDates.reduce((a, b) => a > b ? a : b);
        }
      }

      // FORECASTVG-2: recommended = max(min(all recommendeds), vgEarliest)
      VaxDate? vgRecommended;
      if (recommendedDates.isNotEmpty) {
        final minRecommended = recommendedDates.reduce((a, b) => a < b ? a : b);
        if (vgEarliest != null) {
          vgRecommended = vgEarliest > minRecommended
              ? vgEarliest
              : minRecommended;
        } else {
          vgRecommended = minRecommended;
        }
      }

      // FORECASTVG-3: past due = max(min(all past dues), vgEarliest)
      VaxDate? vgPastDue;
      if (pastDueDates.isNotEmpty) {
        final minPastDue = pastDueDates.reduce((a, b) => a < b ? a : b);
        if (vgEarliest != null) {
          vgPastDue = vgEarliest > minPastDue ? vgEarliest : minPastDue;
        } else {
          vgPastDue = minPastDue;
        }
      }

      // FORECASTVG-4: latest = min(all latest dates)
      VaxDate? vgLatest;
      if (latestDates.isNotEmpty) {
        vgLatest = latestDates.reduce((a, b) => a < b ? a : b);
      }

      // For multi-antigen groups, collect vaccine info from each antigen.
      // FORECASTDN-2: use min doseNum when administerFullVaccineGroup='Y',
      // max when 'N'.
      // When both risk and non-risk best series exist for an antigen, use
      // the union of unique valid doses across ALL best series + 1 so that
      // prior valid doses from the standard series are counted even when the
      // risk series can't see them (e.g., ART re-vaccination).
      var multiVaxInfo = (
        cvx: <String>[],
        desc: <String>[],
        doseNum: null as int?,
      );
      final doseNums = <int>[];
      for (final antigen in antigens) {
        final allBest = bestByAntigen[antigen.targetDisease]!;
        final bestList = passBest[antigen.targetDisease]!;
        if (bestList.isNotEmpty) {
          // Determine which series to use for vaccine info.
          // Prefer a Not Complete risk series; fall back to any Not Complete
          // series; last resort is bestList.first (may be Complete → null
          // doseNum, handled below).
          final riskBest = allBest
              .where((s) => s.series.seriesType == SeriesType.risk)
              .toList();
          final notCompleteRisk = riskBest
              .where(
                (s) =>
                    s.seriesStatus != SeriesStatus.complete &&
                    s.seriesStatus != SeriesStatus.immune,
              )
              .toList();
          final infoSeries = notCompleteRisk.isNotEmpty
              ? notCompleteRisk.first
              : bestList.firstWhere(
                  (s) =>
                      s.seriesStatus != SeriesStatus.complete &&
                      s.seriesStatus != SeriesStatus.immune,
                  orElse: () => bestList.first,
                );
          final info = _extractForecastVaccineInfo(infoSeries);
          if (info.cvx.isNotEmpty && multiVaxInfo.cvx.isEmpty) {
            multiVaxInfo = info;
          }
          // When mixed risk + non-risk best series exist, count unique valid
          // doses across ALL best series so prior valid doses are reflected
          // regardless of which series evaluated them. Two specific cases:
          // 1. Risk series has no evaluated doses (ART re-vaccination: prior
          //    standard doses count toward the risk forecast).
          // 2. Risk series is Complete (e.g., 1-dose travel series finished;
          //    its valid doses should count toward the standard forecast).
          var antigenDoseNum = info.doseNum;
          if (riskBest.isNotEmpty &&
              riskBest.length < allBest.length &&
              (riskBest.first.evaluatedDoses.isEmpty ||
                  riskBest.first.seriesStatus == SeriesStatus.complete ||
                  riskBest.first.seriesStatus == SeriesStatus.immune)) {
            final uniqueValidDoseIds = <String>{};
            for (final s in allBest) {
              for (final d in s.evaluatedDoses) {
                uniqueValidDoseIds.add(d.doseId);
              }
            }
            antigenDoseNum = uniqueValidDoseIds.length + 1;
          }
          if (antigenDoseNum != null) {
            doseNums.add(antigenDoseNum);
          }
        }
      }
      if (doseNums.isNotEmpty) {
        // Look up administerFullVaccineGroup flag
        final vgList = activeScheduleData.vaccineGroups?.vaccineGroup?.where(
          (g) => g.name == groupName,
        );
        final vgDef = (vgList != null && vgList.isNotEmpty)
            ? vgList.first
            : null;
        final useMin = vgDef?.administerFullVaccineGroup?.toString() == 'Yes';
        final aggregatedDoseNum = useMin
            ? doseNums.reduce((a, b) => a < b ? a : b)
            : doseNums.reduce((a, b) => a > b ? a : b);
        multiVaxInfo = (
          cvx: multiVaxInfo.cvx,
          desc: multiVaxInfo.desc,
          doseNum: aggregatedDoseNum,
        );
      }

      final multiDetail = _forecastDetail(passBest.values.expand((l) => l));
      (result[groupName] ??= <VaccineGroupForecast>[]).add(
        VaccineGroupForecast(
          vaccineGroupName: groupName,
          status: vgStatus,
          earliestDate: vgEarliest,
          recommendedDate: vgRecommended,
          pastDueDate: vgPastDue,
          latestDate: vgLatest,
          antigenNames: antigenNames,
          forecastCvxCodes: multiVaxInfo.cvx,
          forecastVaccineDescriptions: multiVaxInfo.desc,
          doseNumber: multiVaxInfo.doseNum,
          isRiskForecast: forRisk,
          antigensNeedingDose: antigensNeedingDose,
          seriesName: passSeriesNames.length == 1
              ? passSeriesNames.first
              : null,
          seriesGroupName: passSeriesGroupNames.length == 1
              ? passSeriesGroupNames.first
              : null,
          supportingReferences: _supportingReferences(
            patient,
            passBest.values.expand((l) => l),
          ),
          forecastReason: multiDetail.reason,
          administrativeGuidance: multiDetail.guidance,
          contraindicatedCvxCodes: multiDetail.contraCvx,
          contributingSeries: passBest.values.expand((l) => l).toList(),
        ),
      );
    }
  }

  return result;
}

Parameters forecastFromMap(
  Map<String, dynamic> parameters, {
  ForecastMode mode = ForecastMode.cdc,
}) {
  if (parameters['resourceType'] == 'Parameters') {
    final newParameters = Parameters.fromJson(parameters);
    return forecastFromParameters(newParameters, mode: mode);
  }
  if (parameters['resourceType'] == 'Bundle') {
    return forecastFromParameters(
      parametersFromBundle(Bundle.fromJson(parameters)),
      mode: mode,
    );
  }
  return const Parameters();
}

/// The note for a stem cell transplant recorded with no transplant date
/// (🛑 DELIBERATE DEVIATION FROM CDSi, CALCDTINT-9 with Table 6-17;
/// OpenEvidence 2026-12-29, [undatedTransplant]), written once the series
/// timed from the transplant date is evaluated: it is shown "until a date is
/// entered or three doses are proven valid", and says how many doses were not
/// counted for want of the date.
ClinicalNote? _undatedTransplantNote(
  VaxPatient patient,
  Map<String, VaxAntigen> agMap,
) {
  final undated = undatedTransplant(
    patient.observations.observation,
    patient.birthdate,
  );
  if (undated == null) return null;
  final timed = [
    for (final antigen in agMap.values)
      for (final group in antigen.groups.values)
        for (final s in group.series)
          if (intervalFromTransplantDate(s.series) != null) s,
  ];
  if (timed.any((s) => s.seriesStatus == SeriesStatus.complete)) return null;
  // A patient too young for the series (under 6 weeks) has none in play and
  // still gets the note: "in every undated case".
  // CDC's data times one series from the transplant date, "Hib risk 3-dose
  // series" (asserted in test/undated_transplant_test.dart), so there is
  // nothing to choose between; a second such series must be handled here
  // before it ships, and that test fails when one appears.
  final series = timed.firstOrNull;
  final interval = series == null
      ? transplantDateInterval
      : intervalFromTransplantDate(series.series);
  if (interval == null) return null;
  final shownFrom = shownAfterTransplantFrom(undated, interval.minInt);
  final onHold = shownFrom == null || shownFrom > patient.assessmentDate;
  // The same deviation from Table 6-17: the doses listed as not counted are
  // those given before [shownFrom].
  return undatedTransplantNote(
    transplant: undated,
    uncounted: (series?.doses ?? const <VaxDose>[])
        .where(
          (d) =>
              !d.inadvertent && (shownFrom == null || d.dateGiven < shownFrom),
        )
        .length,
    shownFrom: shownFrom,
    minimumInterval: interval.minInt,
    onHold: onHold,
    contraindicated: series?.seriesStatus == SeriesStatus.contraindicated,
    doseOneDue:
        series?.seriesStatus != SeriesStatus.contraindicated &&
        !(series?.evaluatedDoses ?? const <VaxDose>[]).any(
          (d) => d.evalStatus == EvalStatus.valid,
        ) &&
        (onHold ||
            series == null ||
            (series.candidateEarliestDate != null &&
                series.candidateEarliestDate! <= patient.assessmentDate)),
    infant:
        patient.assessmentDate <
        patient.birthdate.changeNullableOrElse(
          interval.minInt,
          patient.birthdate,
        ),
    references: {
      for (final code in const [
        stemCellTransplantObservation,
        transplantDateObservation,
      ])
        for (final s
            in patient.observationSources[code] ?? const <SupportingResource>{})
          ?s.reference,
    }.toList(),
  );
}

ForecastResult evaluateForForecast(
  Parameters parameters, {
  ForecastMode mode = ForecastMode.cdc,
}) {
  setForecastMode(mode);
  final container = ProviderContainer();

  /// Parse out and organize all of the information from input parameters
  final patient = container.read(patientForAssessmentProvider(parameters));

  container.read(observationsProvider.notifier).setValue(patient.observations);

  /// Create an agMap that we can work from to evaluate past vaccines
  /// we pass in a list of all past vaccines, the patient's gender
  final agMap = antigenMap(patient);

  /// Build shared series group completion map and set up per-series state
  final seriesGroupCompletion = <String, Map<String, bool>>{};
  final seriesGroupCompletionDate = <String, Map<String, VaxDate>>{};
  agMap
    ..forEach((k, v) {
      seriesGroupCompletion[k] = <String, bool>{};
      seriesGroupCompletionDate[k] = <String, VaxDate>{};
      v.groups.forEach((key, group) {
        seriesGroupCompletion[k]![key] = false;
        for (final series in group.series) {
          series
            ..allPatientDoses = patient.pastDoses
            // Observation 170 dated for this disease's series when the chart
            // dates the pregnancy (OpenEvidence 2026-12-24, [pregnancyDating]).
            ..observations = patient.observations.forDisease(
              series.targetDisease,
            )
            ..seriesGroupKey = key
            ..seriesGroupCompletion = seriesGroupCompletion
            ..seriesGroupCompletionDate = seriesGroupCompletionDate;
        }
      });
    })
    // Evaluate
    ..forEach((k, v) => v.evaluate())
    // Forecast
    ..forEach((k, v) => v.forecast());

  /// Aggregate vaccine group forecasts (Chapter 9)
  // Section 8.8 (Table 8-14), once per antigen; see [ForecastResult].
  final bestPatientSeries = {
    for (final antigen in agMap.values)
      antigen.targetDisease: _determineBestPatientSeries(antigen),
  };
  final vaccineGroupForecasts = _aggregateVaccineGroupForecasts(
    agMap,
    patient,
    bestPatientSeries,
  );

  final transplantNote = _undatedTransplantNote(patient, agMap);
  return (
    patient: transplantNote == null
        ? patient
        : patient.copyWith(
            clinicalNotes: [...patient.clinicalNotes, transplantNote],
          ),
    agMap: agMap,
    vaccineGroupForecasts: vaccineGroupForecasts,
    bestPatientSeries: bestPatientSeries,
  );
}

Parameters forecastFromParameters(
  Parameters parameters, {
  ForecastMode mode = ForecastMode.cdc,
}) {
  final result = evaluateForForecast(parameters, mode: mode);
  return buildImmdsResponse(result);
}

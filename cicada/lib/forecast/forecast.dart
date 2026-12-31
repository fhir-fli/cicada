import 'package:cicada/cicada.dart';
import 'package:collection/collection.dart';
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
    this.forecastReasons = const [],
    this.pregnancyCaution,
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

  /// FORECASTVG-7: "The forecast reasons explaining a vaccine group forecast
  /// must be the forecast reasons of all the patient series forecasts
  /// contained in the vaccine group forecast." Each reason once, a reason
  /// that holds a dose first; [forecastReason] is the first of them. Until
  /// 2026-12-30 only that one was kept.
  final List<ForecastReason> forecastReasons;

  /// Set when the patient is recorded as pregnant and this dose comes from a
  /// series that is not timed to the pregnancy: what to check before giving
  /// it. Shown with the forecast, and sent as the note
  /// rsv-vaccine-in-pregnancy.
  final String? pregnancyCaution;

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
/// series for a risk one.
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
/// patient is outside of). The same when its pregnancy cannot be dated
/// ([_undatedPregnancy]): a woman of 65 with heart disease and an undated
/// pregnancy record is due "RSV risk 50-74 years 1-dose series", in the same
/// series group as "RSV risk pregnant 1-dose series". One series still speaks
/// for the group (DEFFORECAST-016); the note pregnancy-timing-unknown still
/// asks for the date. The latest candidate earliest date wins. Null when
/// there is none, or [pri] is not a risk series.
VaxSeries? _riskFallback(VaxSeries pri, VaxGroup? group) {
  if (group == null || pri.series.seriesType != SeriesType.risk) return null;
  VaxSeries? fallback;
  for (final c in group.series) {
    if (c == pri ||
        c.series.seriesType != SeriesType.risk ||
        c.seriesStatus != SeriesStatus.notComplete ||
        _undatedPregnancy(c)) {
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

/// Whether [s] waits for the date of a pregnancy that cannot be dated: Not
/// Complete with no dates, itself a departure from CALCDTINT-9
/// (VaxSeries._applyPregnancyTiming).
bool _undatedPregnancy(VaxSeries s) =>
    s.forecastReason == ForecastReason.pregnancyTimingUnknown;

/// Whether the group's other risk series are asked ([_riskFallback]) instead
/// of [pri].
bool _dismissed(VaxSeries pri) =>
    pri.seriesStatus == SeriesStatus.agedOut ||
    pri.seriesStatus == SeriesStatus.notRecommended ||
    _undatedPregnancy(pri);

/// What a forecast from [best] must still say to a patient who is pregnant, or
/// may be: its series group holds a series timed from the onset of pregnancy
/// (CDSi observation 170) that applies to her now and is not the one
/// forecast. The vaccines are then those both series prefer (Table 6-25) and
/// that series' guidance goes along. For "RSV risk 50-74 years 1-dose series"
/// that leaves Abrysvo; CDC's guidance on "RSV risk pregnant 1-dose series"
/// says Arexvy and Mresvia "are not licensed for pregnant women". `undated`
/// when the pregnancy has no date. Not in CDSi, which recommends the vaccines
/// of the one series (FORECASTRECVAC-1). Null when no such series applies or
/// the two share no vaccine (an infant's antibody).
({List<String> cvx, List<String> desc, String? guidance, bool undated})?
_limitedByPregnancy(VaxSeries best, VaxAntigen antigen) {
  if (best.seriesStatus != SeriesStatus.notComplete) return null;
  final pregnant = antigen.groups[best.seriesGroupKey]?.series.firstWhereOrNull(
    (s) =>
        s != best &&
        (s.series.seriesDose ?? const <SeriesDose>[]).any(
          (d) => (d.preferableInterval ?? const <Interval>[]).any(
            (i) => i.fromRelevantObs?.code == onsetOfPregnancyObservation,
          ),
        ),
  );
  if (pregnant == null) return null;
  final own = {
    for (final v
        in best.series.seriesDose
                ?.elementAtOrNull(best.targetDose)
                ?.preferableVaccine ??
            const <Vaccine>[])
      v.cvx,
  };
  final shared = {
    for (final d in pregnant.series.seriesDose ?? const <SeriesDose>[])
      for (final v in d.preferableVaccine ?? const <Vaccine>[])
        if (v.cvx != null && own.contains(v.cvx)) v.cvx!: v.vaccineType,
  };
  if (shared.isEmpty) return null;
  // The series' own field: VaxSeries.administrativeGuidance is filled only for
  // a series that is Not Complete.
  final guidance = (pregnant.series.seriesAdminGuidance ?? const <String>[])
      .join('\n')
      .trim();
  return (
    cvx: shared.keys.toList(),
    desc: [for (final e in shared.entries) e.value ?? e.key],
    guidance: guidance.isEmpty ? null : guidance,
    undated:
        observationEventDate(
          pregnant.observations.observation,
          onsetOfPregnancyObservation,
        ) ==
        null,
  );
}

/// What the clinician must read with a forecast [_limitedByPregnancy]
/// ([VaccineGroupForecast.pregnancyCaution]). Not a CDSi rule: the series
/// forecast has no interval from the onset of pregnancy (CALCDTINT-9), so
/// nothing in it holds the dose to a week. The weeks and the reason are the
/// Abrysvo label's (DailyMed, published 2026-07-20, read 2026-12-31): "To
/// avoid the potential risk of preterm birth with use of ABRYSVO before 32
/// weeks of gestation, administer ABRYSVO as indicated in pregnant individuals
/// at 32 through 36 weeks gestational age"; the days and months are CDC's
/// maternal recommendation, as in the note confirm-gestational-age.
String? _pregnancyCaution(VaxSeries best, VaxAntigen antigen) {
  if (antigen.targetDisease != 'RSV' ||
      _limitedByPregnancy(best, antigen) == null) {
    return null;
  }
  return 'Recorded as pregnant, but this RSV dose is forecast from '
      '"${best.series.seriesName}" and is not timed to the pregnancy. If '
      'pregnant, give only Abrysvo (CVX 305), and only at 32 weeks 0 days '
      'through 36 weeks 6 days (September through January in most of the '
      'continental United States); before 32 weeks it may raise the risk of '
      'preterm birth. Confirm the pregnancy and its dates first. If the '
      'pregnancy has ended, correct the record.';
}

/// [VaccineGroupForecast.pregnancyCaution] as a note for the reply: version 2
/// names a vaccine group, not a product, so the sentence has to.
ClinicalNote? _rsvInPregnancyNote(
  Map<String, List<VaccineGroupForecast>> forecasts,
) {
  final caution = (forecasts['RSV'] ?? const <VaccineGroupForecast>[])
      .map((f) => f.pregnancyCaution)
      .nonNulls
      .firstOrNull;
  if (caution == null) return null;
  return (
    code: 'rsv-vaccine-in-pregnancy',
    text: caution,
    references: const <String>[],
    observations: const <String>[],
  );
}

/// KNOWN DEVIATION from Table 8-14 (section 8.8), rule 3 only: a risk
/// prioritized series that is Aged Out, Not Recommended or waiting for a
/// pregnancy date ([_undatedPregnancy]), with no [_riskFallback], or a
/// contraindicated one the patient is too young to start (Table A-1, Minimum
/// Age To Start), does not take the place of a routine series in an equivalent
/// series group. By the table's letter it would: a woman over 75 whose record
/// still says pregnant would lose the RSV 75 years+ series to the RSV risk
/// pregnant series, which is undated until the seasonal end date and Not
/// Recommended after it. A series held for a transplant date does take its
/// place: OpenEvidence 2026-12-29, "Do not default to the routine schedule."
/// The departure only adds a forecast; the risk series is itself still a best
/// patient series by rule 2. CDC-REPORT.md finding 19.
bool _setAside(VaxSeries pri, VaxGroup? group) =>
    (_dismissed(pri) && _riskFallback(pri, group) == null) ||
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

    // KNOWN DEVIATION (Table 8-14 has no such step): a contraindicated
    // series never reached the minimum age to start gate in
    // VaxSeries.forecast (Table A-1, CDC-REPORT.md finding 15), so it is
    // asked here: a series the patient cannot start does not speak for them.
    if (pri.seriesStatus == SeriesStatus.contraindicated &&
        pri.beforeMinimumAgeToStart) {
      continue;
    }
    // A series that is Aged Out or Not Recommended is judged by the table
    // like any other. Quoted verbatim, read 2026-12-30 in CDC's supporting
    // data 4.66-508, "Vaccine Recommendation Category Determination.docx":
    // its section "Patient Not Recommended Further Vaccination" lists Aged
    // Out, Complete, Contraindicated, Immune and Not Recommended as "Patient
    // Series Statuses for the Best Patient Series", and its section "No
    // Rows Determined" says the best patient series include "the routine
    // age-based adult series for a pediatric patient". Until 2026-12-30
    // every such series was dropped here (a step from 2026-02-09 that is in
    // no specification), so an adult's valid childhood dose was reported
    // only from the adult series, as too young.
    //
    // KNOWN DEVIATION, the one left: when a risk group's prioritized series
    // is Aged Out, Not Recommended or waiting for a pregnancy date and
    // another risk series of the group is Not Complete, that one stands in
    // ([_riskFallback]). CDC's rows
    // 2016-UC-0128 and 2016-UC-0129 (outbreak risk at 60, Meningococcal) expect
    // the priority B risk 1-dose series where section 8.1 keeps only the
    // priority A infant series. Established 2026-12-30: the infant series
    // has no upper age in CDC's data, and the stand-in is reached only
    // because the no-valid-doses scoring leaves that series out (the
    // deviation from Table 8-5 in VaxGroup.classifyScorableSeries). The two
    // go together or stay together: CDC-REPORT.md finding 20.
    if (_dismissed(pri) && pri.series.seriesType == SeriesType.risk) {
      final fallback = _riskFallback(pri, antigen.groups[groupKey]);
      if (fallback != null) {
        bestSeries.add(fallback);
        continue;
      }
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
      // KNOWN DEVIATION ([_setAside]): a dismissed risk series does not
      // take a routine series' place.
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
({
  ForecastReason? reason,
  List<ForecastReason> reasons,
  String? guidance,
  List<String> contraCvx,
})
_forecastDetail(Iterable<VaxSeries> series) {
  ForecastReason? reason;
  final reasons = <ForecastReason>[];
  final guidance = <String>{};
  final contraCvx = <String>{};
  for (final s in series) {
    // A dose on hold speaks for the group over any other reason
    // (OpenEvidence 2026-12-28, [ForecastReason.isOnHold]).
    if (s.forecastReason?.isOnHold ?? false) {
      reason = s.forecastReason;
    }
    reason ??= s.forecastReason;
    final r = s.forecastReason;
    if (r != null && !reasons.contains(r)) {
      r.isOnHold ? reasons.insert(0, r) : reasons.add(r);
    }
    if (s.administrativeGuidance.trim().isNotEmpty) {
      guidance.add(s.administrativeGuidance.trim());
    }
    contraCvx.addAll(s.contraindicatedCvxCodes);
  }
  return (
    reason: reason,
    reasons: reasons,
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
                forecastReasons: detail.reasons,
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

      // One vaccine group forecast for each best patient series.
      // DEFFORECAST-012: "A vaccine group forecast must be made for exactly
      // one series group." DEFFORECAST-016: "A vaccine group forecast made
      // for a single antigen vaccine group must contain exactly one patient
      // series forecast." DEFFORECAST-017: "A series group may contain only
      // one best patient series." SINGLEANTVG-1 gives the forecast that
      // series' status. So a patient with several best series (Chapter 9
      // intro: "may end up with more than 1 vaccine group forecast") has one
      // forecast for each, and the engine does not choose between them.
      //
      // Until 2026-12-30 best series of one series type were blended into
      // one forecast by Table 9-4, which is the multiple antigen table: an
      // infant's routine pneumococcal dose would read Not Recommended from
      // the 50+ series, so Aged Out and Not Recommended series were dropped
      // before Table 8-14 to avoid it. The Chapter 9 intro's "blend" against
      // DEFFORECAST-016 is asked of CDC (CDC-REPORT.md finding 19).
      final riskBest = bestList
          .where((s) => s.series.seriesType == SeriesType.risk)
          .toList();
      final standardBest = bestList
          .where((s) => s.series.seriesType != SeriesType.risk)
          .toList();

      // The dose number is each series' own (FORECASTDN-1). Until 2026-12-31 a
      // risk series beside a standard one was numbered by the doses valid in
      // either, plus 1; no rule says so (CDC-REPORT.md finding 21).
      for (final best in [...riskBest, ...standardBest]) {
        final partIsRisk = best.series.seriesType == SeriesType.risk;

        {
          // SINGLEANTVG-1: the forecast has its one series' status and dates.
          // Sections 7.4 and 7.5: "Determine forecast need determines if
          // there is a need to forecast dates"; the dates, the dose number
          // (FORECASTDN-1) and the recommended vaccines are generated "for
          // the next target dose", so a series that Table 7-10 answers No
          // for has none. Until 2026-12-30 an Aged Out or Not Recommended
          // series could carry a dose number and dates left from its
          // candidate dates.
          final due = best.seriesStatus == SeriesStatus.notComplete;
          final ownVaccines = _extractForecastVaccineInfo(best);
          final detail = _forecastDetail(<VaxSeries>[best]);
          final pregnancy = _limitedByPregnancy(best, antigen);
          final vaxInfo = (
            cvx: pregnancy?.cvx ?? ownVaccines.cvx,
            desc: pregnancy?.desc ?? ownVaccines.desc,
            doseNum: ownVaccines.doseNum,
          );
          (result[groupName] ??= <VaccineGroupForecast>[]).add(
            VaccineGroupForecast(
              vaccineGroupName: groupName,
              status: best.seriesStatus,
              earliestDate: due ? best.candidateEarliestDate : null,
              recommendedDate: due ? best.adjustedRecommendedDate : null,
              pastDueDate: due ? best.adjustedPastDueDate : null,
              latestDate: due ? best.latestDate : null,
              antigenNames: [antigen.targetDisease],
              forecastCvxCodes: due ? vaxInfo.cvx : const [],
              forecastVaccineDescriptions: due ? vaxInfo.desc : const [],
              doseNumber: due ? vaxInfo.doseNum : null,
              isRiskForecast: partIsRisk,
              seriesGroupName: best.series.selectSeries?.seriesGroupName,
              seriesName: best.series.seriesName,
              supportingReferences: _supportingReferences(patient, <VaxSeries>[
                best,
              ]),
              antigensNeedingDose: due && best.shouldRecieveAnotherDose
                  ? <String>[antigen.targetDisease]
                  : const <String>[],
              forecastReason:
                  detail.reason ??
                  ((pregnancy?.undated ?? false)
                      ? ForecastReason.pregnancyTimingUnknown
                      : null),
              forecastReasons: [
                ...detail.reasons,
                if (pregnancy?.undated ?? false)
                  ForecastReason.pregnancyTimingUnknown,
              ],
              pregnancyCaution: _pregnancyCaution(best, antigen),
              administrativeGuidance: pregnancy == null
                  ? detail.guidance
                  : [?detail.guidance, ?pregnancy.guidance].join('\n'),
              contraindicatedCvxCodes: detail.contraCvx,
              contributingSeries: <VaxSeries>[best],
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
    // So run the aggregation once per series group and emit a forecast for
    // each. DEFFORECAST-012: "A vaccine group forecast must be made for exactly
    // one series group." CDC numbers the groups alike in every antigen of MMR
    // and of DTaP/Tdap/Td (1 standard; MMR 2 infant travel or outbreak, 3
    // increased risk; pertussis 2 in pregnancy). Until 2026-12-31 this ran once
    // per series type, so MMR risk groups 2 and 3 were blended: an infant due a
    // travel dose now, with an antiretroviral series due at 1 year, had an
    // earliest date after the latest date. The engine does not choose between
    // the forecasts; the last sentence of the passage says the patient has all.
    final passes = <({bool risk, String group})>{
      for (final risk in [true, false])
        for (final a in antigens)
          for (final s in bestByAntigen[a.targetDisease]!)
            if ((s.series.seriesType == SeriesType.risk) == risk)
              (risk: risk, group: s.seriesGroupKey),
    };

    for (final pass in passes) {
      final forRisk = pass.risk;
      final passBest = <String, List<VaxSeries>>{
        for (final VaxAntigen a in antigens)
          a.targetDisease: bestByAntigen[a.targetDisease]!
              .where(
                (s) =>
                    (s.series.seriesType == SeriesType.risk) == forRisk &&
                    s.seriesGroupKey == pass.group,
              )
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
          // Sections 7.4 and 7.5: only a series that needs another dose has
          // forecast dates for the rules below to read.
          if (best.seriesStatus != SeriesStatus.notComplete) continue;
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

      // Table 9-4: status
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
      // max when 'N', over the forecasts contained in this vaccine group
      // forecast. Until 2026-12-31 a patient with a risk and a standard
      // series got the count of doses valid in either, plus 1: no rule says
      // so (CDC-REPORT.md finding 21).
      var multiVaxInfo = (
        cvx: <String>[],
        desc: <String>[],
        doseNum: null as int?,
      );
      final doseNums = <int>[];
      for (final best in passBest.values.expand((l) => l)) {
        if (best.seriesStatus != SeriesStatus.notComplete) continue;
        final info = _extractForecastVaccineInfo(best);
        // FORECASTVG-9: the recommended vaccines of every contained series
        // forecast. Until 2026-12-30 only the first antigen's were kept.
        for (var i = 0; i < info.cvx.length; i++) {
          if (multiVaxInfo.cvx.contains(info.cvx[i])) continue;
          multiVaxInfo.cvx.add(info.cvx[i]);
          multiVaxInfo.desc.add(info.desc[i]);
        }
        if (info.doseNum != null) doseNums.add(info.doseNum!);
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
          // Chapter 9 reads these from every contained series forecast that
          // has them and asks nothing of the vaccine group's status: with
          // pertussis contraindicated the group is Contraindicated (Table
          // 9-4) and the diphtheria and tetanus doses keep their dates.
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
          // One series group; CDC names MMR's group 2 "Increased Risk
          // Infant" for measles and mumps, "Increased Risk" for rubella.
          seriesGroupName: passSeriesGroupNames.isEmpty
              ? null
              : passSeriesGroupNames.join(' / '),
          supportingReferences: _supportingReferences(
            patient,
            passBest.values.expand((l) => l),
          ),
          forecastReason: multiDetail.reason,
          forecastReasons: multiDetail.reasons,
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

  final notes = <ClinicalNote>[
    ?_undatedTransplantNote(patient, agMap),
    ?_rsvInPregnancyNote(vaccineGroupForecasts),
  ];
  return (
    patient: notes.isEmpty
        ? patient
        : patient.copyWith(clinicalNotes: [...patient.clinicalNotes, ...notes]),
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

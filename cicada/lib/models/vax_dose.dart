import 'package:cicada/cicada.dart';
import 'package:collection/collection.dart';
import 'package:fhir_r4/fhir_r4.dart';

class VaxDose {
  new({
    required this.doseId,
    this.volume,
    required this.dateGiven,
    required this.cvx,
    this.mvx,
    required this.antigens,
    required this.dob,
    this.targetDisease,
    this.evalStatus,
    this.evalReason,
  });

  factory fromImmunization(
    Immunization immunization,
    VaxDate dob, {
    Map<String, Organization> organizations = const {},
  }) {
    final cvx = cvxFromImmunization(immunization);
    // CDSi Logic Spec v4.6 Tables 3-4 and 6-2: Date Administered has no
    // assumed value. This used to substitute 2999-01-01; the patient parser
    // refuses such a dose before it gets here.
    final dateGiven = VaxDate.tryFhir(immunization.occurrenceDateTime);
    final id = immunization.id;
    if (dateGiven == null || id == null) {
      throw ArgumentError.value(
        immunization.id,
        'immunization',
        'a dose needs an id and an occurrenceDateTime',
      );
    }
    // Table 6-3: "Date administered > lot number expiration date?", the
    // expiration date by CALCDTLOTEXP-1 (a month and year only: the last day
    // of that month; anything less: the 12/31/2999 default, never expired).
    final expiration = immunization.expirationDate;
    final expired =
        expiration?.year != null &&
        expiration?.month != null &&
        dateGiven >
            (expiration!.day != null
                ? VaxDate.fromFhir(expiration)
                : VaxDate(expiration.year!, expiration.month! + 1, 0));

    return VaxDose(
      doseId: id.toString(),
      volume: parseVolume(immunization.doseQuantity),
      dateGiven: dateGiven,
      cvx: cvx ?? 'none',
      mvx: mvxFromImmunization(immunization, organizations: organizations),
      antigens: antigensFromCvx(cvx),
      evalStatus: immunizationEvalStatus(dateGiven, cvx, expired, immunization),
      evalReason: immunizationEvalReason(dateGiven, cvx, expired, immunization),
      dob: dob,
    );
  }

  factory fromJson(Map<String, dynamic> json) =>
      VaxDose(
          doseId: json['doseId'] as String,
          volume: json['volume'] as double?,
          dateGiven: VaxDate.fromJson(json['dateGiven'] as String),
          cvx: json['cvx'] as String,
          mvx: json['mvx'] as String?,
          antigens: List<String>.from(json['antigens'] as Iterable<dynamic>),
          dob: VaxDate.fromJson(json['dob'] as String),
          targetDisease: json['targetDisease'] as String?,
        )
        ..targetDoseSatisfied = json['targetDoseSatisfied'] as int
        ..index = json['index'] as int?
        ..inadvertent = (json['inadvertent'] ?? false) as bool
        ..validAgeReason = ValidAgeReason.fromJson(json['validAgeReason'])
        ..preferredInterval = json['preferredInterval'] as bool?
        ..preferredIntervalReason = IntervalReason.fromJson(
          json['preferredIntervalReason'],
        )
        ..allowedInterval = json['allowedInterval'] as bool?
        ..allowedIntervalReason = IntervalReason.fromJson(
          json['allowedIntervalReason'],
        )
        ..conflict = json['conflict'] as bool?
        ..conflictReason = json['conflictReason'] as String?
        ..preferredVaccine = json['preferredVaccine'] as bool?
        ..preferredVaccineReason = PreferredAllowedReason.fromJson(
          json['preferredVaccineReason'],
        )
        ..allowedVaccine = json['allowedVaccine'] as bool?
        ..allowedVaccineReason = PreferredAllowedReason.fromJson(
          json['allowedVaccineReason'],
        )
        ..evalStatus = EvalStatus.fromJson(json['evalStatus'])
        ..evalReason = EvalReason.fromJson(json['evalReason'] as String?);

  final String doseId;
  final double? volume;
  final VaxDate dateGiven;
  final String cvx;
  final String? mvx;
  final List<String> antigens;
  final VaxDate dob;
  String? targetDisease;
  int? index;
  bool inadvertent = false;
  ValidAgeReason? validAgeReason;
  bool? preferredInterval;
  IntervalReason? preferredIntervalReason;
  bool? allowedInterval;
  IntervalReason? allowedIntervalReason;
  bool? conflict;
  String? conflictReason;
  bool? preferredVaccine;
  PreferredAllowedReason? preferredVaccineReason;
  bool? allowedVaccine;
  PreferredAllowedReason? allowedVaccineReason;
  EvalStatus? evalStatus;
  EvalReason? evalReason;
  int targetDoseSatisfied = -1;

  /// Every evaluation reason that applies to this dose, in the order the
  /// specification evaluates them.
  ///
  /// Table 6-31 sets the evaluation status "with evaluation **reasons**" —
  /// plural — and the specification never says which one to report when more
  /// than one applies. [evalReason] therefore cannot be right for every case:
  /// a MenACWY dose 2 given at 11 years, eight weeks less five days after
  /// dose 1, fails the 16-year minimum age *and* the minimum interval, and
  /// CDC's row reports the interval while the engine reports the age
  /// (`2013-0503`). Installing a precedence rule does not settle it — making
  /// interval outrank age fixed that case and broke `2013-0034`, where CDC
  /// reports the age for a dose that fails both by a wide margin.
  ///
  /// So the dose carries all of them. [evalReason] is unchanged, and remains
  /// the single reason reported to callers who want one; this is what a
  /// comparison against CDC's single column should be made against, because
  /// their column holds one of these, not the only one.
  ///
  /// Derived from the sub-step fields the evaluation has already filled in —
  /// it reports nothing the engine did not already work out.
  List<EvalReason> get evalReasons {
    final reasons = <EvalReason>[];
    void add(EvalReason? reason) {
      if (reason != null && !reasons.contains(reason)) reasons.add(reason);
    }

    // 6.3 inadvertent vaccine, 6.4 age, 6.5/6.6 intervals, 6.7 conflict,
    // 6.8/6.9 preferable and allowable vaccine — the order of Chapter 6.
    if (inadvertent) add(EvalReason.inadvertentVaccine);
    if (validAgeReason == ValidAgeReason.tooYoung) add(EvalReason.ageTooYoung);
    if (validAgeReason == ValidAgeReason.tooOld) add(EvalReason.ageTooOld);
    if (preferredIntervalReason == IntervalReason.tooShort ||
        allowedIntervalReason == IntervalReason.tooShort) {
      add(EvalReason.intervalTooShort);
    }
    if (conflict == true) add(EvalReason.liveVirusConflict);
    // Table 6-29's third rule is an age outcome: the allowable vaccine type
    // was given outside its allowable age range.
    if (allowedVaccineReason ==
        PreferredAllowedReason.administeredBeforeAllowableAgeRange) {
      add(EvalReason.ageTooYoung);
    }
    if (allowedVaccineReason ==
        PreferredAllowedReason.administeredAfterAllowableAgeRange) {
      add(EvalReason.ageTooOld);
    }
    if (allowedVaccine == false) add(EvalReason.notPreferableOrAllowable);
    // Reasons with no sub-step field of their own (expired product, recall,
    // series already completed, and so on) live only in evalReason.
    add(evalReason);
    return reasons;
  }

  VaxObservations? observations;

  VaxDose copyWith({
    String? doseId,
    double? volume,
    VaxDate? dateGiven,
    String? cvx,
    String? mvx,
    List<String>? antigens,
    VaxDate? dob,
    String? targetDisease,
    int? index,
    bool? inadvertent,
    ValidAgeReason? validAgeReason,
    bool? preferredInterval,
    IntervalReason? preferredIntervalReason,
    bool? allowedInterval,
    IntervalReason? allowedIntervalReason,
    bool? conflict,
    String? conflictReason,
    bool? preferredVaccine,
    PreferredAllowedReason? preferredVaccineReason,
    bool? allowedVaccine,
    PreferredAllowedReason? allowedVaccineReason,
    EvalStatus? evalStatus,
    EvalReason? evalReason,
  }) =>
      VaxDose(
        doseId: doseId ?? this.doseId,
        volume: volume ?? this.volume,
        dateGiven: dateGiven ?? this.dateGiven,
        cvx: cvx ?? this.cvx,
        mvx: mvx ?? this.mvx,
        antigens: antigens ?? this.antigens,
        dob: dob ?? this.dob,
        targetDisease: targetDisease ?? this.targetDisease,
        evalStatus: evalStatus ?? this.evalStatus,
        evalReason: evalReason ?? this.evalReason,
      )..setOptionalProperties(
        index,
        inadvertent,
        validAgeReason,
        preferredInterval,
        preferredIntervalReason,
        allowedInterval,
        allowedIntervalReason,
        conflict,
        conflictReason,
        preferredVaccine,
        preferredVaccineReason,
        allowedVaccine,
        allowedVaccineReason,
      );

  void setOptionalProperties(
    int? index,
    bool? inadvertent,
    ValidAgeReason? validAgeReason,
    bool? preferredInterval,
    IntervalReason? preferredIntervalReason,
    bool? allowedInterval,
    IntervalReason? allowedIntervalReason,
    bool? conflict,
    String? conflictReason,
    bool? preferredVaccine,
    PreferredAllowedReason? preferredVaccineReason,
    bool? allowedVaccine,
    PreferredAllowedReason? allowedVaccineReason,
  ) {
    // this.index = index ?? this.index;
    this.inadvertent = inadvertent ?? this.inadvertent;
    this.validAgeReason = validAgeReason ?? this.validAgeReason;
    this.preferredInterval = preferredInterval ?? this.preferredInterval;
    this.preferredIntervalReason =
        preferredIntervalReason ?? this.preferredIntervalReason;
    this.allowedInterval = allowedInterval ?? this.allowedInterval;
    this.allowedIntervalReason =
        allowedIntervalReason ?? this.allowedIntervalReason;
    this.conflict = conflict ?? this.conflict;
    this.conflictReason = conflictReason ?? this.conflictReason;
    this.preferredVaccine = preferredVaccine ?? this.preferredVaccine;
    this.preferredVaccineReason =
        preferredVaccineReason ?? this.preferredVaccineReason;
    this.allowedVaccine = allowedVaccine ?? this.allowedVaccine;
    this.allowedVaccineReason =
        allowedVaccineReason ?? this.allowedVaccineReason;
  }

  /// The CVX code as a number, parsed once (see [Vaccine.cvxAsInt]).
  late final int cvxAsInt = int.tryParse(cvx) ?? -1;

  static double? parseVolume(Quantity? doseQuantity) =>
      doseQuantity?.code?.toString().toLowerCase() == 'ml'
      ? doseQuantity?.value?.valueDouble
      : null;

  /// Section 6.1 / Table 6-3: does a condition on the dose administered prevent
  /// it being evaluated at all? A dose given after the lot expiration date, or
  /// carrying a condition such as a recall, cold chain break or subpotent
  /// administration, is sub-standard and the target dose must be repeated
  /// regardless of the other evaluation rules.
  static EvalStatus? immunizationEvalStatus(
    VaxDate dateGiven,
    String? cvx,
    bool expired,
    Immunization immunization,
  ) => dateGiven.year == 2999
      ? EvalStatus.notValid
      : cvx == null
      ? EvalStatus.notValid
      : expired
      ? EvalStatus.subStandard
      : immunization.isSubpotent?.valueBoolean ?? false
      ? EvalStatus.subStandard
      : null;

  static EvalReason? immunizationEvalReason(
    VaxDate dateGiven,
    String? cvx,
    bool expired,
    Immunization immunization,
  ) => dateGiven.year == 2999
      ? EvalReason.noDateGiven
      : cvx == null
      ? EvalReason.noCvx
      : expired
      ? EvalReason.expired
      : immunization.isSubpotent?.valueBoolean ?? false
      ? subpotentReason(immunization)
      : null;

  /// Section 6.3: was the vaccine dose administered an inadvertent vaccine for
  /// the target dose?
  bool isInadvertent(SeriesDose seriesDose) {
    if ((seriesDose.inadvertentVaccineIndex(cvxAsInt) ?? -1) != -1) {
      markAsInadvertent();
      return true;
    }
    return false;
  }

  void markAsInadvertent() {
    inadvertent = true;
    evalStatus = EvalStatus.notValid;
    evalReason = EvalReason.inadvertentVaccine;
  }

  void setAgeReason(
    ValidAgeReason reason, [
    EvalStatus? status,
    EvalReason? newEvalReason,
  ]) {
    validAgeReason = reason;
    evalStatus = status ?? evalStatus;
    evalReason = newEvalReason ?? evalReason;
  }

  bool isValidByAge(List<VaxAge>? vaxAge, int targetDose) {
    if (vaxAge == null || vaxAge.isEmpty) {
      return true; // No age restrictions
    }

    final ageIndex = determineAgeIndex(vaxAge);
    if (ageIndex == -1) {
      throw Exception(
        'More than 1 age restriction, but no appropriate effective or '
        'cessation dates found',
      );
    }

    final age = vaxAge[ageIndex];

    // Column 1: before absMinAge → Not Valid "Too young"
    if (!isDoseGivenAtValidAge(age)) {
      setAgeReason(
        ValidAgeReason.tooYoung,
        EvalStatus.notValid,
        EvalReason.ageTooYoung,
      );
      return false;
    }

    // Column 2: grace period zone → unconditionally Valid per Table 6-15
    if (isDoseWithinMinimumAge(age)) {
      setAgeReason(ValidAgeReason.gracePeriod);
      return true;
    }

    // Columns 3-4: check max age
    return isDoseGivenWithinMaximumAge(age);
  }

  int determineAgeIndex(List<VaxAge> vaxAge) {
    return vaxAge.length == 1
        ? 0
        : vaxAge.indexWhere(
            (element) =>
                VaxDate.fromNullableString(element.effectiveDate) <=
                    dateGiven &&
                VaxDate.fromNullableString(element.cessationDate, true) >=
                    dateGiven,
          );
  }

  bool isDoseGivenAtValidAge(VaxAge age) {
    final absoluteMinimumAgeDate = age.absMinAge == null
        ? VaxDate(1900, 01, 01)
        : dob.change(age.absMinAge!);
    return !(dateGiven < absoluteMinimumAgeDate);
  }

  /// Table 6-15 column 2: at or after the absolute minimum age but before the
  /// minimum age — the grace period.
  bool isDoseWithinMinimumAge(VaxAge age) {
    final minimumAgeDate = age.minAge == null
        ? VaxDate(1900, 01, 01)
        : dob.change(age.minAge!);
    return dateGiven < minimumAgeDate;
  }

  /// Table 6-15 columns 3-4: before the maximum age date is a valid age; at or
  /// after it the dose is extraneous, 'Too old'.
  bool isDoseGivenWithinMaximumAge(VaxAge age) {
    final maximumAgeDate = age.maxAge == null
        ? VaxDate(2999, 12, 31)
        : dob.change(age.maxAge!);
    if (dateGiven < maximumAgeDate) {
      setAgeReason(ValidAgeReason.gracePeriod);
      return true;
    }
    setAgeReason(
      ValidAgeReason.tooOld,
      EvalStatus.extraneous,
      EvalReason.ageTooOld,
    );
    return false;
  }

  void updatePreferredInterval({required bool valid, IntervalReason? reason}) {
    preferredInterval = (preferredInterval ?? true) && valid;
    preferredIntervalReason = reason ?? preferredIntervalReason;
  }

  void updateAllowedInterval({required bool valid, IntervalReason? reason}) {
    allowedInterval = (allowedInterval ?? true) && valid;
    allowedIntervalReason = reason ?? allowedIntervalReason;
  }

  /// Per Section 6.5: Evaluate preferable intervals.
  /// If no preferable intervals defined → considered "valid" (return true).
  /// Per the spec: "if multiple intervals are specified, then all intervals
  /// must be satisfied in order for the dose to satisfy the interval
  /// requirements." (AND logic)
  /// Intervals with effectiveDate/cessationDate are filtered by the dose date
  /// first — only applicable intervals are evaluated.
  /// Table 6-18: below the absolute minimum interval date the dose does not
  /// satisfy the preferable interval; between the absolute minimum and the
  /// minimum interval date it does, on the grace period; at or after the
  /// minimum interval date it does outright.
  bool evaluatePreferableInterval(
    List<Interval>? intervals,
    List<VaxDose> doses,
    int targetDose,
  ) {
    if (intervals == null || intervals.isEmpty) {
      updatePreferredInterval(valid: true);
      return true;
    }

    for (final interval in intervals) {
      // Filter by effectiveDate/cessationDate — only evaluate intervals
      // whose date range covers the dose administration date.
      final effective = VaxDate.fromNullableString(interval.effectiveDate);
      final cessation = VaxDate.fromNullableString(
        interval.cessationDate,
        true,
      );
      if (!(effective <= dateGiven && dateGiven <= cessation)) {
        continue;
      }

      final referenceDate = getReferenceDate(interval, targetDose, doses);

      // Table 6-17: an absolute minimum or minimum interval date that is
      // empty is assumed to be 01/01/1900, so with no reference date the
      // dose satisfies the interval. This covers:
      // - fromPrevious=Y but no qualifying previous dose (e.g. first dose)
      // - fromTargetDose where that target dose was never satisfied
      // - fromMostRecent with no matching doses
      // - fromRelevantObs with no dated observation (CALCDTINT-9).
      //   Forecasting from an undated pregnancy onset differs on purpose, by
      //   an OpenEvidence ruling (vax_series.dart, observation 170).
      if (referenceDate == null) {
        // 🛑 DELIBERATE DEVIATION FROM CDSi (Table 6-17), OpenEvidence
        // 2026-12-29 ([undatedTransplant]): a stem cell transplant recorded
        // with no transplant date validates no dose ("The 1900 default makes
        // every dose pass the '6 months after' test, so missing data becomes
        // evidence of protection"). A dose counts only when it is the
        // interval's minimum after the date the transplant was first
        // recorded. Neither CDSi nor ImmDS has the ruling's "undetermined"
        // status, so the dose reads Not Valid, interval too short, as for a
        // transplant known only by an end date ([observationEventDate]).
        final undated =
            interval.fromRelevantObs?.code == transplantDateObservation
            ? undatedTransplant(observations?.observation, dob)
            : null;
        if (undated != null) {
          final shownFrom = shownAfterTransplantFrom(undated, interval.minInt);
          if (shownFrom == null || dateGiven < shownFrom) {
            updatePreferredInterval(
              valid: false,
              reason: IntervalReason.tooShort,
            );
            return false;
          }
        }
        continue;
      }

      final absoluteMinimum = referenceDate.changeNullable(
        interval.absMinInt,
        false,
      )!;
      final minimumDate = referenceDate.changeNullable(interval.minInt, false)!;

      if (dateGiven < absoluteMinimum) {
        updatePreferredInterval(valid: false, reason: IntervalReason.tooShort);
        return false;
      }

      if (dateGiven < minimumDate) {
        updatePreferredInterval(
          valid: true,
          reason: IntervalReason.gracePeriod,
        );
      } else {
        updatePreferredInterval(valid: true);
      }
    }

    return true;
  }

  /// Per Section 6.6: Evaluate allowable interval.
  /// If no allowable interval defined → considered "not valid" (return false).
  /// Uses absMinInt only (no grace period concept).
  bool evaluateAllowableInterval(
    Interval? interval,
    List<VaxDose> doses,
    int targetDose,
  ) {
    if (interval == null) {
      updateAllowedInterval(valid: false);
      return false;
    }

    final referenceDate = getReferenceDate(interval, targetDose, doses);

    if (referenceDate == null) {
      updateAllowedInterval(valid: false);
      return false;
    }

    final absoluteMinimum = referenceDate.changeNullable(
      interval.absMinInt,
      false,
    )!;

    if (dateGiven < absoluteMinimum) {
      updateAllowedInterval(valid: false, reason: IntervalReason.tooShort);
      evalStatus = EvalStatus.notValid;
      evalReason = EvalReason.intervalTooShort;
      return false;
    }

    updateAllowedInterval(valid: true);
    return true;
  }

  VaxDate? getReferenceDate(
    Interval interval,
    int targetDose,
    List<VaxDose> doses,
  ) {
    if (interval.fromPrevious == 'Y') {
      return getPreviousDoseDate(doses);
    } else if (interval.fromTargetDose != null) {
      return getTargetDoseDate(interval.fromTargetDose!, doses);
    } else if (interval.fromMostRecent != null) {
      return getMostRecentDoseDate(interval.mostRecent ?? <int>[], doses);
    } else if (interval.fromRelevantObs != null) {
      return getObservationDate(interval.fromRelevantObs);
    }
    return null;
  }

  /// Per CALCDTINT-1: Find the most immediate previous dose administered
  /// that has eval status Valid or Not Valid, and is not inadvertent.
  /// Scans backward from the current dose's index.
  VaxDate? getPreviousDoseDate(List<VaxDose> doses) {
    if (index == null || index == 0) return null;
    for (var i = index! - 1; i >= 0; i--) {
      final prev = doses[i];
      if (!prev.inadvertent &&
          (prev.evalStatus == EvalStatus.valid ||
              prev.evalStatus == EvalStatus.notValid)) {
        return prev.dateGiven;
      }
    }
    return null;
  }

  /// Per CALCDTINT-2: Find the date of the dose satisfying the specified
  /// target dose number.
  VaxDate? getTargetDoseDate(int targetDoseNumber, List<VaxDose> doses) {
    final referenceDate = doses
        .firstWhereOrNull(
          (dose) => dose.targetDoseSatisfied == targetDoseNumber - 1,
        )
        ?.dateGiven;
    return referenceDate;
  }

  /// Find the most recent dose of specified vaccine types, not inadvertent,
  /// given before the current dose (by index).
  /// CALCDTINT-8: the reference dose date is the date administered of the most
  /// recent vaccine dose administered that is the same vaccine type as the
  /// interval's from-most-recent vaccine type.
  VaxDate? getMostRecentDoseDate(List<int> vaccineTypes, List<VaxDose> doses) {
    if (index == null) return null;
    final dose = doses.lastWhereOrNull(
      (d) =>
          vaccineTypes.contains(d.cvxAsInt) &&
          !d.inadvertent &&
          d.index != null &&
          d.index! < index!,
    );
    return dose?.dateGiven;
  }

  VaxDate? getObservationDate(ObservationCode? relevantObs) {
    // CALCDTINT-9: the most recent observation's date; an end date alone
    // dates only a transplant ([observationEventDate]).
    return observationEventDate(observations?.observation, relevantObs?.code);
  }

  bool isLiveVirusConflict(
    List<VaxDose> doses, {
    List<VaxDose> allPatientDoses = const <VaxDose>[],
  }) {
    /// Look to see if the current cvx type is one of the conflict types listed
    /// in the supporting data
    final liveVirusConflicts = activeScheduleData
        .liveVirusConflicts
        ?.liveVirusConflict
        ?.where((element) => element.current?.cvxAsInt == cvxAsInt)
        .toList();

    /// If it is not, then there can be no conflicts, and we return false
    if (liveVirusConflicts?.isEmpty ?? true) {
      conflict = false;
      return false;
    }

    /// Use allPatientDoses for cross-antigen conflict checking.
    /// Fall back to series-local doses if allPatientDoses is empty.
    final dosesToCheck = allPatientDoses.isNotEmpty ? allPatientDoses : doses;

    /// Per Figure 6-16: loop "For each previous vaccine dose administered"
    /// Check ALL previous doses by date (cross-antigen), not just series-local
    for (final previousDose in dosesToCheck) {
      // Only check doses given before this one
      if (previousDose.dateGiven >= dateGiven) continue;
      // Skip self
      if (previousDose.doseId == doseId) continue;

      for (final lvc in liveVirusConflicts!) {
        if (lvc.previous?.cvxAsInt != previousDose.cvxAsInt) continue;

        final conflictBeginDate = previousDose.dateGiven.changeNullable(
          lvc.conflictBeginInterval,
          false,
        )!;

        /// Per CALCDTCONFLICT-2: use minConflictEndInterval when previous
        /// is Valid or has no eval status; use conflictEndInterval otherwise
        final endInterval =
            (previousDose.evalStatus == null ||
                previousDose.evalStatus == EvalStatus.valid)
            ? lvc.minConflictEndInterval
            : lvc.conflictEndInterval;

        final conflictEndDate = previousDose.dateGiven.changeNullable(
          endInterval,
          true,
        )!;

        if (conflictBeginDate <= dateGiven && dateGiven < conflictEndDate) {
          conflict = true;
          conflictReason = 'Live Virus Conflict';
          evalStatus = EvalStatus.notValid;
          evalReason = EvalReason.liveVirusConflict;
          return true;
        }
      }
    }

    conflict = false;
    return false;
  }

  bool isPreferredType(List<Vaccine>? vaccines, VaxDate birthdate) {
    if (vaccines == null || vaccines.isEmpty) {
      preferredVaccine = false;
      preferredVaccineReason = PreferredAllowedReason.noPreferredTypes;
      return false;
    }

    final preferredList = vaccines
        .where((element) => element.cvxAsInt == int.tryParse(cvx))
        .toList();
    if (preferredList.isEmpty) {
      preferredVaccine = false;
      preferredVaccineReason =
          PreferredAllowedReason.notAPreferableOrAllowableVaccine;
      return false;
    }

    // Table 6-26 compares trade names, but only 24 of the 7,111 vaccine
    // entries in the supporting data name one — the influenza and HepB
    // product-path series. Everywhere else the trade name is not a constraint,
    // and comparing it against an absent value meant any dose that carried a
    // manufacturer failed to match: a Tdap given as SKB was not a preferable
    // vaccine for the pregnancy risk series, so the dose did not count and the
    // series never completed (`2016-UC-0131`). Real records carry MVX far more
    // often than these test cases do, so this was silently discarding valid
    // doses.
    final tradeNameMatches = preferredList
        .where(
          (element) =>
              element.mvx == null ||
              element.mvx!.toLowerCase() == mvx?.toLowerCase(),
        )
        .toList();
    if (tradeNameMatches.isEmpty) {
      preferredVaccine = false;
      preferredVaccineReason = PreferredAllowedReason.wrongTradeName;
      return false;
    }

    // One CVX can appear more than once with different age ranges, exactly as
    // in [isAllowedType] — take the first entry whose age range covers the
    // date administered rather than assuming there is only one candidate.
    for (final preferredVax in tradeNameMatches) {
      final preferableVaccineTypeBeginAgeDate = preferredVax.beginAge == null
          ? VaxDate.min()
          : birthdate.changeNullable(preferredVax.beginAge, false)!;
      final preferableVaccineTypeEndAgeDate = preferredVax.endAge == null
          ? VaxDate.max()
          : birthdate.changeNullable(preferredVax.endAge, true)!;
      if (!(preferableVaccineTypeBeginAgeDate <= dateGiven &&
          dateGiven < preferableVaccineTypeEndAgeDate)) {
        continue;
      }

      final preferableVaccineVolume = preferredVax.volume == null
          ? null
          : double.tryParse(preferredVax.volume!);
      preferredVaccine = true;
      if (preferableVaccineVolume != null &&
          volume != null &&
          volume! < preferableVaccineVolume) {
        preferredVaccineReason =
            PreferredAllowedReason.lessThanRecommendedVolume;
      }
      return true;
    }

    preferredVaccine = false;
    preferredVaccineReason =
        PreferredAllowedReason.administeredOutsideOfPreferredAgeRange;
    return false;
  }

  /// Table 6-29: was the vaccine dose administered an allowable vaccine for
  /// the target dose? Vaccine type, then the allowable begin/end age range.
  bool isAllowedType(List<Vaccine>? vaccines, VaxDate birthdate) {
    if (vaccines == null || vaccines.isEmpty) {
      allowedVaccine = false;
      allowedVaccineReason = PreferredAllowedReason.noAllowedTypes;
      evalStatus = EvalStatus.notValid;
      evalReason = EvalReason.notPreferableOrAllowable;
      return false;
    } else {
      final allowedList = vaccines.toList()
        ..retainWhere((element) => element.cvxAsInt == int.tryParse(cvx));
      if (allowedList.isEmpty) {
        allowedVaccine = false;
        allowedVaccineReason =
            PreferredAllowedReason.notAPreferableOrAllowableVaccine;
        evalStatus = EvalStatus.notValid;
        evalReason = EvalReason.notPreferableOrAllowable;
        return false;
      } else {
        // Check ALL matching entries — same CVX can appear multiple times
        // with different age ranges.
        var beforeEveryRange = true;
        for (final allowedVax in allowedList) {
          final allowableVaccineTypeBeginAgeDate = allowedVax.beginAge == null
              ? VaxDate.min()
              : birthdate.changeNullable(allowedVax.beginAge, false)!;
          final allowableVaccineTypeEndAgeDate = allowedVax.endAge == null
              ? VaxDate.max()
              : birthdate.changeNullable(allowedVax.endAge, true)!;
          if (allowableVaccineTypeBeginAgeDate <= dateGiven &&
              dateGiven < allowableVaccineTypeEndAgeDate) {
            allowedVaccine = true;
            return true;
          }
          if (allowableVaccineTypeBeginAgeDate <= dateGiven) {
            beforeEveryRange = false;
          }
        }
        // Table 6-29, third rule: an allowable vaccine type given out of
        // its allowable age range. The outcome is still "not an allowable
        // vaccine"; which side of the range it fell is kept so the dose can
        // report the age (evalReasons).
        allowedVaccine = false;
        allowedVaccineReason = beforeEveryRange
            ? PreferredAllowedReason.administeredBeforeAllowableAgeRange
            : PreferredAllowedReason.administeredAfterAllowableAgeRange;
        evalStatus = EvalStatus.notValid;
        evalReason = EvalReason.notPreferableOrAllowable;
        return false;
      }
    }
  }

  String get validity {
    var validity = 'Status: $evalStatus ';
    if (evalStatus == EvalStatus.valid) {
      return validity;
    }
    var reason = false;

    if (evalReason != null) {
      validity += 'Reason: $evalReason, ';
      reason = true;
    }

    if (inadvertent) {
      validity += 'Inadvertent, ';
    }

    if (validAgeReason != null) {
      validity += '${reason ? "" : "Reason: "}$validAgeReason, ';
      reason = true;
    }

    if (preferredIntervalReason != null) {
      validity += '${reason ? "" : "Reason: "}$preferredIntervalReason, ';
      reason = true;
    }

    if (allowedIntervalReason != null) {
      validity += '${reason ? "" : "Reason: "}$allowedIntervalReason, ';
      reason = true;
    }

    if (conflictReason != null) {
      validity += '${reason ? "" : "Reason: "}$conflictReason, ';
      reason = true;
    }

    if (preferredVaccineReason != null) {
      validity += '${reason ? "" : "Reason: "}$preferredVaccineReason, ';
      reason = true;
    }

    if (allowedVaccineReason != null) {
      validity += '${reason ? "" : "Reason: "}$allowedVaccineReason, ';
      reason = true;
    }

    return reason ? validity.substring(0, validity.length - 2) : validity;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'doseId': doseId,
    if (volume != null) 'volume': volume,
    'dateGiven': dateGiven.toJson(),
    'cvx': cvx,
    if (mvx != null) 'mvx': mvx,
    'antigens': antigens,
    'dob': dob.toJson(),
    if (targetDisease != null) 'targetDisease': targetDisease,
    'targetDoseSatisfied': targetDoseSatisfied,
    if (index != null) 'index': index,
    'inadvertent': inadvertent,
    if (validAgeReason != null) 'validAgeReason': validAgeReason?.toString(),
    if (preferredInterval != null) 'preferredInterval': preferredInterval,
    if (preferredIntervalReason != null)
      'preferredIntervalReason': preferredIntervalReason.toString(),
    if (allowedInterval != null) 'allowedInterval': allowedInterval,
    if (allowedIntervalReason != null)
      'allowedIntervalReason': allowedIntervalReason.toString(),
    if (conflict != null) 'conflict': conflict,
    if (conflictReason != null) 'conflictReason': conflictReason,
    if (preferredVaccine != null) 'preferredVaccine': preferredVaccine,
    if (preferredVaccineReason != null)
      'preferredVaccineReason': preferredVaccineReason.toString(),
    if (allowedVaccine != null) 'allowedVaccine': allowedVaccine,
    if (allowedVaccineReason != null)
      'allowedVaccineReason': allowedVaccineReason.toString(),
    if (evalStatus != null) 'evalStatus': evalStatus?.toString(),
    if (evalReason != null) 'evalReason': evalReason?.toString(),
  };
}

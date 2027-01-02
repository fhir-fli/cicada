import 'package:cicada/cicada.dart';
import 'package:collection/collection.dart';

class VaxSeries {
  new({
    required this.targetDisease,
    required this.series,
    required this.assessmentDate,
    required this.dob,
  });

  VaxDose? get lastCompleted {
    final index = evaluatedDoses.lastIndexWhere(
      (element) => element.targetDoseSatisfied != -1,
    );
    return index == -1 ? null : evaluatedDoses[index];
  }

  /// Chapter 6 step 5a: a satisfied *recurring* target dose is followed by "a
  /// new target dose identical to the current target dose", so the collection
  /// does not advance past it; any other satisfied target dose moves on.
  void updateTargetDose(SeriesDose seriesDose) {
    if (seriesDose.recurringDose != Binary.yes) {
      targetDose++;
    }
  }

  void evaluate() {
    setUnsatisfiedDoses();
    if (doses.isNotEmpty) {
      indexDoses();
      evaluateSeriesDoses();
      markExtraneousDoses();
    }
    _recordSeriesGroupCompletion();
  }

  /// Publishes this series group's 'Complete' status at the end of evaluation.
  ///
  /// Table 6-7 asks whether the conditional skip's series group contains a
  /// relevant patient series with a patient series status of 'Complete'. A
  /// conditional skip whose `context` is `Both` is asked during evaluation as
  /// well as during forecasting, so that status has to exist by the time
  /// evaluation runs; it was previously written only in
  /// [determineForecastNeed],
  /// which runs after every antigen is evaluated, leaving the condition unable
  /// to be met during the evaluation pass at all.
  ///
  /// A patient series is 'Complete' when every target dose is satisfied, which
  /// is what is tested here.
  void _recordSeriesGroupCompletion() {
    final anyNotSatisfied = evaluatedTargetDose.values.any(
      (s) => s == TargetDoseStatus.notSatisfied,
    );
    final anySatisfied = evaluatedTargetDose.values.any(
      (s) => s == TargetDoseStatus.satisfied,
    );
    if (!anyNotSatisfied && anySatisfied) {
      seriesGroupCompletion[targetDisease]?[seriesGroupKey] = true;
      final completedOn = lastCompleted?.dateGiven;
      if (completedOn != null) {
        seriesGroupCompletionDate[targetDisease]?[seriesGroupKey] = completedOn;
      }
    }
  }

  /// Per Figure 4-6 / Step 6b: any dose that was never matched to a target
  /// dose should be marked extraneous.
  void markExtraneousDoses() {
    for (final dose in doses) {
      if (dose.evalStatus == null) {
        dose
          ..evalStatus = EvalStatus.extraneous
          ..evalReason = EvalReason.seriesAlreadyCompleted;
      }
    }
  }

  void setUnsatisfiedDoses() {
    for (var i = targetDose; i < (series.seriesDose?.length ?? 0); i++) {
      evaluatedTargetDose[i] = TargetDoseStatus.notSatisfied;
    }
  }

  void indexDoses() {
    for (var i = 0; i < doses.length; i++) {
      doses[i].index = i;
      doses[i].observations = observations;
    }
  }

  /// Chapter 6 steps 2-6: walk the target dose collection, evaluating the
  /// next unevaluated dose against each in turn. Step 5a keeps a satisfied
  /// recurring target dose in play, which is the inner loop.
  void evaluateSeriesDoses() {
    for (final seriesDose in series.seriesDose ?? <SeriesDose>[]) {
      if (evaluatedDoses.length == doses.length) {
        break;
      } else {
        evaluateNextDose(seriesDose);
        // For recurring doses (e.g., Influenza), keep matching additional
        // doses against the same target dose instead of moving on.
        if (seriesDose.recurringDose == Binary.yes) {
          var prev = -1;
          while (prev != evaluatedDoses.length &&
              evaluatedDoses.length < doses.length) {
            prev = evaluatedDoses.length;
            evaluateNextDose(seriesDose);
          }
        }
      }
    }
  }

  /// Chapter 6 step 2: take the next antigen administered record that has not
  /// yet been evaluated, in ascending date order.
  void evaluateNextDose(SeriesDose seriesDose) {
    for (var i = evaluatedDoses.length; i < doses.length; i++) {
      final dose = doses[i];
      if (dose.evalStatus != null) {
        continue;
      } else {
        if (evaluateDose(seriesDose, dose)) {
          break;
        }
      }
    }
  }

  bool evaluateDose(SeriesDose seriesDose, VaxDose dose) {
    if (canSkipDose(seriesDose, dose)) {
      markDoseSkipped(seriesDose);
      return true;
    }

    if (evaluateDoseValidity(seriesDose, dose)) {
      markDoseValid(seriesDose, dose);
      return true;
    }

    return false;
  }

  /// Chapter 6 step 3: the conditional skip is evaluated against the current
  /// target dose, before the dose is evaluated against it. Recurring doses are
  /// not exempt — the recurring check is step 5, which happens *after*
  /// evaluation and only for a target dose that was satisfied, and step 5a
  /// makes the new target dose "identical to the current target dose",
  /// conditional skip included.
  ///
  /// An unconditional `recurringDose == yes -> false` used to sit here. It had
  /// no rule behind it and no case depended on it: removing it left the suite
  /// at 28 failures with an identical set.
  bool canSkipDose(SeriesDose seriesDose, VaxDose dose) {
    return canSkip(seriesDose, SkipContext.evaluation, dose.dateGiven);
  }

  void markDoseSkipped(SeriesDose seriesDose) {
    evaluatedTargetDose[targetDose] = TargetDoseStatus.skipped;
    updateTargetDose(seriesDose);
  }

  /// Records which component of step 6 decided this dose, for the trace.
  ///
  /// A dose that fails to count towards a series is the hardest thing to
  /// diagnose from the outside: the series simply reports one target dose
  /// fewer, and every later step inherits that. [verdict] names the component
  /// that decided it — age, interval, vaccine type — so the trace says which.
  void _traceDose(VaxDose dose, String verdict) => ForecastTrace.current?.log(
    '6 dose evaluation',
    '$targetDisease / ${series.seriesName}',
    'dose=${dose.doseId} given=${dose.dateGiven} '
        'targetDose=${targetDose + 1} $verdict',
  );

  bool evaluateDoseValidity(SeriesDose seriesDose, VaxDose dose) {
    final inadvertent = dose.isInadvertent(seriesDose);
    if (inadvertent) {
      _traceDose(dose, 'not counted: inadvertent');
      return false;
    }

    // Per Table 6-31: evaluate ALL remaining components, then combine.
    // 6.4 Evaluate Age
    final ageOk = dose.isValidByAge(seriesDose.age, targetDose);

    // 6.5/6.6 Evaluate Interval (preferable then allowable)
    final preferableOk = dose.evaluatePreferableInterval(
      seriesDose.preferableInterval,
      doses,
      targetDose,
    );
    final allowableOk =
        preferableOk ||
        dose.evaluateAllowableInterval(
          seriesDose.allowableInterval,
          doses,
          targetDose,
        );
    final intervalOk = preferableOk || allowableOk;

    if (!ageOk && !intervalOk) {
      // Both fail. Table 6-31 sets the status "with evaluation reasons",
      // plural, and defines no precedence between them, so none is imposed
      // here — the dose carries every reason that applies (VaxDose.evalReasons)
      // and evalReason reports one of them.
      _traceDose(dose, 'not counted: age and interval both fail');
      _evaluateConflictAndVaccine(seriesDose, dose);
      return false;
    }

    // Age-only failure
    if (!ageOk) {
      _traceDose(dose, 'not counted: age');
      _evaluateConflictAndVaccine(seriesDose, dose);
      return false;
    }

    // Interval-only failure
    if (!intervalOk) {
      dose.evalStatus ??= EvalStatus.notValid;
      dose.evalReason ??= EvalReason.intervalTooShort;
      _traceDose(dose, 'not counted: interval');
      _evaluateConflictAndVaccine(seriesDose, dose);
      return false;
    }

    // 6.7 Evaluate Live Virus Conflict
    if (dose.isLiveVirusConflict(doses, allPatientDoses: allPatientDoses)) {
      _traceDose(dose, 'not counted: live virus conflict');
      _evaluateVaccine(seriesDose, dose);
      return false;
    }

    // 6.8/6.9 Evaluate Vaccine Type (preferable then allowable)
    if (dose.isPreferredType(seriesDose.preferableVaccine, dob)) {
      _traceDose(dose, 'counted: preferable vaccine');
      return true;
    }
    final allowedType = dose.isAllowedType(seriesDose.allowableVaccine, dob);
    _traceDose(
      dose,
      allowedType
          ? 'counted: allowable vaccine'
          : 'not counted: vaccine type is neither preferable nor allowable',
    );
    return allowedType;
  }

  /// Figure 6-1 (Logic Specification v4.6, page 46): after age (6.4) and the
  /// intervals (6.5, 6.6) the flow goes on to the vaccine conflict (6.7) and
  /// the preferable and allowable vaccine (6.8, 6.9) whatever the earlier
  /// steps found, and Table 6-31 takes all of them as conditions and sets the
  /// status "with evaluation reasons". A dose that has already failed keeps
  /// the status and reason that step gave it; these steps add theirs to
  /// [VaxDose.evalReasons].
  ///
  /// Until 2026-12-30 a dose that failed age or interval left here, so its
  /// live virus conflict was never recorded: CDC's case 2013-0823 (two MMRV
  /// doses 27 days apart) expects "Live Virus Conflict" on the varicella
  /// evaluation and the engine gave only "Interval: too short". The suite
  /// passed because it accepted the reason from the measles series.
  void _evaluateConflictAndVaccine(SeriesDose seriesDose, VaxDose dose) {
    final status = dose.evalStatus;
    final reason = dose.evalReason;
    dose
      ..isLiveVirusConflict(doses, allPatientDoses: allPatientDoses)
      ..evalStatus = status
      ..evalReason = reason;
    _evaluateVaccine(seriesDose, dose);
  }

  /// Figure 6-1, steps 6.8 and 6.9, for a dose an earlier step has already
  /// failed: see [_evaluateConflictAndVaccine].
  void _evaluateVaccine(SeriesDose seriesDose, VaxDose dose) {
    final status = dose.evalStatus;
    final reason = dose.evalReason;
    if (!dose.isPreferredType(seriesDose.preferableVaccine, dob)) {
      dose.isAllowedType(seriesDose.allowableVaccine, dob);
    }
    dose
      ..evalStatus = status
      ..evalReason = reason;
  }

  /// Table 6-31: the target dose is satisfied and the evaluation status is
  /// 'Valid'. Step 4a then pushes on to the next target dose.
  void markDoseValid(SeriesDose seriesDose, VaxDose dose) {
    dose
      ..evalStatus = EvalStatus.valid
      ..targetDoseSatisfied = targetDose;
    evaluatedDoses.add(dose);
    evaluatedTargetDose[targetDose] = TargetDoseStatus.satisfied;
    updateTargetDose(seriesDose);
  }

  /// Whether the patient is younger than this series' minimum age to start
  /// and has not started it. Table A-1 defines Minimum Age To Start as "the
  /// earliest age an antigen series may be started"; the basis and history
  /// are on the gate in [forecast] (CDC-REPORT.md finding 15).
  ///
  /// Also read by the best patient series step for a contraindicated antigen,
  /// whose series never reach [forecast]: until 2026-12-30 a contraindicated
  /// 2-month-old's pneumococcal dose was reported "not valid, too young" from
  /// "Pneumococcal 50+ 1-dose PCV series" (CDC case 2016-UC-0014), which the
  /// same child without the contraindication is never judged by.
  bool get beforeMinimumAgeToStart {
    final minAgeToStart = series.selectSeries?.minAgeToStart;
    return minAgeToStart != null &&
        evaluatedDoses.isEmpty &&
        assessmentDate < dob.change(minAgeToStart);
  }

  void forecast(
    List<VaccineContraindication> vaccineContraindications,
    bool evidenceOfImmunity,
  ) {
    /// A series carrying a minimum age to start cannot be *started* by a
    /// patient younger than that age, and so must not recommend anything —
    /// but only while it is still unstarted.
    ///
    /// Basis: Table A-1 (glossary) defines Minimum Age To Start as "the
    /// earliest age an antigen series may be started". Logic specification
    /// v4.6 has no business rule that uses it (searched 2026-12-28; Maximum
    /// Age To Start appears only in SELECTSCORE-2, for Standard series), so
    /// this gate applies the definition, to every series type the data puts
    /// the field on. CDC-REPORT.md finding 15.
    ///
    /// The engine honoured the maximum age to start but never its counterpart,
    /// which arrived with the CDSi 4.61 supporting data. Each series group is
    /// its own [VaxGroup], so "RSV 75 years+ 1-dose series" (minimum age to
    /// start 50 years) had no sibling to lose to and forecast unopposed: a
    /// five-day-old with cystic fibrosis was told to come back at her birth
    /// date plus 75 years. The same gate appears on pneumococcal, HPV, rabies,
    /// meningococcal B and cholera series.
    ///
    /// A patient who already holds a valid dose in the series has started it,
    /// whatever their age now, and the remaining doses must still be
    /// forecast. Gating those too dropped the dates of a series the engine
    /// had itself selected as the best patient series, so the group answered
    /// "Not Complete" with no dates at all: a first Heplisav-B at 18 years
    /// minus 4 days (`2018-0019`, the dose valid on the four-day grace
    /// period, series minimum age to start 18 years) and a PPSV23 at 47 in
    /// the "Pneumococcal 50+" series (`2024-0102`, minimum age to start 50
    /// years, next dose due at the 50th birthday).
    ///
    /// A series the patient cannot start is not a series they are on, so it
    /// must also stop representing them: leaving the status at the default
    /// "Not Complete" let step 8.14 pick the *unstartable* series as the best
    /// patient series and report its status for the whole vaccine group. An
    /// eight-month-old had aged out of the infant RSV series, but the "RSV 75
    /// years+" series in the other series group still read Not Complete, so
    /// the group answered Not Complete where CDSi says Aged Out
    /// (`2023-0034`). Not Recommended is dismissed by 8.14 the same way Aged
    /// Out is, which leaves the aged-out infant series to speak for the group.
    if (beforeMinimumAgeToStart) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.notRecommended;
      forecastReason = ForecastReason.patientHasNotReachedTheMinimumAgeToStart;
      return;
    }

    evaluateConditionalSkip(assessmentDate: assessmentDate);
    // Table 7-6 tests "contraindication begin age date <= assessment date <
    // contraindication end age date" and the observations active then; Table
    // 7-4 assumes the current date only when the assessment date is empty.
    // Leaving it out made every vaccine contraindication use today: a
    // pregnancy recorded with a date (2016-UC-0029 dated 2015-05-01, assessed
    // 2015-06-19) had ended by today, so LAIV was not contraindicated.
    determineContraindications(
      assessmentDate: assessmentDate,
      vaccineContraindications: vaccineContraindications,
    );
    determineForecastNeed(evidenceOfImmunity);
    ForecastTrace.current?.log(
      '7 forecast need',
      '$targetDisease / ${series.seriesName}',
      'type=${series.seriesType} status=$seriesStatus '
          'another=$shouldRecieveAnotherDose reason=$forecastReason',
    );
    if (shouldRecieveAnotherDose) {
      var currentTargetDose = -1;
      while (currentTargetDose != targetDose) {
        // When conditional skip advanced targetDose on a previous
        // iteration, recompute candidateEarliestDate for the new
        // target dose's age and interval requirements.
        if (currentTargetDose != -1) {
          _computeCandidateEarliestDate();
          if (!shouldRecieveAnotherDose) break;
        }
        generateForecast();
        currentTargetDose = targetDose;
        evaluateConditionalSkip(assessmentDate: candidateEarliestDate);
      }
      _applyPregnancyTiming();
      _applyUndatedTransplant();
      if (candidateEarliestDate != null) _recommendVaccines();
      ForecastTrace.current?.log(
        '7 forecast dates',
        '$targetDisease / ${series.seriesName}',
        'targetDose=$targetDose earliest=$candidateEarliestDate '
            'recommended=$adjustedRecommendedDate '
            'pastDue=$adjustedPastDueDate',
      );
    }
  }

  /// A target dose whose interval counts from the date of a stem cell
  /// transplant, CDSi observation 171 (CALCDTINT-9; dose 1 of "Hib risk
  /// 3-dose series"), when the transplant is recorded with no date.
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi (CALCDTINT-9, Table 6-17),
  /// OpenEvidence 2026-12-29 (oe_answers/undated-transplant-hib-2026-12-29.md,
  /// [undatedTransplant]):
  /// - "Code first recorded 6 or more months ago: dose 1 is due now": the
  ///   dates count from the latest day the records allow the transplant
  ///   ([_getObservationDateForForecast]);
  /// - "Code recorded less than 6 months ago, or its date is unknown: give no
  ///   firm due date": no dates, [ForecastReason.transplantDateNeeded];
  /// - "Any recent uncounted dose: still keep at least 4 weeks before the
  ///   next one."
  void _applyUndatedTransplant() {
    if (!shouldRecieveAnotherDose) return;
    final fromTransplant = series.seriesDose
        ?.elementAtOrNull(targetDose)
        ?.preferableInterval
        ?.firstWhereOrNull(
          (i) => i.fromRelevantObs?.code == transplantDateObservation,
        );
    if (fromTransplant == null) return;
    final undated = undatedTransplant(observations.observation, dob);
    if (undated == null) return;
    final shownFrom = shownAfterTransplantFrom(undated, fromTransplant.minInt);
    if (shownFrom == null || assessmentDate < shownFrom) {
      candidateEarliestDate = null;
      adjustedRecommendedDate = null;
      adjustedPastDueDate = null;
      latestDate = null;
      // The interval dates count from the latest day the records allow the
      // transplant, which is not the transplant date; the note gives the
      // date they lead to.
      earliestRecommendedIntervalDate = null;
      latestRecommendedIntervalDate = null;
      forecastReason = ForecastReason.transplantDateNeeded;
      return;
    }
    final last = _getLastValidOrNotValidDose()?.dateGiven;
    if (last == null) return;
    final after = last.change(afterUncountedTransplantDose);
    VaxDate? atLeast(VaxDate? date) =>
        date == null || date < after ? after : date;
    candidateEarliestDate = atLeast(candidateEarliestDate);
    adjustedRecommendedDate = atLeast(adjustedRecommendedDate);
    adjustedPastDueDate = atLeast(adjustedPastDueDate);
  }

  /// A target dose whose interval counts from the onset of pregnancy, CDSi
  /// observation 170 (CALCDTINT-9; the Tdap and maternal RSV series).
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi (CALCDTINT-9, FORECASTDT-3),
  /// OpenEvidence 2026-12-24:
  /// - no date for observation 170: "Show as indicated, timing unknown, not
  ///   due" (oe_answers/v2-followup-2026-12-24.md 1g). CALCDTINT-9 skipped
  ///   the interval and the Tdap series fell due at birth;
  /// - RSV, dated by a completed-weeks code: "RSV end: yes, use the earliest
  ///   possible week 0" (engine-pregnancy-dating-recall-2026-12-24.md 1a),
  ///   so the past due date moves back by the range;
  /// - RSV past that date: "From 37 weeks 0 days show 'window closed; plan
  ///   infant RSV antibody', never 'overdue'" (1b).
  void _applyPregnancyTiming() {
    if (!shouldRecieveAnotherDose) return;
    final seriesDose = series.seriesDose?.elementAtOrNull(targetDose);
    final fromOnset = seriesDose?.preferableInterval?.firstWhereOrNull(
      (i) => i.fromRelevantObs?.code == onsetOfPregnancyObservation,
    );
    if (fromOnset == null) return;
    if (_getObservationDateForForecast(fromOnset.fromRelevantObs) == null) {
      candidateEarliestDate = null;
      adjustedRecommendedDate = null;
      adjustedPastDueDate = null;
      latestDate = null;
      forecastReason = ForecastReason.pregnancyTimingUnknown;
      return;
    }
    if (targetDisease != 'RSV') return;
    // The window's last day: FORECASTDT-3's latest recommended interval date
    // minus one day, less the dating range.
    final shift = observations.pregnancyDating?.rsvEndShiftDays ?? 0;
    var windowEnd = latestRecommendedIntervalDate
        ?.change('-1 day')
        .change('-$shift days');
    if (windowEnd == null) return;
    // "RSV also needs its seasonal limit: September through January" (1):
    // the window ends no later than CDSi's seasonal recommendation end date.
    final seasonEnd = seriesDose?.seasonalRecommendation?.endDate;
    if (seasonEnd != null && seasonEnd.isNotEmpty) {
      final end = VaxDate.fromString(seasonEnd, true);
      if (end < windowEnd) windowEnd = end;
    }
    // Closed when the assessment date is past it, or when the earliest date
    // (no earlier than the season's start, CDSi's seasonal recommendation)
    // falls after it.
    final earliest = candidateEarliestDate;
    if (assessmentDate > windowEnd ||
        (earliest != null && earliest > windowEnd)) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.notRecommended;
      forecastReason = ForecastReason.pregnancyWindowClosed;
      return;
    }
    if (adjustedPastDueDate != null && adjustedPastDueDate! > windowEnd) {
      adjustedPastDueDate = windowEnd;
    }
  }

  void evaluateConditionalSkip({VaxDate? assessmentDate}) {
    assessmentDate ??= VaxDate.now();
    while (targetDose < (series.seriesDose?.length ?? 0)) {
      final seriesDose = series.seriesDose![targetDose];

      // Don't overwrite already satisfied doses — advance past them
      if (evaluatedTargetDose[targetDose] == TargetDoseStatus.satisfied) {
        // Chapter 6 step 5a: satisfying a recurring target dose inserts a new
        // target dose identical to it, so the collection does not advance —
        // that is the `break` below. The skip is still asked, because the new
        // target dose carries the same conditional skip, and it is what says
        // whether the patient is done for this period (e.g. a seasonal dose
        // already given).
        if (seriesDose.recurringDose == Binary.yes) {
          if (canSkip(seriesDose, SkipContext.forecast, assessmentDate)) {
            targetDose++;
            continue;
          } else {
            break;
          }
        }
        targetDose++;
        continue;
      }

      /// Normal skip check, except this time for forecast
      if (canSkip(seriesDose, SkipContext.forecast, assessmentDate)) {
        evaluatedTargetDose[targetDose] = TargetDoseStatus.skipped;
        targetDose++;
      } else {
        break;
      }
    }
  }

  /// Table 6-11: can the target dose be skipped? A conditional skip applies in
  /// the context it declares — evaluation, forecast, or both.
  bool canSkip(
    SeriesDose seriesDose,
    SkipContext skipContext,
    VaxDate evalDate,
  ) =>
      seriesDose.conditionalSkip?.any(
        (conditionalSkip) =>
            (conditionalSkip.context == SkipContext.both ||
                conditionalSkip.context == skipContext) &&
            evaluateSkipCondition(conditionalSkip, skipContext, evalDate),
      ) ??
      false;

  /// Table 6-11: how many sets were met, against the skip's set logic.
  bool evaluateSkipCondition(
    ConditionalSkip conditionalSkip,
    SkipContext skipContext,
    VaxDate evalDate,
  ) {
    final andLogic = conditionalSkip.setLogic?.toLowerCase() == 'and';
    final results =
        conditionalSkip.set_
            ?.map((set) => skipSet(set, skipContext, evalDate))
            .toList() ??
        <bool>[];
    return andLogic ? results.every((res) => res) : results.any((res) => res);
  }

  /// Table 6-10: is the conditional skip set met? How many conditions were
  /// met, against the set's condition logic.
  bool skipSet(VaxSet set_, SkipContext skipContext, VaxDate evalDate) {
    final andLogic = set_.conditionLogic?.toLowerCase() == 'and';
    final conditionResults =
        set_.condition
            ?.map(
              (condition) =>
                  evaluateCondition(condition, evalDate, set_, skipContext),
            )
            .toList() ??
        <bool>[];
    return andLogic
        ? conditionResults.every((res) => res)
        : conditionResults.any((res) => res);
  }

  /// Dispatch by conditional skip condition type: Table 6-6 age, Table 6-7
  /// completed series, Table 6-8 interval, Table 6-9 vaccine count.
  bool evaluateCondition(
    VaxCondition condition,
    VaxDate evalDate,
    VaxSet set_,
    SkipContext skipContext,
  ) {
    switch (condition.conditionType?.toLowerCase()) {
      case 'age':
        return skipByAge(condition, evalDate);
      case 'completed series':
        return skipByCompletedSeries(condition, evalDate);
      case 'interval':
        return skipByInterval(condition, evalDate);
      case 'vaccine count by age':
        return skipByCount(condition, dob, true, evalDate, skipContext);
      case 'vaccine count by date':
        return skipByCount(condition, evalDate, false, evalDate, skipContext);
      case 'vaccine count by date and age':
        return skipByCountDateAndAge(condition, evalDate, skipContext);
      default:
        return false;
    }
  }

  bool skipByAge(VaxCondition condition, VaxDate evalDate) {
    final conditionalSkipBeginAgeDate = dob.changeNullable(
      condition.beginAge,
      false,
    )!;

    final conditionalSkipEndAgeDate = dob.changeNullable(
      condition.endAge,
      true,
    )!;

    return evalDate >= conditionalSkipBeginAgeDate &&
        evalDate < conditionalSkipEndAgeDate;
  }

  /// ⚠️ DELIBERATE DEVIATION from the literal text of Table 6-7, kept because
  /// the literal reading is clinically wrong. Decided 2026-08-28. Reported to
  /// CDC; see CDSI-OE-ADJUDICATED.md section 13.
  ///
  /// Table 6-7 asks only: "Does the Conditional Skip Series Group identify a
  /// Series Group with at least one relevant patient series with a patient
  /// series status of 'Complete'?" Present tense, no date. The Conditional Skip
  /// Reference Date of CONDSKIP-2 is consumed by Table 6-6 (Age) and Table 6-8
  /// (Interval) and by nothing else.
  ///
  /// We answer it as of [evalDate] anyway: when evaluating a dose given in the
  /// past, the question is what was true on the date that dose was given, not
  /// on the date the evaluation is being run. Table 6-7 omitting the reference
  /// date its sibling conditions carry is a drafting mistake.
  ///
  /// Only this reading satisfies both governing cases. A dialysis patient's
  /// four HepB doses must all count toward the risk series even though the
  /// standard group completed part way through them (`2024-UC-0019`) — ACIP
  /// keeps a separate 4-dose hemodialysis schedule as a distinct special
  /// situation (MMWR 72(6)). And a lab worker's single adult polio booster,
  /// given decades after he finished the childhood series, must not seed a
  /// fresh risk series as its dose 1 (`2016-UC-0133`). An end-state reading
  /// gets the second right and the first wrong.
  ///
  /// The end-state flag remains the fallback where no completion date is known,
  /// which is completion recorded during the forecast pass, where there is no
  /// satisfying dose to date it by.
  bool skipByCompletedSeries(VaxCondition condition, VaxDate evalDate) {
    final completedOn =
        seriesGroupCompletionDate[targetDisease]?[condition.seriesGroups];
    if (completedOn != null) {
      return evalDate >= completedOn;
    }
    return seriesGroupCompletion[targetDisease]?[condition.seriesGroups] ??
        false;
  }

  /// Table 6-8: has at least one dose been administered, and is the Conditional
  /// Skip Reference Date on or after the Conditional Skip Interval Date?
  bool skipByInterval(VaxCondition condition, VaxDate evalDate) {
    if (targetDose == 0) {
      return false;
    } else {
      final conditionalSkipIntervalDate = lastCompleted!.dateGiven
          .changeNullable(condition.interval, true)!;
      return evalDate >= conditionalSkipIntervalDate;
    }
  }

  bool skipByCountDateAndAge(
    VaxCondition condition,
    VaxDate referenceDate,
    SkipContext skipContext,
  ) {
    final startDate = condition.startDate == null
        ? dob.changeNullable(condition.beginAge, false)
        : VaxDate.fromString(condition.startDate!, true);
    final endDate = condition.endDate == null
        ? dob.changeNullable(condition.endAge, true)
        : VaxDate.fromString(condition.endDate!);
    final ageEndDate = dob.changeNullable(condition.endAge, true);
    final types = parseTypes(condition.vaccineTypes);
    final totalCount = countVaccinesDateAndAge(
      types,
      startDate,
      endDate,
      ageEndDate,
      condition.doseType,
      referenceDate,
      skipContext,
    );
    return evaluateCountLogic(
      totalCount,
      condition.doseCountLogic,
      condition.doseCount,
    );
  }

  /// The doses a conditional skip counts, per CONDSKIP-1.
  ///
  /// CONDSKIP-1 counts *the patient's vaccine doses administered* — not the
  /// doses this series happens to have evaluated — where the vaccine type is
  /// one of the conditional skip vaccine types, the date administered falls
  /// inside the skip's age and date windows, and the evaluation status is
  /// 'Valid' when the dose type is 'Valid' or any status when it is 'Total'.
  ///
  /// This used to widen to all patient doses only while forecasting; while
  /// evaluating it saw just this series' own evaluated doses. So an asplenic
  /// child's two infant Hib doses could not satisfy "2 or more doses before 12
  /// months" (`2016-UC-0061`): they had failed the risk series' own 12-month
  /// minimum age, so the series had evaluated neither and counted 0.
  ///
  /// Two bounds keep it honest, and both are load-bearing — measured, each one
  /// alone is worse than doing nothing:
  ///
  /// - **The antigen.** Table 6-9: where a condition names no vaccine types,
  ///   "any vaccine valid for the antigen is permitted". `allPatientDoses` is
  ///   every dose the patient ever had, so without this a Hib or pneumococcal
  ///   skip counts their DTaP, HepB and polio doses too. An earlier attempt
  ///   without this filter broke 11 cases.
  /// - **The reference date**, which CONDSKIP-2 defines as the date
  ///   administered of the dose being evaluated, or the assessment date when
  ///   forecasting. Counting doses given after it means deciding whether to
  ///   skip a dose using doses that did not exist yet. Unbounded — antigen
  ///   filter and all — that broke 21 cases while fixing 1.
  ///
  /// Forecasting is unaffected: there the reference date is the assessment
  /// date, so every past dose still counts, as it did before.
  ///
  /// A 'Valid' count still comes from this series' evaluated doses: "valid"
  /// has no meaning except with respect to a patient series.
  List<VaxDose> conditionalSkipSource(
    List<int> types,
    DoseType? doseType,
    VaxDate referenceDate,
    SkipContext skipContext,
  ) {
    if (doseType != DoseType.total || allPatientDoses.isEmpty) {
      return evaluatedDoses;
    }
    final evaluating = skipContext == SkipContext.evaluation;
    return allPatientDoses
        .where(
          (dose) =>
              (evaluating
                  ? dose.dateGiven < referenceDate
                  : dose.dateGiven <= referenceDate) &&
              (types.isNotEmpty ||
                  dose.antigens.any(
                    (antigen) =>
                        antigen.toLowerCase() == targetDisease.toLowerCase(),
                  )),
        )
        .toList();
  }

  /// CONDSKIP-1 with both an age window and a date window (Table 6-9).
  int countVaccinesDateAndAge(
    List<int> types,
    VaxDate? startDate,
    VaxDate? endDate,
    VaxDate? ageEndDate,
    DoseType? doseType,
    VaxDate referenceDate,
    SkipContext skipContext,
  ) {
    final source = conditionalSkipSource(
      types,
      doseType,
      referenceDate,
      skipContext,
    );
    return source
        .where(
          (dose) =>
              (types.isEmpty || types.contains(dose.cvxAsInt)) &&
              (startDate == null || dose.dateGiven >= startDate) &&
              (endDate == null || dose.dateGiven <= endDate) &&
              (ageEndDate == null || dose.dateGiven < ageEndDate) &&
              (doseType == DoseType.total ||
                  (doseType == DoseType.valid &&
                      dose.evalStatus == EvalStatus.valid)),
        )
        .length;
  }

  /// Table 6-9: vaccine count by age, or by date.
  bool skipByCount(
    VaxCondition condition,
    VaxDate refDate,
    bool byAge,
    VaxDate referenceDate,
    SkipContext skipContext,
  ) {
    final startDate = byAge
        ? dob.changeNullable(condition.beginAge, false)
        : condition.startDate == null
        ? null
        : VaxDate.fromString(condition.startDate!, true);
    final endDate = byAge
        ? dob.changeNullable(condition.endAge, true)
        : condition.endDate == null
        ? null
        : VaxDate.fromString(condition.endDate!);
    final types = parseTypes(condition.vaccineTypes);
    final totalCount = countVaccines(
      types,
      startDate,
      endDate,
      condition.doseType,
      referenceDate,
      skipContext,
    );
    return evaluateCountLogic(
      totalCount,
      condition.doseCountLogic,
      condition.doseCount,
    );
  }

  List<int> parseTypes(String? vaccineTypes) {
    return vaccineTypes
            ?.split(';')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .toList() ??
        <int>[];
  }

  /// CONDSKIP-1: the count of conditional doses administered.
  int countVaccines(
    List<int> types,
    VaxDate? startDate,
    VaxDate? endDate,
    DoseType? doseType,
    VaxDate referenceDate,
    SkipContext skipContext,
  ) {
    final source = conditionalSkipSource(
      types,
      doseType,
      referenceDate,
      skipContext,
    );
    return source
        .where(
          (dose) =>
              (types.isEmpty || types.contains(dose.cvxAsInt)) &&
              (startDate == null || dose.dateGiven >= startDate) &&
              (endDate == null || dose.dateGiven <= endDate) &&
              (doseType == DoseType.total ||
                  (doseType == DoseType.valid &&
                      dose.evalStatus == EvalStatus.valid)),
        )
        .length;
  }

  /// Table 6-9: the dose count logic — greater than, equal to, or less than
  /// the conditional skip dose count.
  bool evaluateCountLogic(
    int actualCount,
    String? logic,
    String? requiredCountStr,
  ) {
    final requiredCount = int.tryParse(requiredCountStr ?? '0') ?? 0;
    switch (logic?.toLowerCase()) {
      case 'greater':
        return actualCount > requiredCount;
      case 'greater than':
        return actualCount > requiredCount;
      case 'less':
        return actualCount < requiredCount;
      case 'less than':
        return actualCount < requiredCount;
      case 'equal':
      case 'equal to':
        return actualCount == requiredCount;
      default:
        throw Exception('Invalid count logic');
    }
  }

  /// Filter ages by effectiveDate/cessationDate range.
  /// Returns only ages whose date range covers [date].
  List<VaxAge> _filterAges(List<VaxAge>? ages, VaxDate date) {
    if (ages == null || ages.isEmpty) return <VaxAge>[];
    final filtered = ages
        .where(
          (a) =>
              VaxDate.fromNullableString(a.effectiveDate) <= date &&
              date <= VaxDate.fromNullableString(a.cessationDate, true),
        )
        .toList();
    // If only one age entry and no effectiveDate/cessationDate, it always
    // applies (common case: most antigens have a single age entry).
    if (filtered.isEmpty && ages.length == 1) return ages;
    return filtered;
  }

  /// Filter intervals by effectiveDate/cessationDate range.
  /// Returns only intervals whose date range covers [date].
  List<Interval> _filterIntervals(List<Interval>? intervals, VaxDate date) {
    if (intervals == null || intervals.isEmpty) return <Interval>[];
    final filtered = intervals
        .where(
          (i) =>
              VaxDate.fromNullableString(i.effectiveDate) <= date &&
              date <= VaxDate.fromNullableString(i.cessationDate, true),
        )
        .toList();
    // If only one interval entry with no effectiveDate/cessationDate,
    // it always applies.
    if (filtered.isEmpty && intervals.length == 1) return intervals;
    return filtered;
  }

  /// The preferable intervals of [dose] in force on [date].
  List<Interval> activeIntervals(SeriesDose dose, VaxDate date) =>
      _filterIntervals(dose.preferableInterval, date);

  /// Get the last dose with evalStatus Valid or Not Valid (not inadvertent).
  /// This is the correct reference dose per CALCDTINT-1.
  VaxDose? _getLastValidOrNotValidDose() {
    for (var i = doses.length - 1; i >= 0; i--) {
      final d = doses[i];
      if (!d.inadvertent &&
          (d.evalStatus == EvalStatus.valid ||
              d.evalStatus == EvalStatus.notValid)) {
        return d;
      }
    }
    return null;
  }

  /// Get reference dose date for a forecast interval.
  /// Mirrors VaxDose.getReferenceDate() but operates at series level for
  /// forecast context (includes notValid doses per CALCDTINT-1).
  VaxDate? _getReferenceDateForForecast(Interval interval) {
    if (interval.fromPrevious == 'Y') {
      // Last dose with evalStatus Valid or Not Valid, not inadvertent
      return _getLastValidOrNotValidDose()?.dateGiven;
    } else if (interval.fromTargetDose != null) {
      return doses
          .firstWhereOrNull(
            (d) => d.targetDoseSatisfied == interval.fromTargetDose! - 1,
          )
          ?.dateGiven;
    } else if (interval.fromMostRecent != null) {
      final types = interval.mostRecent ?? <int>[];
      return doses
          .lastWhereOrNull(
            (d) =>
                types.contains(d.cvxAsInt) &&
                !d.inadvertent &&
                (d.evalStatus == EvalStatus.valid ||
                    d.evalStatus == EvalStatus.notValid),
          )
          ?.dateGiven;
    } else if (interval.fromRelevantObs != null) {
      // CALCDTINT-9: Use observation date of the most recent active patient
      // observation matching the fromRelevantObs code.
      return _getObservationDateForForecast(interval.fromRelevantObs);
    }
    return null;
  }

  /// Per CALCDTINT-9: Get the observation date from the most recent active
  /// patient observation matching the given observation code.
  VaxDate? _getObservationDateForForecast(ObservationCode? relevantObs) {
    // The most recent observation's date; a transplant with no date is timed
    // from the latest day the records allow it (OpenEvidence 2026-12-29,
    // [undatedTransplant]).
    return observationEventDate(observations.observation, relevantObs?.code) ??
        (relevantObs?.code == transplantDateObservation
            ? undatedTransplant(observations.observation, dob)?.noLaterThan
            : null);
  }

  /// Compute candidateEarliestDate for the current targetDose.
  /// Per CDSi Section 7.1: takes the latest of minimum age date, minimum
  /// interval dates, forecast conflict end dates, seasonal recommendation
  /// start date, inadvertent administration dates, and most recent dose date.
  /// Called by determineForecastNeed() and again in forecast() when
  /// conditional skip advances targetDose.
  void _computeCandidateEarliestDate() {
    if (targetDose >= (series.seriesDose?.length ?? 0)) return;
    final seriesDose = series.seriesDose![targetDose];

    // Filter ages by effectiveDate/cessationDate
    final filteredAges = _filterAges(seriesDose.age, assessmentDate);

    final maximumAgeDate = filteredAges.firstOrNull?.maxAge == null
        ? VaxDate.max()
        : dob.change(filteredAges.first.maxAge!);

    if (assessmentDate >= maximumAgeDate) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.agedOut;
      forecastReason = ForecastReason.patientHasExceededTheMaximumAge;
      return;
    }

    /// The candidate earliest date must be the latest of the following dates:
    /// • Minimum age date
    candidateEarliestDate = filteredAges.firstOrNull?.minAge == null
        ? dob
        : dob.change(filteredAges.first.minAge!);

    // Filter intervals by effectiveDate/cessationDate
    final filteredIntervals = _filterIntervals(
      seriesDose.preferableInterval,
      assessmentDate,
    );

    /// • Latest of all minimum interval dates
    /// Per CALCDTINT-1: reference dose includes Valid or Not Valid
    /// (not inadvertent). Each interval resolves its own reference
    /// via fromPrevious/fromTargetDose/fromMostRecent.
    for (final interval in filteredIntervals) {
      final refDate = _getReferenceDateForForecast(interval);
      if (refDate != null && interval.minInt != null) {
        final intervalDate = refDate.change(interval.minInt!);
        candidateEarliestDate = candidateEarliestDate! > intervalDate
            ? candidateEarliestDate
            : intervalDate;
      }
    }

    /// • Latest of all forecast conflict end dates
    /// Per CDSi Section 7.1: check ALL patient doses for cross-antigen
    /// live virus conflicts, not just doses in the current series.
    _applyLiveVirusConflictDates(seriesDose);

    /// • Seasonal recommendation start date
    final seasonalRecommendationStartDate = VaxDate.fromNullableString(
      seriesDose.seasonalRecommendation?.startDate,
    );
    candidateEarliestDate =
        candidateEarliestDate! > seasonalRecommendationStartDate
        ? candidateEarliestDate
        : seasonalRecommendationStartDate;

    /// • Latest of all dates administered of any inadvertent administration
    final lastDateInadvertentAdministered =
        doses
            .lastWhereOrNull(
              (element) => element.evalReason == EvalReason.inadvertentVaccine,
            )
            ?.dateGiven ??
        VaxDate.min();
    candidateEarliestDate =
        candidateEarliestDate! > lastDateInadvertentAdministered
        ? candidateEarliestDate
        : lastDateInadvertentAdministered;

    /// • Date administered of the most recent vaccine dose
    ///   administered (Valid or Not Valid, not inadvertent)
    final lastDateAdministered =
        _getLastValidOrNotValidDose()?.dateGiven ?? VaxDate.min();
    candidateEarliestDate = candidateEarliestDate! > lastDateAdministered
        ? candidateEarliestDate
        : lastDateAdministered;

    /// • Minimum age date (using filtered ages)
    final minimumAgeDate = dob.changeNullable(
      filteredAges.firstOrNull?.minAge,
      false,
    )!;
    candidateEarliestDate = candidateEarliestDate! > minimumAgeDate
        ? candidateEarliestDate
        : minimumAgeDate;

    /// If the candidateEarliestDate is after or the same as the
    /// maximum age date
    if (candidateEarliestDate! >= maximumAgeDate) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.agedOut;
      forecastReason =
          ForecastReason.patientIsUnableToFinishTheSeriesPriorToTheMaximumAge;
    } else {
      shouldRecieveAnotherDose = true;
      seriesStatus = SeriesStatus.notComplete;
    }
  }

  /// Apply live virus conflict dates from ALL patient doses to
  /// candidateEarliestDate. Per CDSi Section 7.1, the forecast conflict
  /// check considers all vaccine doses administered to the patient,
  /// not just doses in the current series.
  /// Note: allPatientDoses are the original dose objects (not evaluated
  /// copies), so we don't filter by evalStatus — any administered dose
  /// can cause a live virus conflict for forecast purposes.
  void _applyLiveVirusConflictDates(SeriesDose seriesDose) {
    final dosesToCheck = allPatientDoses.isNotEmpty ? allPatientDoses : doses;
    final byPrevious = _liveVirusConflictsByPrevious();
    for (var i = dosesToCheck.length - 1; i >= 0; i--) {
      final dose = dosesToCheck[i];
      final liveVirusConflicts = byPrevious[dose.cvxAsInt];
      if (liveVirusConflicts != null) {
        for (final conflict in liveVirusConflicts) {
          final preferredConflict = seriesDose.preferableVaccine
              ?.firstWhereOrNull(
                (element) => element.cvxAsInt == conflict.current?.cvxAsInt,
              );
          if (preferredConflict != null &&
              conflict.conflictEndInterval != null) {
            final forecastConflictEndDate = dose.dateGiven.change(
              conflict.conflictEndInterval!,
            );
            candidateEarliestDate =
                candidateEarliestDate! > forecastConflictEndDate
                ? candidateEarliestDate
                : forecastConflictEndDate;
          }
        }
      }
    }
  }

  /// The schedule's live virus conflicts (CDSi Section 7.1) grouped by the
  /// previous vaccine's CVX, built once per schedule. Scanning the whole
  /// list for every past dose in every series was 38% of engine time for a
  /// fully vaccinated child (VM profiler, 2026-11-23). Keyed by the list
  /// itself, so a different schedule (CDC or WHO) gets its own grouping.
  static final _conflictIndex = Expando<Map<int?, List<LiveVirusConflict>>>(
    'liveVirusConflicts',
  );

  static Map<int?, List<LiveVirusConflict>> _liveVirusConflictsByPrevious() {
    final list = activeScheduleData.liveVirusConflicts?.liveVirusConflict;
    if (list == null) return const {};
    return _conflictIndex[list] ??= () {
      final index = <int?, List<LiveVirusConflict>>{};
      for (final c in list) {
        (index[c.previous?.cvxAsInt] ??= []).add(c);
      }
      return index;
    }();
  }

  /// Tables 7-5 and 7-6: does the antigen or vaccine contraindication apply to
  /// the patient? Table 7-7 then makes the patient series contraindicated.
  void determineContraindications({
    VaxDate? assessmentDate,
    required List<VaccineContraindication> vaccineContraindications,
  }) {
    if (targetDose != series.seriesDose?.length) {
      assessmentDate ??= VaxDate.now();
      // Work on copies so we don't mutate the original supporting data.
      final preferableVaccines =
          series.seriesDose?[targetDose].preferableVaccine?.toList() ??
          <Vaccine>[];
      final allowableVaccines =
          series.seriesDose?[targetDose].allowableVaccine?.toList() ??
          <Vaccine>[];

      /// Check each of the contraindications (we already ensured they apply
      /// to the patient in a previous step)
      // TODO(Dokotela): if there's no date associated with an observation,
      // do we assume it's active and apply it? Currently, we do.
      // We check and see which of the patient's observations are applicable
      // for the given assessmentDate
      final currentObservations =
          (observations.observation?.toList() ?? <VaxObservation>[])
            ..retainWhere((element) => element.isCurrentOn(assessmentDate!));

      /// Get the list of the ints associated with the observations
      final obsInts = currentObservations.map((e) => e.codeAsInt ?? -1).toList()
        ..removeWhere((element) => element == -1);

      /// We remove any contraindications that are not applicable, by ensuring
      /// that their code appears in the list of current observations of the
      /// patient
      final currentContraindications = vaccineContraindications.where(
        (element) => obsInts.contains(element.codeAsInt),
      );
      final contraindicatedVaccines = currentContraindications
          .expand((element) => element.contraindicatedVaccine ?? <Vaccine>[])
          .toSet();

      for (final vaccineContraindication in contraindicatedVaccines) {
        /// If the dates are appropriate to apply to a patient, we note that
        /// this dose is contraindicated, and stop checking
        if (dob.changeNullable(vaccineContraindication.beginAge, false)! <=
                assessmentDate &&
            assessmentDate <
                dob.changeNullable(vaccineContraindication.endAge, true)!) {
          final removedCvx = vaccineContraindication.cvxAsInt;
          if (removedCvx != null &&
              !contraindicatedCvxCodes.contains('$removedCvx')) {
            contraindicatedCvxCodes.add('$removedCvx');
          }
          preferableVaccines.removeWhere(
            (element) => element.cvxAsInt == vaccineContraindication.cvxAsInt,
          );
          allowableVaccines.removeWhere(
            (element) => element.cvxAsInt == vaccineContraindication.cvxAsInt,
          );
          // Series is only contraindicated when ALL usable vaccines
          // (preferable + allowable) are removed.
          if (preferableVaccines.isEmpty && allowableVaccines.isEmpty) {
            isContraindicated = true;
            break;
          }
        }
      }
    }
  }

  void determineForecastNeed(bool evidenceOfImmunity) {
    /// if there is evidence of immunity
    if (evidenceOfImmunity || seriesStatus == SeriesStatus.immune) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.immune;
      forecastReason = ForecastReason.patientHasEvidenceOfImmunity;
    } else
    /// If the series is contraindicated
    if (isContraindicated || seriesStatus == SeriesStatus.contraindicated) {
      shouldRecieveAnotherDose = false;
      seriesStatus = SeriesStatus.contraindicated;
      forecastReason = ForecastReason.patientHasAContraindication;
    } else {
      /// does the patient have at least one target dose status of
      /// 'Not Satisfied'
      final notSatisfied = evaluatedTargetDose.values.firstWhereOrNull(
        (element) => element == TargetDoseStatus.notSatisfied,
      );

      /// if no doses with a 'Not Satisfied' status were found
      if (notSatisfied == null) {
        /// check if there are any doses with a status of 'Satisfied'
        final satisfied = evaluatedTargetDose.values.firstWhereOrNull(
          (element) => element == TargetDoseStatus.satisfied,
        );

        /// If there are not, then this series is not recommended
        if (satisfied == null) {
          shouldRecieveAnotherDose = false;
          seriesStatus = SeriesStatus.notRecommended;
          forecastReason = ForecastReason
              .notRecommendedAtThisTimeDueToPastImmunizationHistory;
        }
        ///If there are, then this is considered a completed series
        /// — unless the current target dose is a recurring dose that was
        /// already satisfied. Chapter 6 step 5a: satisfying a recurring target
        /// dose inserts "a new target dose identical to the current target
        /// dose" after it, so the collection is not exhausted and the series
        /// is not complete; the next occurrence is still owed (e.g. the
        /// decennial Td booster, the yearly influenza dose).
        else {
          final currentSeriesDose =
              targetDose < (series.seriesDose?.length ?? 0)
              ? series.seriesDose![targetDose]
              : null;
          if (currentSeriesDose?.recurringDose == Binary.yes &&
              evaluatedTargetDose[targetDose] == TargetDoseStatus.satisfied) {
            _computeCandidateEarliestDate();
            // Complete for THIS season: the recurring dose is satisfied and
            // the next one falls after the current season's end. The series
            // stays Not Complete, because another dose is owed; the reason
            // says which kind of Not Complete it is, so "had this year's flu
            // shot" stops reading as an open gap.
            //
            // Deliberate deviation, see ForecastReason.completeForTheSeason.
            final seasonEnd = VaxDate.fromNullableString(
              currentSeriesDose?.seasonalRecommendation?.endDate,
              true,
            );
            if (assessmentDate <= seasonEnd &&
                candidateEarliestDate != null &&
                candidateEarliestDate! > seasonEnd) {
              forecastReason = ForecastReason.completeForTheSeason;
            }
          } else {
            shouldRecieveAnotherDose = false;
            seriesStatus = SeriesStatus.complete;
            // Complete, but a seasonal series is only ever complete for its
            // season: the adult influenza series returns Complete after one
            // dose, and a consumer cannot tell that from complete for good.
            // Deliberate deviation, see ForecastReason.completeForTheSeason.
            // currentSeriesDose is null once the collection is exhausted,
            // which is the ordinary way a series completes, so fall back to
            // the last dose to ask whether this series is seasonal at all.
            final seasonalSource =
                currentSeriesDose ?? series.seriesDose?.lastOrNull;
            forecastReason =
                seasonalSource?.seasonalRecommendation?.endDate != null
                ? ForecastReason.completeForTheSeason
                : ForecastReason.patientSeriesIsComplete;
            seriesGroupCompletion[targetDisease]?[seriesGroupKey] = true;
            final completedOn = lastCompleted?.dateGiven;
            if (completedOn != null) {
              seriesGroupCompletionDate[targetDisease]?[seriesGroupKey] =
                  completedOn;
            }
          }
        }
      }
      /// If the patient DOES have at least one does that is 'Not Satisfied'
      else {
        final seriesDose = series.seriesDose?[targetDose];
        final seasonalRecommendationEndDate = VaxDate.fromNullableString(
          seriesDose?.seasonalRecommendation?.endDate,
          true,
        );

        /// If the assessment date is after seasonal recommendation end date
        if (assessmentDate > seasonalRecommendationEndDate) {
          shouldRecieveAnotherDose = false;
          seriesStatus = SeriesStatus.notRecommended;
          forecastReason = ForecastReason.pastSeasonalRecommendationEndDate;
        } else {
          _computeCandidateEarliestDate();
        }
      }
    }
  }

  void generateForecast() {
    final seriesDose = series.seriesDose?[targetDose];
    if (seriesDose != null) {
      final age = seriesDose.age?.firstWhereOrNull(
        (element) =>
            VaxDate.fromNullableString(element.effectiveDate) <=
                assessmentDate &&
            assessmentDate <=
                VaxDate.fromNullableString(element.cessationDate, true),
      );
      minimumAgeDate = dob.changeNullable(age?.minAge);
      earliestRecommendedAgeDate = dob.changeNullable(age?.earliestRecAge);
      latestRecommendedAgeDate = dob.changeNullable(age?.latestRecAge);
      maximumAgeDate = dob.changeNullable(age?.maxAge);

      // Only intervals in force at the assessment date.
      final filteredIntervals = _filterIntervals(
        seriesDose.preferableInterval,
        assessmentDate,
      );

      // CALCDTINT-1: each interval resolves its own reference dose, and the
      // interval runs from that dose's date administered — never from dob.
      final earliestRecIntDates = <VaxDate>[];
      final latestRecIntDates = <VaxDate>[];
      for (final interval in filteredIntervals) {
        final refDate = _getReferenceDateForForecast(interval);
        if (refDate != null) {
          final earliest = refDate.changeNullable(interval.earliestRecInt);
          if (earliest != null) earliestRecIntDates.add(earliest);
          final latest = refDate.changeNullable(interval.latestRecInt);
          if (latest != null) latestRecIntDates.add(latest);
        }
      }
      earliestRecIntDates.sort();
      latestRecIntDates.sort((a, b) => b.compareTo(a));
      // FORECASTDT-2: "the latest of all earliest recommended interval dates"
      // when there is no earliest recommended age date. FORECASTDT-3 takes the
      // latest of the latest recommended interval dates, minus one day.
      earliestRecommendedIntervalDate = earliestRecIntDates.isEmpty
          ? null
          : earliestRecIntDates.last;
      latestRecommendedIntervalDate = latestRecIntDates.isEmpty
          ? null
          : latestRecIntDates.first;
      // TODO(Dokotela): Latest Conflict End Interval Date
      seasonalRecommendationStartDate = VaxDate.fromNullableString(
        seriesDose.seasonalRecommendation?.startDate,
      );
      final earliestDate = candidateEarliestDate;
      final unadjustedRecommendedDate =
          earliestRecommendedAgeDate ??
          earliestRecommendedIntervalDate ??
          earliestDate;
      final unadjustedPastDueDate =
          latestRecommendedAgeDate?.change('-1 day') ??
          latestRecommendedIntervalDate?.change('-1 day');
      latestDate = maximumAgeDate?.change('-1 day');
      adjustedRecommendedDate =
          earliestDate == null && unadjustedRecommendedDate == null
          ? null
          : earliestDate == null
          ? unadjustedRecommendedDate
          : unadjustedRecommendedDate == null
          ? earliestDate
          : earliestDate > unadjustedRecommendedDate
          ? earliestDate
          : unadjustedRecommendedDate;
      adjustedPastDueDate =
          earliestDate == null && unadjustedPastDueDate == null
          ? null
          : earliestDate == null
          ? unadjustedPastDueDate
          : unadjustedPastDueDate == null
          ? earliestDate
          : earliestDate > unadjustedPastDueDate
          ? earliestDate
          : unadjustedPastDueDate;
      // TODO(Dokotela): add the administrative guidance below.
      // • Administrative guidance pertaining to any indication for which there
      //   is an active patient observation for the patient.
      // • Administrative guidance pertaining to any contraindication for which
      //   there is an active patient observation for the patient.
      administrativeGuidance += series.seriesAdminGuidance?.join('\n') ?? '';

      _recommendVaccines();
    }
  }

  /// FORECASTRECVAC-1: the vaccines this series' forecast recommends. All of:
  /// a preferable vaccine of the target dose; forecast vaccine type 'Y' (Table
  /// 7-12 reads an empty flag as 'N'); no vaccine contraindication involving
  /// its type; and the earliest or the adjusted recommended date inside its
  /// begin and end age. Until 2027-01-01 this list was worked out and dropped,
  /// and the forecast named every flagged vaccine, a contraindicated one too.
  ///
  /// Run again after a rule of ours moves the dates; a series put on hold
  /// (no dates) keeps the vaccines of the dates it had.
  void _recommendVaccines() {
    bool inAge(VaxDate? date, Vaccine v) =>
        date != null &&
        date >= dob.changeNullable(v.beginAge, false)! &&
        date < dob.changeNullable(v.endAge, true)!;
    recommendedVaccines = [
      for (final v
          in series.seriesDose
                  ?.elementAtOrNull(targetDose)
                  ?.preferableVaccine ??
              const <Vaccine>[])
        if (v.forecastVaccineType == 'Y' &&
            !contraindicatedCvxCodes.contains('${v.cvxAsInt}') &&
            (inAge(candidateEarliestDate, v) ||
                inAge(adjustedRecommendedDate, v)))
          v,
    ];
  }

  /// The vaccines this series' forecast recommends ([_recommendVaccines]).
  List<Vaccine> recommendedVaccines = const <Vaccine>[];

  VaxDate? latestDate;
  String targetDisease;
  int targetDose = 0;
  Series series;
  List<VaxDose> doses = <VaxDose>[];
  List<VaxDose> allPatientDoses = <VaxDose>[];
  VaxObservations observations = VaxObservations();
  String seriesGroupKey = 'none';
  Map<String, Map<String, bool>> seriesGroupCompletion =
      <String, Map<String, bool>>{};
  Map<String, Map<String, VaxDate>> seriesGroupCompletionDate =
      <String, Map<String, VaxDate>>{};

  /// When each series group became complete — the date of the dose that
  /// satisfied its last target dose. A "Completed Series" conditional skip is
  /// a question about a moment in time, not about the end state: see
  /// [skipByCompletedSeries].
  List<VaxDose> evaluatedDoses = <VaxDose>[];
  Map<int, TargetDoseStatus> evaluatedTargetDose = <int, TargetDoseStatus>{};
  VaxDate assessmentDate;
  VaxDate dob;
  bool isContraindicated = false;

  /// CVX codes this series removed because a vaccine contraindication
  /// applied to the patient at the assessment date. Emitted as
  /// `ImmunizationRecommendation.recommendation.contraindicatedVaccineCode`.
  List<String> contraindicatedCvxCodes = <String>[];
  SeriesStatus seriesStatus = SeriesStatus.notComplete;
  bool shouldRecieveAnotherDose = true;
  ForecastReason? forecastReason;
  VaxDate? candidateEarliestDate;
  String administrativeGuidance = '';
  VaxDate? earliestRecommendedAgeDate;
  VaxDate? minimumAgeDate;
  VaxDate? latestRecommendedAgeDate;
  VaxDate? maximumAgeDate;
  VaxDate? earliestRecommendedIntervalDate;
  VaxDate? latestRecommendedIntervalDate;
  VaxDate? seasonalRecommendationStartDate;
  VaxDate? adjustedPastDueDate;
  VaxDate? adjustedRecommendedDate;
  int score = 0;
}

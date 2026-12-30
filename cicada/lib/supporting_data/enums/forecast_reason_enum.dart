enum ForecastReason {
  patientHasEvidenceOfImmunity,

  patientHasAContraindication,

  notRecommendedAtThisTimeDueToPastImmunizationHistory,

  patientSeriesIsComplete,

  pastSeasonalRecommendationEndDate,

  patientHasExceededTheMaximumAge,

  patientIsUnableToFinishTheSeriesPriorToTheMaximumAge,

  /// The series carries a minimum age to start and the patient has not
  /// reached it, so this series cannot be begun yet.
  patientHasNotReachedTheMinimumAgeToStart,

  /// The patient has had every dose this season asks for, and the next one
  /// falls in a later season.
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi. The logic spec has no such reason: its
  /// only seasonal reason is 'Past seasonal recommendation end date'. The
  /// series is genuinely Not Complete, because a further dose is owed, so the
  /// status is unchanged and this reason says which kind of Not Complete it
  /// is.
  ///
  /// Added because "Not Complete, due `<next season>`" and "Not Complete, due
  /// now" are the same output to an alert or a quality measure, so a patient
  /// who has had this year's influenza dose reads as a gap for the rest of the
  /// season. ACIP defines influenza and RSV recommendations by season
  /// (MMWR Recomm Rep 2022;71(1):1-28; MMWR 2025;74(32):500-507), and
  /// OpenEvidence adjudicated this as the one addition with clear clinical
  /// payoff, 2026-09-01.
  ///
  /// It is emitted as the ImmDS code `seasonalComplete`, "The patient is
  /// complete for the season", so consumers get a standard code rather than
  /// one of ours.
  completeForTheSeason,

  /// ACIP recommends this series by shared clinical decision-making rather
  /// than routinely.
  ///
  /// Read from CDC's own marking: the series NAME carries "shared clinical
  /// decision making". Six series are named that way — four MenB and two
  /// COVID-19 — and for those the whole series is SCDM.
  ///
  /// 🛑 NOT set from the guidance prose. Seventeen further series mention SCDM
  /// in `seriesAdminGuidance` while being routine for most of their range: HPV
  /// says SCDM applies at 27-45 years, and pneumococcal scopes it by age and
  /// condition too. Coding those as SCDM outright would be wrong for the
  /// patients they are routine for, and the engine has no scoped SCDM
  /// attribute to read. That prose already reaches the caller in
  /// `recommendation.description`.
  ///
  /// Emitted with a cicada code: neither CDSi nor the ImmDS ForecastReason
  /// code system has a concept for it. ICE calls it
  /// CLINICAL_PATIENT_DISCRETION.
  sharedClinicalDecisionMaking,

  /// The patient is pregnant and the series counts from the onset of
  /// pregnancy (CDSi observation 170), but nothing in the chart dates the
  /// pregnancy. The series is indicated and not due: no dates are forecast.
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi, OpenEvidence 2026-12-24
  /// (oe_answers/v2-followup-2026-12-24.md 1g, "Show as indicated, timing
  /// unknown, not due"; engine-pregnancy-dating-recall-2026-12-24.md 1c).
  /// Without it CALCDTINT-9 had no date and the Tdap series fell due at
  /// birth.
  pregnancyTimingUnknown,

  /// The maternal RSV vaccine window, through 36 weeks 6 days, has passed.
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi, OpenEvidence 2026-12-24
  /// (engine-pregnancy-dating-recall-2026-12-24.md 1b): "From 37 weeks 0
  /// days show 'window closed; plan infant RSV antibody', never 'overdue'."
  pregnancyWindowClosed,

  /// HIV infection is recorded with no immune status (CDSi 154, 155, 026),
  /// so MMR and varicella are needed but on hold until CD4 is confirmed: no
  /// dates, and ImmDS forecast status `conditional` ("The patient may be
  /// recommended for vaccination depending on other attributes",
  /// hl7.fhir.us.immds#1.0.0 CodeSystem-ForecastStatus.json, read
  /// 2026-12-28, verbatim).
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi, OpenEvidence 2026-12-28
  /// (therapy-wait-hiv-mmr-2026-12-28.md): "No CD4 result ... Needed, on
  /// hold: confirm CD4".
  cd4ResultNeeded,

  /// A hematopoietic stem cell transplant is recorded (CDSi 004) with no
  /// transplant date (171), and nothing in the chart shows the transplant
  /// was at least the series' minimum interval ago: the post-transplant Hib
  /// series is needed, with no dates, ImmDS forecast status `conditional`.
  ///
  /// 🛑 DELIBERATE DEVIATION FROM CDSi (CALCDTINT-9, Table 6-17),
  /// OpenEvidence 2026-12-29 (undated-transplant-hib-2026-12-29.md): "Code
  /// recorded less than 6 months ago, or its date is unknown: give no firm
  /// due date. Show 'Transplant date needed; dose 1 is due now if the
  /// transplant was at least 6 months ago.'"
  transplantDateNeeded;

  /// Needed, but on hold until something is confirmed: no dates, and ImmDS
  /// forecast status `conditional`.
  bool get isOnHold => this == cd4ResultNeeded || this == transplantDateNeeded;

  static ForecastReason? fromString(String? string) {
    switch (string) {
      case 'Patient has evidence of immunity':
        return ForecastReason.patientHasEvidenceOfImmunity;
      case 'Patient has a contraindication':
        return ForecastReason.patientHasAContraindication;
      case 'Not recommended at this time due to past immunization history':
        return ForecastReason
            .notRecommendedAtThisTimeDueToPastImmunizationHistory;
      case 'Patient series is complete':
        return ForecastReason.patientSeriesIsComplete;
      case 'Past seasonal recommendation end date':
        return ForecastReason.pastSeasonalRecommendationEndDate;
      case 'Patient has exceeded the maximum age':
        return ForecastReason.patientHasExceededTheMaximumAge;
      case 'Patient is unable to finish the series prior to the maximum age':
        return ForecastReason
            .patientIsUnableToFinishTheSeriesPriorToTheMaximumAge;
      case 'Patient has not reached the minimum age to start':
        return ForecastReason.patientHasNotReachedTheMinimumAgeToStart;
      case 'Patient is complete for the season':
        return ForecastReason.completeForTheSeason;
      case 'Recommended by shared clinical decision-making':
        return ForecastReason.sharedClinicalDecisionMaking;
      case 'Indicated in pregnancy; timing unknown':
        return ForecastReason.pregnancyTimingUnknown;
      case 'Window closed; plan infant RSV antibody':
        return ForecastReason.pregnancyWindowClosed;
      case 'Needed, on hold until CD4 is confirmed':
        return ForecastReason.cd4ResultNeeded;
      case 'Needed, on hold until the transplant date is entered':
        return ForecastReason.transplantDateNeeded;
      default:
        return null;
    }
  }

  static ForecastReason? fromJson(Object? json) =>
      json is String ? fromString(json) : null;

  @override
  String toString() {
    switch (this) {
      case patientHasEvidenceOfImmunity:
        return 'Patient has evidence of immunity';
      case patientHasAContraindication:
        return 'Patient has a contraindication';
      case notRecommendedAtThisTimeDueToPastImmunizationHistory:
        return 'Not recommended at this time due to past immunization history';
      case patientSeriesIsComplete:
        return 'Patient series is complete';
      case pastSeasonalRecommendationEndDate:
        return 'Past seasonal recommendation end date';
      case patientHasExceededTheMaximumAge:
        return 'Patient has exceeded the maximum age';
      case patientIsUnableToFinishTheSeriesPriorToTheMaximumAge:
        return 'Patient is unable to finish the series prior to the maximum '
            'age';
      case patientHasNotReachedTheMinimumAgeToStart:
        return 'Patient has not reached the minimum age to start';
      case completeForTheSeason:
        return 'Patient is complete for the season';
      case sharedClinicalDecisionMaking:
        return 'Recommended by shared clinical decision-making';
      case pregnancyTimingUnknown:
        return 'Indicated in pregnancy; timing unknown';
      case pregnancyWindowClosed:
        return 'Window closed; plan infant RSV antibody';
      case cd4ResultNeeded:
        return 'Needed, on hold until CD4 is confirmed';
      case transplantDateNeeded:
        return 'Needed, on hold until the transplant date is entered';
    }
  }

  String toJson() => toString();
}

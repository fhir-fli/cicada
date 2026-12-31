import 'package:cicada/cicada.dart';

class VaxAntigen {
  new _({
    required this.targetDisease,
    required this.vaccineGroupName,
    required this.groups,
    required this.dob,
    required this.observations,
    required this.groupContraindications,
    required this.vaccineContraindications,
    required this.assessmentDate,
  });

  factory fromSeries({
    required List<Series> series,
    required List<GroupContraindication> groupContraindications,
    required List<VaccineContraindication> vaccineContraindications,
    required VaxPatient patient,
  }) {
    final groups = <String, VaxGroup>{};
    relevantSeries(patient, series).forEach((element) {
      final nextGroup = element.selectSeries?.seriesGroup ?? 'none';
      if (!groups.keys.contains(nextGroup)) {
        groups[nextGroup] = VaxGroup(
          targetDisease: series.first.targetDisease!,
          vaccineGroup: nextGroup,
          vaccineGroupName:
              series.first.vaccineGroup ?? series.first.targetDisease!,
          series: <VaxSeries>[],
          assessmentDate: patient.assessmentDate,
          dob: patient.birthdate,
        );
      }
      groups[nextGroup]!.newSeries(element);
    });

    return VaxAntigen._(
      targetDisease: series.first.targetDisease!,
      vaccineGroupName:
          series.first.vaccineGroup ?? series.first.targetDisease!,
      groups: groups,
      dob: patient.birthdate,
      observations: patient.observations,
      groupContraindications: groupContraindications,
      vaccineContraindications: vaccineContraindications,
      assessmentDate: patient.assessmentDate,
    );
  }

  void newDose(VaxDose dose) {
    for (final key in groups.keys) {
      groups[key]!.newDose(dose);
    }
  }

  void evaluate() {
    for (final key in groups.keys) {
      groups[key]!.evaluate();
    }
  }

  void forecast() {
    /// We do these slightly out of order because they don't impact each other
    /// and it lets me pass the immunity and contraindication during the
    /// forecast
    immunity();
    contraindicated();
    if (!contraindication) {
      for (final key in groups.keys) {
        groups[key]!.forecast(evidenceOfImmunity, vaccineContraindications);
      }
      _holdForCd4();
    } else {
      // Section 7.2: "The patient series status will be contraindicated for
      // each relevant patient series." Selection (8.1 to 8.7) still runs on
      // them (SELECTB-24), so each series group has its prioritized series.
      // Until 2026-12-30 it did not, and the first series of each group stood
      // in: a 2-month-old's pneumococcal dose was judged by an age-50 series
      // (CDC case 2016-UC-0014).
      for (final key in groups.keys) {
        for (final s in groups[key]!.series) {
          // Table 7-10: "No. The patient should not receive another dose.
          // Patient Series Status is 'Contraindicated'. Forecast reason is
          // 'Patient has a contraindication'." Until 2026-12-30 only the
          // status was set here, so the forecast had no reason and still
          // named the antigen as needing a dose.
          s
            ..seriesStatus = SeriesStatus.contraindicated
            ..shouldRecieveAnotherDose = false
            ..forecastReason = ForecastReason.patientHasAContraindication;
        }
        groups[key]!.selectPrioritizedSeries();
      }
    }
  }

  /// 🛑 DELIBERATE DEVIATION FROM CDSi (OpenEvidence 2026-12-28,
  /// [hivCd4Unconfirmed]): with HIV recorded and no immune status, a series
  /// that still needs a dose stays needed with no dates, reason
  /// [ForecastReason.cd4ResultNeeded]: the ruling's row is "Needed, on hold:
  /// confirm CD4". An immune patient or a complete series is left alone.
  void _holdForCd4() {
    if (evidenceOfImmunity ||
        !hivHeldAntigens.contains(targetDisease) ||
        !hivCd4Unconfirmed(observations.observation)) {
      return;
    }
    for (final group in groups.values) {
      for (final s in group.series) {
        if (s.seriesStatus != SeriesStatus.notComplete) continue;
        s
          ..candidateEarliestDate = null
          ..adjustedRecommendedDate = null
          ..adjustedPastDueDate = null
          ..latestDate = null
          ..forecastReason = ForecastReason.cd4ResultNeeded;
      }
    }
  }

  /// Table 7-5: does the antigen contraindication apply to the patient? The
  /// observation itself was matched in an earlier step; what is tested here is
  /// the contraindication's begin/end age window against the assessment date.
  void contraindicated() {
    /// Check each of the contraindications (we already ensured they apply
    /// to the patient in a previous step)
    for (final contraindication in groupContraindications) {
      /// If the dates are appropriate to apply to a patient, we note that
      /// this dose is contraindicated, and stop checking
      if (dob.changeNullable(contraindication.beginAge, false)! <=
              assessmentDate &&
          assessmentDate < dob.changeNullable(contraindication.endAge, true)!) {
        this.contraindication = true;
        break;
      }
    }
  }

  /// Table 7-3: does the patient have evidence of immunity? Either a listed
  /// clinical-history observation, or a birth date before the antigen's
  /// immunity birth date with none of that rule's exclusion observations.
  void immunity() {
    final obsInts = observations.codesAsInt;
    final ag = activeAntigenMap[targetDisease];

    /// We check to see if the patient has any listed conditions that could
    /// make them immune
    final index = ag?.immunity?.clinicalHistory?.indexWhere((element) {
      final code = element.guidelineCode == null
          ? null
          : int.tryParse(element.guidelineCode!);
      if (code == null) {
        return false;
      } else {
        return obsInts?.contains(code) ?? false;
      }
    });

    /// If they do, mark it
    if (index != null && index != -1) {
      evidenceOfImmunity = true;
    } else {
      /// Otherwise, we check and see if their birthdate affords them immunity
      final immunityBirthdate = ag?.immunity?.dateOfBirth?.immunityBirthDate;
      if (dob <
          (immunityBirthdate == null
              ? VaxDate.min()
              : VaxDate.fromNullableString(
                  ag!.immunity!.dateOfBirth!.immunityBirthDate,
                  true,
                ))) {
        /// If it does, then we have to check and see if they have
        /// any exclusion criteria
        /// A Pregnant (007) exclusion holds only while the pregnancy lasts on
        /// the assessment date (OpenEvidence 2026-12-19, [pregnancyPeriods]).
        final index = ag?.immunity?.dateOfBirth?.exclusion?.indexWhere((
          element,
        ) {
          final code = element.exclusionCode == null
              ? null
              : int.tryParse(element.exclusionCode!);
          if (code == null) {
            return false;
          } else if (element.exclusionCode == pregnantObservation) {
            return observations.observation?.any(
                  (o) =>
                      o.observationCode == pregnantObservation &&
                      o.isCurrentOn(assessmentDate),
                ) ??
                false;
          } else {
            return obsInts?.contains(code) ?? false;
          }
        });

        /// If we couldn't find an exclusion criteria
        if (index == null || index == -1) {
          /// Then the one last thing we have to look for is the patient's
          /// country
          // TODO(Dokotela): check on birth countries
          /// Until I include birth countries, we're going to assume that it's
          /// true
          evidenceOfImmunity = true;
        }
      }
    }
  }

  String targetDisease;
  String vaccineGroupName;
  Map<String, VaxGroup> groups;
  VaxDate dob;
  VaxObservations observations;
  bool evidenceOfImmunity = false;
  List<GroupContraindication> groupContraindications;
  List<VaccineContraindication> vaccineContraindications;
  VaxDate assessmentDate;
  bool contraindication = false;
}

import 'package:cicada/cicada.dart';
import 'package:collection/collection.dart';

class VaxGroup {
  new({
    required this.targetDisease,
    required this.vaccineGroup,
    required this.vaccineGroupName,
    required this.series,
    required this.assessmentDate,
    required this.dob,
  });

  void newSeries(Series newSeries) => series.add(
    VaxSeries(
      targetDisease: targetDisease,
      series: newSeries,
      assessmentDate: assessmentDate,
      dob: dob,
    ),
  );

  void newDose(VaxDose dose) {
    for (final singleSeries in series) {
      singleSeries.doses.add(dose.copyWith());
    }
  }

  void evaluate() {
    for (final singleSeries in series) {
      singleSeries.evaluate();
    }
  }

  /// SELECTB-24: a relevant patient series is a *candidate scorable* patient
  /// series when its forecast is not 'Contraindicated' — or when it is, and
  /// every other series in the same series group is contraindicated too. That
  /// second branch is the fallback below: a group in which everything is
  /// contraindicated still has to produce a best patient series.
  List<VaxSeries> getRelevantSeries(List<VaxSeries> series) {
    final relevantSeries = series
        .where(
          (element) => element.seriesStatus != SeriesStatus.contraindicated,
        )
        .toList();
    return relevantSeries.isEmpty ? series.toList() : relevantSeries;
  }

  /// SELECTSCORE-2 (section 8.1, Pre-Filter Patient Series). The comment
  /// blocks below are that rule's own bullets, in its order: risk series at
  /// the highest priority in the group, standard series with a valid dose
  /// before the maximum age to start, standard series where the group has no
  /// valid doses and no default series, and complete Evaluation Only series.
  List<VaxSeries> getScorableSeries(List<VaxSeries> relevantSeries) {
    final scorableSeries = <VaxSeries>{};

    /// All the following are true for the relevant patient series:
    /// o The relevant patient series tracks an antigen series with a series
    ///   type of 'Risk.'
    /// o The series priority of the antigen series tracked by the relevant
    ///   patient series is the same as or greater than the series priority of
    ///   any relevant patient series that tracks an antigen series that
    ///   belongs to the same series group as the relevant patient series.
    /// o It is a candidate scorable patient series.
    final riskSeries = relevantSeries
        .where((element) => element.series.seriesType == SeriesType.risk)
        .toList();
    if (riskSeries.isNotEmpty) {
      riskSeries.sortByCompare(
        (element) => element.series.selectSeries?.seriesPriority,
        (a, b) => (a?.index ?? 5).compareTo(b?.index ?? 5),
      );
      riskSeries.retainWhere(
        (element) =>
            element.series.selectSeries?.seriesPriority ==
            riskSeries.first.series.selectSeries?.seriesPriority,
      );
      scorableSeries.addAll(riskSeries);
    }

    /// All the following are true for the relevant patient series:
    /// o The relevant patient series tracks an antigen series with a series
    ///   type of 'Standard.'
    final standardSeries = relevantSeries
        .where((element) => element.series.seriesType == SeriesType.standard)
        .toList();
    if (standardSeries.isNotEmpty) {
      /// o The relevant patient series includes a target dose evaluating at
      ///   least one vaccine dose administered with an evaluation status of
      ///   'Valid'.
      /// o The earliest vaccine dose administered with an evaluation status of
      ///   'Valid' associated with the relevant patient series has a date
      ///   administered before the maximum age to start date.
      /// o It is a candidate scorable patient series.
      final validDosesSeries = standardSeries
          .where(
            (element) => element.evaluatedDoses.any(
              (dose) => dose.evalStatus == EvalStatus.valid,
            ),
          )
          .toList();
      if (validDosesSeries.isNotEmpty) {
        validDosesSeries.retainWhere(
          (series) =>
              series.evaluatedDoses
                  .firstWhere((dose) => dose.evalStatus == EvalStatus.valid)
                  .dateGiven <
              dob.changeNullable(
                series.series.selectSeries?.maxAgeToStart,
                true,
              )!,
        );
        scorableSeries.addAll(validDosesSeries);
      }
      // When no valid-dose series survive (either none had valid doses,
      // or all were filtered out by maxAgeToStart), apply zero-dose logic.
      if (validDosesSeries.isEmpty) {
        /// o The number of valid doses is 0 for each relevant patient series
        ///   in the series group.
        /// o There is no default patient series for the series group.
        /// o It is a candidate scorable patient series.
        final defaultSeries = standardSeries
            .where(
              (element) =>
                  element.series.selectSeries?.defaultSeries == Binary.yes,
            )
            .toList();
        if (defaultSeries.isEmpty) {
          scorableSeries.addAll(standardSeries);
        }
      }
    }

    /// o The relevant patient series tracks an antigen series with a series
    ///   type of 'Evaluation Only'
    /// o The relevant patient series is a complete patient series.
    final competedEvaluationOnlySeries = relevantSeries.where(
      (element) =>
          element.series.seriesType == SeriesType.evaluationOnly &&
          element.seriesStatus == SeriesStatus.complete,
    );
    scorableSeries.addAll(competedEvaluationOnlySeries);
    return scorableSeries.toList();
  }

  /// Section 8.2 / Table 8-3: is there a single prioritized patient series in
  /// this series group?
  VaxSeries? getPrioritizedSeries(
    List<VaxSeries> scorableSeries,
    List<VaxSeries> series,
  ) {
    if (scorableSeries.isEmpty) {
      final defaultSeries = series
          .where(
            (element) =>
                element.series.selectSeries?.defaultSeries == Binary.yes,
          )
          .toList();
      if (defaultSeries.isNotEmpty) {
        return defaultSeries.first;
      }
    } else if (scorableSeries.length == 1) {
      return scorableSeries.first;
    } else {
      final completeSeries = scorableSeries
          .where((element) => element.seriesStatus == SeriesStatus.complete)
          .toList();
      if (completeSeries.length == 1) {
        return completeSeries.first;
      } else if (completeSeries.isEmpty) {
        final inProcessSeries = scorableSeries.where(
          (element) =>
              element.evaluatedTargetDose.values.contains(
                TargetDoseStatus.satisfied,
              ) &&
              element.seriesStatus == SeriesStatus.notComplete,
        );
        if (inProcessSeries.length == 1) {
          return inProcessSeries.first;
        } else if (inProcessSeries.isEmpty) {
          // Table 8-3, fifth rule: more than one scorable series, one
          // default, none complete, none in-process: "The default patient
          // series is the prioritized patient series for the series group."
          // The table counts the default patient series "in the series
          // group", and SELECTB-7 defines one on a relevant patient series,
          // not a scorable one, as the first rule above reads it. Until
          // 2026-12-30 this rule looked among scorable series only, so a
          // child who had started Hib and aged out, whose default series
          // was not scorable, got no prioritized series here (and the
          // vaccine group forecast had lent the group its first series).
          // The rule is read the same way whatever the series' status: a
          // Contraindicated series is not in-process (SELECTB-16), so a
          // contraindicated group that has a default is answered from it.
          // Against this reading: Table 8-1 describes section 8.2 as
          // choosing among scorable patient series. Asked of CDC in
          // CDC-REPORT.md finding 17 (not sent).
          final defaultSeries = series
              .where(
                (element) =>
                    element.series.selectSeries?.defaultSeries == Binary.yes,
              )
              .toList();
          if (defaultSeries.isNotEmpty) {
            return defaultSeries.first;
          }
        }
      }
    }
    return null;
  }

  /// Section 8.4, Complete Patient Series: score the complete scorable series
  /// in a group against each other to find the prioritized one.
  List<VaxSeries> scoreCompleteSeries(List<VaxSeries> completeSeries) {
    /// Find what is the maximum number of valid doses in a series
    /// While we're at it, count how many series have that many doses
    var maxNumberOfValidDoses = 0;
    var numberOfSeriesWithMaxValidDoses = 0;
    for (final series in completeSeries) {
      final numberOfValidDosesForSeries = series.evaluatedDoses
          .where((element) => element.evalStatus == EvalStatus.valid)
          .length;
      if (numberOfValidDosesForSeries > maxNumberOfValidDoses) {
        maxNumberOfValidDoses = numberOfValidDosesForSeries;
        numberOfSeriesWithMaxValidDoses = 1;
      } else if (numberOfValidDosesForSeries == maxNumberOfValidDoses) {
        numberOfSeriesWithMaxValidDoses++;
      }
    }

    for (final series in completeSeries) {
      final validDoses = series.evaluatedDoses.where(
        (element) => element.evalStatus == EvalStatus.valid,
      );

      /// If this series is a series with the maximum number of valid doses
      if (validDoses.length == maxNumberOfValidDoses) {
        /// If there is only one series that has that many valid doses
        /// it gets a score of 1
        if (numberOfSeriesWithMaxValidDoses == 1) {
          series.score = 1;
        }

        /// else - it means there is more than 1 series with that many valid
        /// doses, and the score is 0, which is the default score so we don't
        /// have to do anything
      } else {
        /// Otherwise, it means that the series has fewer than the most valid
        /// doses, and therefore gets a score of -1
        series.score = -1;
      }
    }
    return completeSeries;
  }

  /// Section 8.5, In-Process Patient Series.
  List<VaxSeries> scoreInProcessSeries(List<VaxSeries> inProcessSeries) {
    /// Find what is the maximum number of valid doses in a series
    /// While we're at it, count how many series have that many doses
    var numberOfProductSeriesWithAllValidDoses = 0;
    var numberOfCompletableSeries = 0;
    var maxNumberOfValidDoses = 0;
    var numberOfSeriesWithMaxValidDoses = 0;
    var minNumDosesToCompleteASeries = 99;
    var numberOfSeriesClosestToCompletion = 0;
    var earliestFinishDate = VaxDate.max();
    var numberOfSeriesWithEarliestFinishDate = 0;

    for (final series in inProcessSeries) {
      final numberOfValidDosesForSeries = series.evaluatedDoses
          .where((element) => element.evalStatus == EvalStatus.valid)
          .length;

      /// A scorable patient series is a product patient series and has all
      /// valid doses.
      /// A patient series must be considered a product patient series if the
      /// product path flag is 'Y' for the select patient series.
      /// "All valid doses" means every dose evaluated in the series (valid
      /// or notValid) received a Valid status. We check against doses (all
      /// administered doses distributed to the series), not evaluatedDoses
      /// (which only contains valid doses by construction).
      final totalEvaluatedDoses = series.doses
          .where(
            (d) =>
                d.evalStatus == EvalStatus.valid ||
                d.evalStatus == EvalStatus.notValid,
          )
          .length;
      if (series.series.selectSeries?.productPath == Binary.yes &&
          totalEvaluatedDoses > 0 &&
          numberOfValidDosesForSeries == totalEvaluatedDoses) {
        numberOfProductSeriesWithAllValidDoses++;
      }

      /// The forecast finish date for a scorable patient series must be
      /// calculated as the earliest date of the patient series forecast made
      /// from the scorable patient series plus the latest minimum interval from
      /// the remaining target dose(s).
      var forecastFinishDate = series.candidateEarliestDate;
      if (forecastFinishDate != null) {
        for (
          var i = series.targetDose;
          i < (series.series.seriesDose?.length ?? 0);
          i++
        ) {
          forecastFinishDate = forecastFinishDate!.change(
            series.series.seriesDose?[i].allowableInterval?.minInt ?? '0 days',
          );
        }

        /// A patient series must be considered completable if the forecast
        /// finish date is less than the maximum age date of the last target
        /// dose.
        final maxAgeDateLastTargetDose = series.series.maxAgeDate(dob);

        if (forecastFinishDate! < maxAgeDateLastTargetDose) {
          numberOfCompletableSeries++;

          /// A scorable patient series can finish earliest.
          /// A patient series can finish earliest if the patient series is
          /// completable and the forecast finish date is on or before the
          /// forecast finish date in all other completable patient series.
          if (forecastFinishDate < earliestFinishDate) {
            earliestFinishDate = forecastFinishDate;
            numberOfSeriesWithEarliestFinishDate = 1;
          } else if (forecastFinishDate == earliestFinishDate) {
            numberOfSeriesWithEarliestFinishDate++;
          }
        }
      }

      /// A scorable patient series has the most valid doses.
      if (numberOfValidDosesForSeries > maxNumberOfValidDoses) {
        maxNumberOfValidDoses = numberOfValidDosesForSeries;
        numberOfSeriesWithMaxValidDoses = 1;
      } else if (numberOfValidDosesForSeries == maxNumberOfValidDoses) {
        numberOfSeriesWithMaxValidDoses++;
      }

      /// A scorable patient series is closest to completion.
      /// A patient series must be the considered the closest to completion if
      /// the number of not satisfied target doses is less than the number of
      /// not satisfied target doses in all other patient series.
      final minDosesForSeriesToComplete =
          (series.series.seriesDose?.length ?? 99) - series.targetDose - 1;
      if (minDosesForSeriesToComplete < minNumDosesToCompleteASeries) {
        minNumDosesToCompleteASeries = minDosesForSeriesToComplete;
        numberOfSeriesClosestToCompletion = 1;
      } else if (minDosesForSeriesToComplete == minNumDosesToCompleteASeries) {
        numberOfSeriesClosestToCompletion++;
      }
    }

    for (final series in inProcessSeries) {
      final numberOfValidDosesForSeries = series.evaluatedDoses
          .where((element) => element.evalStatus == EvalStatus.valid)
          .length;

      /// A scorable patient series is a product patient series and has all
      /// valid doses.
      final totalEvalDoses = series.doses
          .where(
            (d) =>
                d.evalStatus == EvalStatus.valid ||
                d.evalStatus == EvalStatus.notValid,
          )
          .length;
      if (series.series.selectSeries?.productPath == Binary.yes &&
          totalEvalDoses > 0 &&
          numberOfValidDosesForSeries == totalEvalDoses) {
        if (numberOfProductSeriesWithAllValidDoses == 1) {
          series.score += 2;
        }
      } else {
        series.score -= 2;
      }

      var forecastFinishDate = series.candidateEarliestDate;
      if (forecastFinishDate != null) {
        for (
          var i = series.targetDose;
          i < (series.series.seriesDose?.length ?? 0);
          i++
        ) {
          forecastFinishDate = forecastFinishDate!.change(
            series.series.seriesDose?[i].allowableInterval?.minInt ?? '0 days',
          );
        }
        final maxAgeDateLastTargetDose = series.series.maxAgeDate(dob);

        /// A scorable patient series is completable.
        if (forecastFinishDate! < maxAgeDateLastTargetDose) {
          if (numberOfCompletableSeries == 1) {
            series.score += 3;
          }
        } else {
          series.score -= 3;
        }

        /// A scorable patient series can finish earliest.
        if (forecastFinishDate == earliestFinishDate) {
          if (numberOfSeriesWithEarliestFinishDate == 1) {
            series.score += 1;
          }
        } else {
          series.score -= 1;
        }
      }

      // SELECTB-19 and SELECTB-5 count doses and need no forecast date.
      // Until 2026-12-30 they sat inside the date test above, so a series
      // with no forecast date (Contraindicated; no other reaches scoring
      // in CDC's data)
      // was scored on the product path alone, and a patient with three
      // valid Japanese Encephalitis doses in one series was answered from
      // another that read the second dose not valid.
      /// A scorable patient series has the most valid doses.
      if (numberOfValidDosesForSeries == maxNumberOfValidDoses) {
        if (numberOfSeriesWithMaxValidDoses == 1) {
          series.score += 2;
        }
      } else {
        series.score -= 2;
      }

      /// A scorable patient series is closest to completion.
      final missingDoses =
          (series.series.seriesDose?.length ?? 99) - series.targetDose - 1;
      if (missingDoses == minNumDosesToCompleteASeries) {
        if (numberOfSeriesClosestToCompletion == 1) {
          series.score += 2;
        }
      } else {
        series.score -= 2;
      }
    }

    return inProcessSeries;
  }

  /// Section 8.6, No Valid Doses.
  List<VaxSeries> scoreZeroValidDosesSeries(
    List<VaxSeries> zeroValidDosesSeries,
  ) {
    var earliestStartDate = VaxDate.max();
    var numberOfSeriesWithEarliestStartDate = 0;
    var numberOfCompletableSeries = 0;
    var numberOfProductSeries = 0;
    for (final series in zeroValidDosesSeries) {
      /// A scorable patient series can start earliest.
      /// A patient series must be considered start earliest if the start date
      /// is before the start date for all other patient series with a start
      /// date.
      if (series.series.seriesDose?.first.seasonalRecommendation?.startDate !=
          null) {
        final startDate = VaxDate.fromJson(
          series.series.seriesDose!.first.seasonalRecommendation!.startDate!,
        );
        if (startDate < earliestStartDate) {
          earliestStartDate = startDate;
          numberOfSeriesWithEarliestStartDate = 1;
        } else if (startDate == earliestStartDate) {
          numberOfSeriesWithEarliestStartDate++;
        }
      }

      /// A scorable patient series is completable.
      var forecastFinishDate = series.candidateEarliestDate;
      if (forecastFinishDate != null) {
        for (
          var i = series.targetDose;
          i < (series.series.seriesDose?.length ?? 0);
          i++
        ) {
          forecastFinishDate = forecastFinishDate!.change(
            series.series.seriesDose?[i].allowableInterval?.minInt ?? '0 days',
          );
        }
        final maxAgeDateLastTargetDose = series.series.maxAgeDate(dob);

        /// A scorable patient series is completable.
        /// A patient series must be considered completable if the forecast
        /// finish date is less than the maximum age date of the last target
        /// dose.
        if (forecastFinishDate! < maxAgeDateLastTargetDose) {
          numberOfCompletableSeries++;
        }
      }

      /// A patient series must be considered a product patient series if the
      /// product path flag is 'Y' for the select patient series.
      if (series.series.selectSeries?.productPath == Binary.yes) {
        numberOfProductSeries++;
      }
    }

    for (final series in zeroValidDosesSeries) {
      /// A scorable patient series can start earliest.
      /// A patient series must be considered start earliest if the start date
      /// is before the start date for all other patient series with a start
      /// date.
      if (series.series.seriesDose?.first.seasonalRecommendation?.startDate !=
          null) {
        final startDate = VaxDate.fromJson(
          series.series.seriesDose!.first.seasonalRecommendation!.startDate!,
        );
        if (startDate == earliestStartDate) {
          if (numberOfSeriesWithEarliestStartDate == 1) {
            series.score += 1;
          }
        } else {
          series.score -= 1;
        }
      } else {
        series.score -= 1;
      }

      /// A scorable patient series is completable.
      var forecastFinishDate = series.candidateEarliestDate;
      if (forecastFinishDate != null) {
        for (
          var i = series.targetDose;
          i < (series.series.seriesDose?.length ?? 0);
          i++
        ) {
          forecastFinishDate = forecastFinishDate!.change(
            series.series.seriesDose?[i].allowableInterval?.minInt ?? '0 days',
          );
        }
        final maxAgeDateLastTargetDose = series.series.maxAgeDate(dob);

        /// A scorable patient series is completable.
        /// A patient series must be considered completable if the forecast
        /// finish date is less than the maximum age date of the last target
        /// dose.
        if (forecastFinishDate! < maxAgeDateLastTargetDose) {
          if (numberOfCompletableSeries == 1) {
            series.score += 1;
          }
        } else {
          series.score -= 1;
        }
      }

      /// A patient series must be considered a product patient series if the
      /// product path flag is 'Y' for the select patient series.
      if (series.series.selectSeries?.productPath == Binary.yes) {
        if (numberOfProductSeries == 1) {
          series.score -= 1;
        }
      } else {
        series.score += 1;
      }
    }

    return zeroValidDosesSeries;
  }

  void forecast(
    bool evidenceOfImmunity,
    List<VaccineContraindication> vaccineContraindications,
  ) {
    this.evidenceOfImmunity = evidenceOfImmunity;
    for (final element in series) {
      element.forecast(vaccineContraindications, evidenceOfImmunity);
    }

    selectPrioritizedSeries();
  }

  /// Sections 8.1 to 8.7 (Logic Specification v4.6): pre-filter, then find
  /// the series group's prioritized patient series, by Table 8-3 or by
  /// scoring. Run for every series group, an antigen-contraindicated one
  /// included: SELECTB-24 keeps a contraindicated series a candidate when
  /// every series of its group is contraindicated.
  void selectPrioritizedSeries() {
    final relevantSeries = getRelevantSeries(series);
    final scorableSeries = getScorableSeries(relevantSeries);
    final tempPrioritizedSeries = getPrioritizedSeries(scorableSeries, series);
    if (tempPrioritizedSeries != null) {
      prioritizedSeries.add(tempPrioritizedSeries);
    } else {
      classifyScorableSeries(scorableSeries);
      determineBestSeries();
    }
  }

  /// Section 8.3: classify scorable patient series — complete, in process, or
  /// zero valid doses — before scoring within each class.
  void classifyScorableSeries(List<VaxSeries> scorableSeries) {
    final completeScorableSeries = scorableSeries
        .where((element) => element.seriesStatus == SeriesStatus.complete)
        .toList();
    final scoredSeries = <VaxSeries>[];
    if (completeScorableSeries.length == 1) {
      scoredSeries.add(completeScorableSeries.first);
    } else if (completeScorableSeries.length >= 2) {
      scoredSeries.addAll(scoreCompleteSeries(completeScorableSeries));
    } else {
      // SELECTB-16: in-process is a satisfied target dose and a patient
      // series status of 'Not Complete'.
      //
      // KNOWN DEVIATION: a 'Contraindicated' series with a satisfied target
      // dose is classed as in-process too. SELECTB-24 keeps such a series a
      // candidate when its whole group is contraindicated, but SELECTB-6,
      // SELECTB-16 and section 8.6 (zero valid doses) then give it no class,
      // so sections 8.3 to 8.7 as written select no prioritized series and
      // the vaccine group gets no forecast, where CDC's own test cases expect
      // 'Contraindicated' (2016-UC-0179, 2016-UC-0180, 2016-UC-0203). It is
      // scored by the in-process rules; having no forecast dates, the
      // completable and can-finish-earliest conditions of Table 8-9 award
      // it nothing, and the other three are scored. This is
      // reached only by a group with no default series (Table 8-3's fifth
      // rule takes the others first). Until
      // 2026-12-30 the first series listed in the group stood in instead.
      // CDC-REPORT.md finding 17.
      final inProcessSeries = scorableSeries
          .where(
            (element) =>
                element.evaluatedTargetDose.values.contains(
                  TargetDoseStatus.satisfied,
                ) &&
                (element.seriesStatus == SeriesStatus.notComplete ||
                    element.seriesStatus == SeriesStatus.contraindicated),
          )
          .toList();
      if (inProcessSeries.length == 1) {
        scoredSeries.add(inProcessSeries.first);
      } else if (inProcessSeries.length >= 2) {
        scoredSeries.addAll(scoreInProcessSeries(inProcessSeries));
      } else {
        // KNOWN DEVIATION from Table 8-5, third rule ("Is the number of
        // valid doses = 0 for all scorable patient series in the series
        // group?"; SELECTB-21 counts satisfied target doses): only series
        // still on their first target dose are scored, so a series whose
        // first doses were skipped is left out. By the letter
        // "Meningococcal ACWY risk 2-23 month" (priority A, no indication
        // end age, no maximum age to start, no series preference, doses 1
        // to 3 skipped from 7 months) is scored for every risk patient of
        // any age, ties "Meningococcal ACWY risk 2-dose series" with no
        // preference to break the tie (SELECTBEST-2), and by section 8.1
        // keeps the priority B 1-dose series out. Measured 2026-12-30: the
        // letter moves 4,262 of 42,193 synthetic runs onto the infant
        // series (12 weeks between doses where the 2-dose series has 8) and
        // makes CDC rows 2016-UC-0114, -0123, -0128 and -0129 differ.
        // Asked of CDC (CDC-REPORT.md finding 20) and of OpenEvidence; not
        // changed until answered. cicada_generator/results/
        // meningococcal_risk_letter.patch and .tsv.
        scoredSeries.addAll(
          scoreZeroValidDosesSeries(
            scorableSeries.where((element) => element.targetDose == 0).toList(),
          ),
        );
      }
    }

    if (scoredSeries.isNotEmpty) {
      prioritizedScoredSeries(scoredSeries);
    }
  }

  /// Section 8.7, Select Prioritized Patient Series.
  void prioritizedScoredSeries(List<VaxSeries> scoredSeries) {
    var highestScore = -99;
    for (final series in scoredSeries) {
      if (series.score > highestScore) {
        highestScore = series.score;
      }
    }
    scoredSeries.retainWhere((element) => element.score == highestScore);
    if (scoredSeries.length != 1) {
      // SELECTBEST-2: among series tied for the highest score, "the
      // scorable patient series with the best ranked series preference".
      // Until 2026-12-30 this compared Series Priority, which section 8.1
      // has already used, and Series Preference was read nowhere, so a tie
      // went to whichever series CDC's file lists first. CDC does not list
      // series in preference order (Hib group 1 runs 1, 3, 4, 5, 2). Series
      // with the same preference, or none, stay in the data's order.
      int rank(VaxSeries series) {
        final preference = series.series.selectSeries?.seriesPreference;
        return preference == null || preference == SeriesPreference.none
            ? 99
            : preference.index;
      }

      final best = scoredSeries.map(rank).reduce((a, b) => a < b ? a : b);
      scoredSeries.retainWhere((element) => rank(element) == best);
      prioritizedSeries.addAll(scoredSeries);
    } else {
      prioritizedSeries.add(scoredSeries.first);
    }
  }

  /// Section 8.8, Determine Best Patient Series.
  void determineBestSeries() {
    if (prioritizedSeries.length == 1) {
      if (prioritizedSeries.first.seriesStatus == SeriesStatus.complete) {
        bestSeries = prioritizedSeries.first;
      } else if (prioritizedSeries.first.series.seriesType !=
          SeriesType.evaluationOnly) {
        if (prioritizedSeries.first.series.seriesType == SeriesType.risk) {
          bestSeries = prioritizedSeries.first;
        }
      }
    }
  }

  String targetDisease;
  String vaccineGroup;
  String vaccineGroupName;
  List<VaxSeries> series;
  VaxDate assessmentDate;
  VaxDate dob;
  bool evidenceOfImmunity = false;
  List<VaxSeries> prioritizedSeries = <VaxSeries>[];
  VaxSeries? bestSeries;
}

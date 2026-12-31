// Everything cicada adds to an $immds-forecast response beyond core FHIR and
// the US ImmDS IG.
//
// The engine works out more than those two resources have elements for: why it
// forecast what it did, which target dose each administered dose satisfied,
// which Chapter 6 sub-step failed, the component dates behind each forecast
// date, and per-series detail where a vaccine group blends several series.
// None of that has a home in core FHIR, so each travels as an extension here.
//
// Nothing below changes a dose's validity or a series' status.

// ---------------------------------------------------------------------------
// Forecast reason
// ---------------------------------------------------------------------------

CodeSystem: CicadaForecastReasonCS
Id: forecast-reason
Title: "Cicada Forecast Reason Code System"
Description: "Why the engine forecast what it did. The ImmDS ForecastReason code system covers four of these; the rest have no ImmDS concept, and the ImmDS binding on ImmunizationRecommendation.recommendation.forecastReason is example strength, so they travel as a second coding rather than being dropped."
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #series-complete "Patient series is complete" "Every target dose in the series is satisfied. Maps to ImmDS #complete."
* #not-recommended-history "Not recommended at this time due to past immunization history" "Maps to ImmDS #notRecommended."
* #exceeded-maximum-age "Patient has exceeded the maximum age" "Maps to ImmDS #maximumAge."
* #past-seasonal-end "Past seasonal recommendation end date" "Maps to ImmDS #seasonalPast."
* #complete-for-the-season "Patient is complete for the season" "The series is complete for the current season and a further dose falls in a later one. Maps to ImmDS #seasonalComplete. A deliberate deviation from CDSi, which has no such reason: ACIP defines influenza and RSV recommendations by season, and without this a patient who has had this year's dose is indistinguishable from one who never needs another."
* #evidence-of-immunity "Patient has evidence of immunity" "No ImmDS concept."
* #contraindication "Patient has a contraindication" "No ImmDS concept."
* #cannot-finish-before-maximum-age "Patient is unable to finish the series prior to the maximum age" "No ImmDS concept."
* #below-minimum-age-to-start "Patient has not reached the minimum age to start" "No ImmDS concept."
* #shared-clinical-decision-making "Recommended by shared clinical decision-making" "ACIP recommends this series by shared clinical decision-making rather than routinely, so it is not a care gap. Read from CDC's own marking in the series name, and for HPV from the 27-45 year band CDC states in its guidance. No CDSi or ImmDS concept; ICE calls it CLINICAL_PATIENT_DISCRETION."
* #pregnancy-timing-unknown "Indicated in pregnancy; timing unknown" "The patient is pregnant and the series counts from the onset of pregnancy (CDSi observation 170), but nothing in the chart dates the pregnancy. Indicated, not due; no dates are forecast. Enter a due date or gestational age."
* #pregnancy-window-closed "Window closed; plan infant RSV antibody" "The maternal RSV vaccine window, 32 weeks 0 days through 36 weeks 6 days of gestation, has passed or falls wholly outside CDC's maternal RSV season. Never shown as overdue (OpenEvidence 2026-12-24). Plan RSV monoclonal antibody for the infant."
* #cd4-result-needed "Needed, on hold until CD4 is confirmed" "HIV infection is recorded with no immune status, so MMR and varicella vaccine are needed but on hold until CD4 percentage and count are confirmed (OpenEvidence 2026-12-28). No dates; forecast status conditional. Not shown when the patient is immune or the series is complete."
* #transplant-date-needed "Needed, on hold until the transplant date is entered" "A hematopoietic stem cell transplant is recorded with no transplant date, and nothing in the record shows it was at least 6 months ago, so the post-transplant Hib series is needed but has no dates until the transplant date is entered (OpenEvidence 2026-12-29). No dates; forecast status conditional. A deliberate deviation from CDSi, which assumes 01/01/1900 for a missing interval date. No ImmDS concept."

ValueSet: CicadaForecastReasonVS
Id: forecast-reason-vs
Title: "Cicada Forecast Reason Value Set"
Description: "Forecast reasons the engine can report."
* ^experimental = false
* include codes from system CicadaForecastReasonCS

// ---------------------------------------------------------------------------
// Target dose status
// ---------------------------------------------------------------------------

CodeSystem: TargetDoseStatusCS
Id: target-dose-status
Title: "Target Dose Status Code System"
Description: "CDSi Table 3-2. The status of the target dose an administered dose was evaluated against. R4 ImmunizationEvaluation carries only doseNumber, derived from this, so a skipped target dose and a satisfied one are otherwise indistinguishable."
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #satisfied "Satisfied" "The target dose was satisfied by a vaccine dose administered."
* #not-satisfied "Not Satisfied" "The target dose was not satisfied."
* #skipped "Skipped" "The target dose was skipped, per a conditional skip in the series."

ValueSet: TargetDoseStatusVS
Id: target-dose-status-vs
Title: "Target Dose Status Value Set"
Description: "CDSi target dose statuses."
* ^experimental = false
* include codes from system TargetDoseStatusCS

Extension: TargetDoseStatus
Id: target-dose-status-ext
Title: "Target Dose Status"
Description: "The CDSi target dose status this administered dose produced."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationEvaluation"
* value[x] only CodeableConcept
* valueCodeableConcept from TargetDoseStatusVS (required)

// ---------------------------------------------------------------------------
// Data integrity
// ---------------------------------------------------------------------------

CodeSystem: DataIntegrityCS
Id: data-integrity
Title: "Cicada Data Integrity Code System"
Description: "Notes about dose records, reported in an OperationOutcome. They are statements about the data, never about the patient's immunity, which is why they are not evaluation statuses. Only a dose dated before birth is excluded from evaluation; the others are evaluated like any dose and only noted."
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #dose-before-birth "Dose dated before the date of birth" "The administration date precedes the patient's date of birth, so the dose was not given to this patient. Check the birth date, the administration date, and that the record belongs to this patient."
* #dose-after-assessment "Dose dated after the assessment date" "The administration date is after the assessment date. The dose is evaluated and counted like any other: CDSi evaluation anchors on the date administered, and the assessment date governs forecasting only. Noted because it usually means one of the two dates was entered wrongly."
* #duplicate-same-day "Two doses covering one antigen on one day" "Two administered doses covering the same antigen carry the same date. Matched on the antigen, not the product, so it catches a combination given alongside a component — Pediarix and Pentacel are different CVX codes that both carry diphtheria, tetanus, pertussis and polio. Both doses are still evaluated on their own merits; the engine cannot tell a record entered twice from a second injection."

ValueSet: DataIntegrityVS
Id: data-integrity-vs
Title: "Cicada Data Integrity Value Set"
Description: "Notes about dose records returned in the outcome parameter."
* ^experimental = false
* include codes from system DataIntegrityCS

// ---------------------------------------------------------------------------
// Clinical checks
// ---------------------------------------------------------------------------

CodeSystem: ClinicalCheckCS
Id: clinical-check
Title: "Cicada Clinical Check Code System"
Description: "Records a clinician should check, reported as warnings in the outcome parameter."
* ^experimental = false
* ^caseSensitive = true
* ^content = #complete
* #allergy-to-verify "Allergy record to verify" "An allergy record names a vaccine component or vaccine, but records no severe allergic reaction: no anaphylaxis or equivalent reaction, no severe reaction severity, no high criticality. CDC's 'Severe allergic reaction' contraindications need one (OpenEvidence 2026-12-13), so the engine treats the record as not met and lists it on each recommendation it would contraindicate. Check it before vaccinating."
* #recalled-dose-not-counted "Recalled dose not counted" "A dose known only from the patient's or parent's memory (immunization-origin recall, NIP001 04) of a vaccine other than influenza, COVID-19, PPSV23 or, from age 18, polio. Left out of evaluation and spacing (OpenEvidence 2026-12-24). Request the record."
* #recalled-dose-counted "Recalled dose counted; confirm" "A recalled influenza dose from an earlier season in a child under 9: it decides 1 versus 2 doses."
* #recalled-live-dose "Recalled live dose near a live vaccine" "A live vaccine reported from memory within 28 days, or a documented live dose that followed one by under 28 days. Not used for spacing; verify before giving a live vaccine."
* #confirm-gestational-age "Confirm gestational age" "The pregnancy is dated only by a third-trimester code, or a dating source puts today before, inside or after the RSV window differently from the top-ranked source for every week 0 its range allows (OpenEvidence 2026-12-25). Confirm gestational age before giving RSV vaccine; until then RSV is forecast only on the dates all sources agree on, or with no dates when none do."
* #pregnancy-timing-unknown "Pregnancy timing unknown" "Pregnant, with no due date or gestational age in the record: Tdap and RSV vaccine are indicated, timing unknown."
* #rsv-vaccine-in-pregnancy "RSV vaccine in pregnancy" "Recorded as pregnant, and the RSV dose forecast comes from another risk series (age 50 to 74 at increased risk), not from the pregnancy. If she is pregnant, only Abrysvo (CVX 305) may be given, and only at 32 weeks 0 days through 36 weeks 6 days (September through January in most of the continental United States); before 32 weeks it may raise the risk of preterm birth (Abrysvo label). Confirm the pregnancy and its dates first."
* #tdap-in-pregnancy "Tdap in pregnancy" "Tdap is recommended through 36 weeks 6 days of gestation and may still be given until delivery (OpenEvidence 2026-12-24)."
* #pregnancy-outcome-missing "Pregnancy outcome missing" "A dating source belongs to an earlier pregnancy (more than 6 weeks from the current one, and a due date entered before 14 weeks of the current pregnancy or an observation from before its conception) and no delivery or loss is recorded (OpenEvidence 2026-12-25). Confirm that pregnancy ended."
* #pregnancy-dates-disagree "Pregnancy dates disagree" "Two pregnancy dating sources disagree by more than 7 days after allowing for the Z3A range; a general dating alert, separate from the RSV note (OpenEvidence 2026-12-25)."
* #partial-doses-combined "Two partial doses combined" "Two partially administered doses of one product, manufacturer and route on one day, each below and together at least the full volume; counted as one dose (OpenEvidence 2026-12-24)."
* #partial-doses-to-review "Two partial doses to review" "Two partially administered doses on one day that do not meet every test for combining into one dose; neither is counted."
* #record-to-verify "Record to verify" "A record whose code is only a possible match for a CDSi observation (OpenEvidence 2026-12-22: thimerosal or an unnamed vaccine's components for 080, an unstable neurologic disorder for 076, hepatitis A or B disease for 018 or 019, disorder of brain after a pertussis-containing dose for 079), or an acute febrile illness (CDC VXC23) whose date has passed. Treated as not met and listed on each recommendation it bears on."
* #arthus-precaution "Arthus reaction: tetanus or diphtheria toxoid precaution" "An Arthus reaction after a tetanus- or diphtheria-toxoid dose (an allergy record, or CDC's VXC25): defer until 10 years after the last tetanus-toxoid-containing dose (OpenEvidence 2026-12-25 and 2026-12-22)."
* #arthus-carrier-verify "Arthus reaction after a toxoid-carrier conjugate" "An Arthus reaction after a conjugate vaccine with a tetanus- or diphtheria-toxoid carrier; whether ACIP's precaution applies is for the clinician (OpenEvidence 2026-12-25)."
* #rabies-immune-complex "Immune-complex reaction after rabies vaccine" "Avoid further pre-exposure or booster doses unless risk is high; never withhold post-exposure prophylaxis on this basis (OpenEvidence 2026-12-25)."
* #immune-complex-after-dose "Immune-complex reaction after a dose" "Not a contraindication; clinical review before the next dose (OpenEvidence 2026-12-25)."
* #covid-allergist-review "COVID-19 reaction: allergist review" "A reaction to a COVID-19 vaccine that is neither mRNA nor Novavax: not a contraindication to either; refer to an allergist (OpenEvidence 2026-12-26)."
* #influenza-type-precaution "Influenza vaccine type precaution" "After a severe allergic reaction to one influenza vaccine type, the types still allowed are given in a supervised setting (OpenEvidence 2026-12-26)."
* #gbs-tetanus-precaution "Guillain-Barre syndrome after a tetanus-toxoid dose" "Guillain-Barre syndrome within 6 weeks of a tetanus-toxoid-containing dose: a precaution for further doses (OpenEvidence 2026-12-22, B6)."
* #gbs-influenza-precaution "Guillain-Barre syndrome after an influenza dose" "Guillain-Barre syndrome within 6 weeks of an influenza dose: a precaution for further doses (OpenEvidence 2026-12-22, B6)."
* #acute-illness-precaution "Moderate or severe acute illness" "Recorded on the assessment date (CDC VXC23, VXC24): a precaution for every vaccine; defer until it improves (OpenEvidence 2026-12-22, A7, A8)."
* #mmr-thrombocytopenia-precaution "Thrombocytopenia: MMR precaution" "A history of thrombocytopenia or thrombocytopenic purpura: a precaution for MMR and MMRV vaccine, shown while a measles series owes a dose (OpenEvidence 2026-12-22, A22, A23)."
* #rabies-exposure "Rabies exposure: urgent" "A rabies exposure recorded within the last 10 days (CDC VXC7): assess for post-exposure prophylaxis today (OpenEvidence 2026-12-22, E1)."

ValueSet: ClinicalCheckVS
Id: clinical-check-vs
Title: "Cicada Clinical Check Value Set"
Description: "Clinical checks returned in the outcome parameter."
* ^experimental = false
* include codes from system ClinicalCheckCS

// ---------------------------------------------------------------------------
// Provenance of the answer
// ---------------------------------------------------------------------------

Extension: EngineVersion
Id: engine-version-ext
Title: "Engine and Supporting Data Version"
Description: "The engine build and the CDSi supporting-data release that produced this resource. A forecast is a function of both, so a stored response naming neither cannot be traced to what produced it. Parameters is not a DomainResource and carries no extension, so the stamp sits on each evaluation and on each recommendation."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationEvaluation"
* ^context[1].type = #element
* ^context[1].expression = "ImmunizationRecommendation.recommendation"
* extension contains
    engine 1..1 and
    supportingData 1..1
* extension[engine] ^short = "Engine name and version, e.g. cicada/0.0.1"
* extension[engine].value[x] only string
* extension[supportingData] ^short = "CDSi supporting-data release, e.g. CDSi 4.65-508"
* extension[supportingData].value[x] only string

// ---------------------------------------------------------------------------
// What the evaluation worked out beyond the coded reason
// ---------------------------------------------------------------------------

Extension: EvaluationDetail
Id: evaluation-detail-ext
Title: "Evaluation Sub-step Detail"
Description: "The CDSi Chapter 6 sub-step outcomes behind a dose's evaluation: which of age, interval, conflict and vaccine choice passed, and for those that failed, which rule failed. doseStatusReason carries ten ImmDS codes; the engine knows more than that."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationEvaluation"
* extension contains
    inadvertent 0..1 and
    validAgeReason 0..1 and
    preferredInterval 0..1 and
    preferredIntervalReason 0..1 and
    allowedInterval 0..1 and
    allowedIntervalReason 0..1 and
    conflict 0..1 and
    conflictReason 0..1 and
    preferredVaccine 0..1 and
    preferredVaccineReason 0..1 and
    allowedVaccine 0..1 and
    allowedVaccineReason 0..1
* extension[inadvertent].value[x] only boolean
* extension[validAgeReason].value[x] only string
* extension[preferredInterval].value[x] only boolean
* extension[preferredIntervalReason].value[x] only string
* extension[allowedInterval].value[x] only boolean
* extension[allowedIntervalReason].value[x] only string
* extension[conflict].value[x] only boolean
* extension[conflictReason].value[x] only string
* extension[preferredVaccine].value[x] only boolean
* extension[preferredVaccineReason].value[x] only string
* extension[allowedVaccine].value[x] only boolean
* extension[allowedVaccineReason].value[x] only string

// ---------------------------------------------------------------------------
// What the forecast was built from
// ---------------------------------------------------------------------------

Extension: SeriesGroup
Id: series-group-ext
Title: "Series Group"
Description: "The series group this forecast is scoped to, per CDSi FORECASTVG-1. recommendation.series names the series; core FHIR has nowhere for the group."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationRecommendation.recommendation"
* value[x] only string

Extension: AntigenNeedingDose
Id: antigen-needing-dose-ext
Title: "Antigen Needing a Dose"
Description: "An antigen within this vaccine group that needs the forecast dose. A multi-antigen group forecasts as one recommendation, so without this a caller cannot tell whether all of MMR is due or only the measles component. Repeats, one per antigen."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationRecommendation.recommendation"
* value[x] only string

Extension: DosesRemaining
Id: doses-remaining-ext
Title: "Doses Remaining"
Description: "How many doses remain in the series after the one being forecast, or 'Recurring' where the series ends in a recurring dose. seriesDoses and doseNumber allow a reader to subtract, but no arithmetic says the series never ends."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationRecommendation.recommendation"
* value[x] only string

Extension: SeriesDetail
Id: series-detail-ext
Title: "Contributing Series Detail"
Description: "One contributing series: its own status, its own four dates, and the component dates that produced them. A vaccine group forecast reports the aggregate over several series, so without this a group covered by more than one reports a single answer for all of them, and a due date arrives with no way to see whether age or interval produced it. Repeats, one per series."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationRecommendation.recommendation"
* extension contains
    seriesName 0..1 and
    seriesGroupName 0..1 and
    seriesType 0..1 and
    status 0..1 and
    targetDoseNumber 0..1 and
    earliestDate 0..1 and
    recommendedDate 0..1 and
    pastDueDate 0..1 and
    latestDate 0..1 and
    minimumAgeDate 0..1 and
    maximumAgeDate 0..1 and
    earliestRecommendedAgeDate 0..1 and
    latestRecommendedAgeDate 0..1 and
    earliestRecommendedIntervalDate 0..1 and
    latestRecommendedIntervalDate 0..1 and
    seasonalRecommendationStartDate 0..1
* extension[seriesName].value[x] only string
* extension[seriesGroupName].value[x] only string
* extension[seriesType].value[x] only string
* extension[status].value[x] only CodeableConcept
* extension[targetDoseNumber].value[x] only positiveInt
* extension[earliestDate].value[x] only dateTime
* extension[recommendedDate].value[x] only dateTime
* extension[pastDueDate].value[x] only dateTime
* extension[latestDate].value[x] only dateTime
* extension[minimumAgeDate].value[x] only dateTime
* extension[maximumAgeDate].value[x] only dateTime
* extension[earliestRecommendedAgeDate].value[x] only dateTime
* extension[latestRecommendedAgeDate].value[x] only dateTime
* extension[earliestRecommendedIntervalDate].value[x] only dateTime
* extension[latestRecommendedIntervalDate].value[x] only dateTime
* extension[seasonalRecommendationStartDate].value[x] only dateTime

Extension: VaccineRecommendationCategory
Id: vaccine-recommendation-category-ext
Title: "Vaccine Recommendation Category"
Description: "CDC's vaccine recommendation category for one Best Patient Series in this forecast: Routine, High-Risk, or SCDM (shared clinical decision making), determined per CDC's Vaccine Recommendation Category Determination (CDSi supporting data 4.65) once the forecast is known, for a series whose status is Not Complete. Carries the series name, the category, and CDC's material for it. One extension per contributing series that has a category."
* ^context[0].type = #element
* ^context[0].expression = "ImmunizationRecommendation.recommendation"
* extension contains
    series 1..1 and
    category 1..1 and
    material 0..*
* extension[series].value[x] only string
* extension[series] ^short = "The Best Patient Series the category is for"
* extension[category].value[x] only CodeableConcept
* extension[category].valueCodeableConcept from VaccineRecommendationCategoryVS (required)
* extension[category] ^short = "Routine, High-Risk, or SCDM"
* extension[material].value[x] only url
* extension[material] ^short = "CDC's additional material for this recommendation"

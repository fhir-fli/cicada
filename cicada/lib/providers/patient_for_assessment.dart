import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'patient_for_assessment.g.dart';

@riverpod
class PatientForAssessment extends _$PatientForAssessment {
  @override
  VaxPatient build(Parameters parameters) {
    final patient = patientFromParameters(parameters);
    if (patient == null) {
      throw Exception(
        'The parameters cannot be assessed: no Patient, a Patient with no '
        'birthDate, or a dose with no date administered or no id',
      );
    }
    return patient;
  }

  VaxPatient? patientFromParameters(Parameters parameters) {
    DateTime? assessmentDate;
    Patient? patient;
    VaxDate? birthdate;
    final immunizations = <Immunization>[];
    final conditions = <Condition>[];
    final allergies = <AllergyIntolerance>[];
    // Chart Observations, kept whole for their values: a due date or a
    // gestational age dates a pregnancy ([pregnancyDating]).
    final chartObservations = <Observation>[];
    final pastDoses = <VaxDose>[];
    final implausibleDoses = <ImplausibleDose>[];
    final dosesAfterAssessment = <VaxDose>[];
    final clinicalNotes = <ClinicalNote>[];
    // The code alone is not enough: `supportingPatientInformation` has to
    // reference the resource that carried it, so keep the reference with it.
    final otherResourceCodes =
        <
          ({
            CodeableConcept code,
            String? reference,
            Period? period,
            // The record gives a single date, not a period ([_isPoint]).
            bool point,
            Set<(String, String)> results,
            bool medication,
            // A completed Procedure: its date is when it was done.
            bool procedure,
          })
        >[];
    // Organizations sent with the request, so a manufacturer given as a
    // literal reference (`Organization/x`) can be resolved.
    final organizations = <String, Organization>{};
    // Procedures ordered or planned, not yet performed. See
    // [_plannedObservations].
    final plannedProcedures =
        <({CodeableConcept code, String? reference, Period? period})>[];

    parameters.parameter?.forEach((parameter) {
      if (parameter.name.valueString == 'assessmentDate' &&
          (parameter.valueDate?.valueDateTime != null)) {
        assessmentDate = parameter.valueDate!.valueDateTime;
      } else if (parameter.resource != null) {
        switch (parameter.resource) {
          case Patient _:
            {
              patient = parameter.resource as Patient?;
              birthdate = (patient?.birthDate?.valueDateTime != null)
                  ? VaxDate.fromFhir(patient!.birthDate!)
                  : null;
              break;
            }
          case Organization _:
            {
              final organization = parameter.resource! as Organization;
              final id = organization.id?.valueString;
              if (id != null) {
                organizations['Organization/$id'] = organization;
                organizations[id] = organization;
              }
              break;
            }
          case Condition _:
            {
              final condition = parameter.resource! as Condition;
              if (_isInvalidAssertion(condition.verificationStatus)) break;
              conditions.add(condition);
              break;
            }
          case AllergyIntolerance _:
            {
              final allergy = parameter.resource! as AllergyIntolerance;
              if (_isInvalidAssertion(allergy.verificationStatus)) break;
              allergies.add(allergy);
              break;
            }
          case Immunization _:
            {
              final immunization = parameter.resource! as Immunization;
              // Only a completed immunization is a dose administered.
              // Quoted from R4B StructureDefinition-Immunization.json, read
              // 2026-10-18: status is a modifier "because it is a status
              // element that contains statuses entered-in-error and not-done
              // which means that the resource should not be treated as
              // valid". Measured the same day: a not-done MMR counted as a
              // dose (test/invalid_status_test.dart).
              if (immunization.status.toString() != 'completed') break;
              immunizations.add(immunization);
              // An immune globulin given (CVX 13, 30, 34, 36, 154) is CDSi
              // observation 125-129, "IG administration", which blocks live
              // vaccines for CDC's waiting period ([waitingPeriods]). The
              // ConceptMap maps those CVX codes, but until 2026-12-28 an
              // Immunization never reached it: tetanus immune globulin on
              // 2026-01-10 left MMR unblocked on 2026-02-01 (measured). Read
              // as a medication record, so a CVX asserts no allergy
              // observation (OpenEvidence 2026-12-13: "A CVX alone never
              // meets an 'after previous dose of' condition").
              otherResourceCodes.add((
                code: immunization.vaccineCode,
                reference: immunization.id == null
                    ? null
                    : 'Immunization/${immunization.id}',
                period: _periodOf(immunization.occurrenceX),
                point: _isPoint(immunization.occurrenceX),
                medication: true,
                results: const <(String, String)>{},
                procedure: false,
              ));
              // Doses are built after the loop, not here. A dose needs the
              // birth date, and the Patient parameter is not guaranteed to
              // arrive before the Immunization ones; building inline dated
              // every earlier dose from 1900-01-01.
              break;
            }
          case Observation _:
            {
              final observation = parameter.resource! as Observation;
              chartObservations.add(observation);
              final code = _observationConcept(observation);
              // An Observation whose value is a date states that date: R4B
              // Observation.value[x] takes dateTime and Period
              // (hl7.fhir.r4b.core#4.3.0 StructureDefinition-Observation.json,
              // read 2026-12-29), and HL7's version 2 map writes an OBX-5 of
              // type DT there; a string that is a date is read too. Read for
              // the transplant date (171) only, the one observation that is
              // itself a date.
              // A value that is not a readable date, or a reason the value
              // is absent (even beside a date), states that the date is not
              // known: the record
              // then dates nothing, whenever it was made. Only a yes (true,
              // or "Y": version 2 senders answer an observation Y, HL7 table
              // 0136, and date it in OBX-14) leaves effective[x] standing; a
              // no, an unknown or any other code dates nothing.
              final stated =
                  _periodOf(observation.valueX) ??
                  _periodOf(
                    FhirDateTime.tryParse(observation.valueString?.valueString),
                  );
              final value = observation.valueX;
              final codings = value is CodeableConcept
                  ? (value.coding ?? const <Coding>[])
                  : const <Coding>[];
              // A yes, or the transplant date code itself (the code sent as
              // the answer to a question, which is not a statement about the
              // date), and nothing in the value that says anything else.
              // Codings of one concept are alternatives for the same
              // meaning (R4B CodeableConcept.coding), so every other coding,
              // and the text beside a yes, must visibly repeat it: carry the
              // display of the coding that says so (version 2 CE:
              // Y^Yes^HL70136^1^Yes^L). No list of codes that mean no or
              // unknown could be complete.
              bool isDateCode(Coding c) =>
                  c.code?.toString() == transplantDateObservation &&
                  cdsiObservationSystems.contains(c.system?.toString());
              bool affirms(Coding c) =>
                  isDateCode(c) ||
                  (c.code?.toString() == 'Y' &&
                      _yesNoSystems.contains(c.system?.toString()));
              // A blank display repeats nothing.
              final said = {
                for (final c in codings.where(affirms))
                  ?c.display?.valueString?.trim().toLowerCase(),
              }..remove('');
              bool repeats(String? s) =>
                  s != null && said.contains(s.trim().toLowerCase());
              final text = value is CodeableConcept
                  ? value.text?.valueString
                  : null;
              final yes =
                  (value is FhirBoolean && (value.valueBoolean ?? false)) ||
                  (codings.any(affirms) &&
                      codings.every(
                        (c) => affirms(c) || repeats(c.display?.valueString),
                      ) &&
                      // The date code alone is named by its text.
                      (text == null ||
                          text.trim().isEmpty ||
                          repeats(text) ||
                          codings.every(isDateCode)));
              if (code != null &&
                  ((!yes && observation.valueX != null) ||
                      observation.dataAbsentReason != null)) {
                _statedDates[code] = (
                  period: observation.dataAbsentReason != null
                      ? const Period()
                      : stated ?? const Period(),
                  point: observation.valueX is! Period,
                );
              }
              if (code != null) {
                _notFinal[code] = !const {
                  'final',
                  'amended',
                  'corrected',
                }.contains(observation.status.toString());
                otherResourceCodes.add((
                  code: code,
                  reference: observation.id == null
                      ? null
                      : 'Observation/${observation.id}',
                  period: _periodOf(observation.effectiveX),
                  point: _isPoint(observation.effectiveX),
                  // A laboratory row counts only with a positive result.
                  medication: false,
                  results: resultsOfObservation(observation),
                  procedure: false,
                ));
              }
              break;
            }
          case Procedure _:
            {
              final resource = parameter.resource! as Procedure;
              // Only a completed procedure has happened. R4B
              // CodeSystem-event-status.json, read 2026-10-18: preparation,
              // in-progress, on-hold, not-done and stopped have not concluded
              // ("stopped": terminated "prior to the full completion"), and
              // status is a modifier for entered-in-error
              // (StructureDefinition-Procedure.json).
              if (resource.status.toString() != 'completed') break;
              final code = resource.code;
              // An age needs the birth date, which may not have arrived yet.
              // Text is kept too: it is read as a date for a transplant
              // only, where a year is its last day; elsewhere a year read as
              // 1 January would start a waiting period too early.
              if (code != null &&
                  (resource.performedX is Age ||
                      resource.performedX is Range ||
                      resource.performedX is FhirString)) {
                _performedAges[code] = resource.performedX;
              }
              if (code != null) {
                otherResourceCodes.add((
                  code: code,
                  reference: resource.id == null
                      ? null
                      : 'Procedure/${resource.id}',
                  period: _periodOf(resource.performedX),
                  point: _isPoint(resource.performedX),
                  medication: false,
                  results: const <(String, String)>{},
                  procedure: true,
                ));
              }
              break;
            }
          case MedicationStatement _:
            {
              final resource = parameter.resource! as MedicationStatement;
              final code = resource.medicationCodeableConcept;
              if (code != null &&
                  !const {
                    'entered-in-error',
                    'not-taken',
                  }.contains(resource.status.toString())) {
                otherResourceCodes.add((
                  code: code,
                  reference: resource.id == null
                      ? null
                      : 'MedicationStatement/${resource.id}',
                  period: _periodOf(resource.effectiveX),
                  // R4 medication-statement-status (hl7.fhir.r4.core#4.0.1
                  // CodeSystem-medication-statement-status.json, read
                  // 2026-12-28, verbatim): active "The medication is still
                  // being taken." A single date on such a statement is not
                  // one dose.
                  point:
                      _isPoint(resource.effectiveX) &&
                      !const {
                        'active',
                        'intended',
                        'on-hold',
                      }.contains(resource.status.toString()),
                  medication: true,
                  results: const <(String, String)>{},
                  procedure: false,
                ));
              }
              break;
            }
          case MedicationRequest _:
            {
              final resource = parameter.resource! as MedicationRequest;
              final code = resource.medicationCodeableConcept;
              if (code != null) {
                otherResourceCodes.add((
                  code: code,
                  reference: resource.id == null
                      ? null
                      : 'MedicationRequest/${resource.id}',
                  period: null,
                  point: false,
                  medication: true,
                  results: const <(String, String)>{},
                  procedure: false,
                ));
              }
              break;
            }
          case MedicationAdministration _:
            {
              final resource = parameter.resource! as MedicationAdministration;
              final code = resource.medicationCodeableConcept;
              if (code != null) {
                otherResourceCodes.add((
                  code: code,
                  reference: resource.id == null
                      ? null
                      : 'MedicationAdministration/${resource.id}',
                  period: _periodOf(resource.effectiveX),
                  point: _isPoint(resource.effectiveX),
                  medication: true,
                  results: const <(String, String)>{},
                  procedure: false,
                ));
              }
              break;
            }
          case ServiceRequest _:
            {
              final request = parameter.resource! as ServiceRequest;
              final code = request.code;
              if (code != null && _isOpenRequest(request)) {
                plannedProcedures.add((
                  code: code,
                  reference: request.id == null
                      ? null
                      : 'ServiceRequest/${request.id}',
                  period: _periodOf(request.occurrenceX),
                ));
              }
              break;
            }
          default:
            break;
        }
      }
    });

    // Build the doses now that the birth date and assessment date are known.
    //
    // 🛑 DELIBERATE DEVIATION FROM CDSi, adjudicated by OpenEvidence
    // 2026-09-21 (CDSI-OE-ADJUDICATED.md section 17). A dose dated before
    // birth is withheld from evaluation and reported in an OperationOutcome.
    // The spec has no rule for it; its process alone would return Not Valid,
    // Too Young, whose remedy is to repeat a dose that was never given to this
    // patient on that date. No CDC case carries one (0 of 2,957 doses across
    // 1,401 cases, scanned 2026-09-21), so no conformance case depends on it.
    //
    // A dose dated after the assessment date IS evaluated. Evaluation anchors
    // on the date administered (Logic Spec v4.6 section 3.3, CONDSKIP-2); the
    // assessment date drives forecasting, and "current date" is only its
    // assumed value when empty (Tables 6-4, 7-9). CDC healthy cases 2026-0043,
    // -0050, -0052 and -0060 expect such doses Valid. It is noted, not dropped.
    // A dose the engine cannot evaluate is refused, not given a date.
    // CDSi Logic Spec v4.6 Table 3-4 and Table 6-2: Date Administered,
    // "Assumed Value if Empty" "-" (none); evaluation is anchored on it
    // (section 3.3). R4B allows Immunization.occurrence[x] to be a string,
    // and the engine used to put such a dose at 2999-01-01. A dose with no
    // id cannot be named: R4B ImmunizationEvaluation.immunizationEvent is
    // 1..1 and the response names each dose by id; the engine used to stop
    // on a null check (fhirant REVIEW-2026-10-17, phone run).
    for (final immunization in immunizations) {
      if (immunization.occurrenceDateTime?.valueDateTime == null) {
        ref
            .read(operationOutcomesProvider.notifier)
            .addError(
              'Immunization/${immunization.id} has no occurrenceDateTime; '
              'CDSi assumes no date administered',
            );
        return null;
      }
      if (immunization.id == null) {
        ref
            .read(operationOutcomesProvider.notifier)
            .addError(
              'An Immunization has no id; each evaluation names the dose '
              'it evaluates (ImmunizationEvaluation.immunizationEvent 1..1)',
            );
        return null;
      }
    }

    final effectiveDob = birthdate ?? VaxDate(1900, 1, 1);
    final effectiveAssessment = assessmentDate == null
        ? VaxDate.now()
        : VaxDate.fromDateTime(assessmentDate!);
    // A dose known only from memory counts only for influenza, COVID-19,
    // PPSV23 and adult polio; any other is left out before evaluation, "so it
    // cannot affect interval rules" and is absent from "vaccine conflict
    // evaluation" (OpenEvidence 2026-12-24, [recalledDoseCounts]).
    final ageYears = _ageInYears(effectiveDob, effectiveAssessment);
    final recalledOut = <(VaxDate, String?)>[];
    // Partial doses (RXA-20 PA): rotavirus and LAIV count; two on one day
    // may combine (OpenEvidence 2026-12-24, [combinePartialDoses]).
    final partials = <(Immunization, VaxDose)>[];
    for (final immunization in immunizations) {
      var dose = VaxDose.fromImmunization(
        immunization,
        effectiveDob,
        organizations: organizations,
      );
      if (isRecalledDose(immunization)) {
        final cvx = cvxFromImmunization(immunization);
        final countsFor = recalledDoseCounts(cvx, ageYears);
        if (countsFor.isEmpty) {
          clinicalNotes.addAll(
            recalledDoseNotes(
              immunization,
              dose.dateGiven,
              effectiveAssessment,
            ),
          );
          recalledOut.add((dose.dateGiven, cvx));
          continue;
        }
        if (countsFor.length < dose.antigens.length) {
          // Counted only for the accepted antigens; the rest are listed.
          dose = dose.copyWith(antigens: countsFor);
          clinicalNotes.add((
            code: 'recalled-dose-not-counted',
            text:
                'CVX $cvx on ${dose.dateGiven}: reported from memory, no '
                'written record; counted for ${countsFor.join(', ')} only. '
                'Request the record.',
            references: [
              if (immunization.id != null) 'Immunization/${immunization.id}',
            ],
            observations: const <String>[],
          ));
        }
        clinicalNotes.addAll(
          _countedRecallNotes(
            immunization,
            dose,
            effectiveAssessment,
            ageYears,
          ),
        );
      }
      // Only a dose sub-standard for being partial is cleared; one that is
      // also expired stays sub-standard (Table 6-3; expiry is read first).
      if (isPartialDose(immunization) &&
          dose.evalReason == EvalReason.partialDose) {
        if (partialDoseCounts(dose.cvx, dose.volume)) {
          dose
            ..evalStatus = null
            ..evalReason = null;
        } else {
          partials.add((immunization, dose));
        }
      }
      if (birthdate != null && dose.dateGiven < birthdate!) {
        implausibleDoses.add((
          dose: dose,
          reason: ImplausibleDoseReason.beforeBirth,
        ));
      } else {
        if (dose.dateGiven > effectiveAssessment) {
          dosesAfterAssessment.add(dose);
        }
        pastDoses.add(dose);
      }
    }
    final combined = <VaxDose>{};
    final droppedPartials = combinePartialDoses(
      partials,
      combined,
      clinicalNotes,
    );
    // By identity: a record sent twice carries one id twice.
    pastDoses.removeWhere((d) => droppedPartials.any((x) => identical(x, d)));
    for (final dose in pastDoses) {
      if (combined.any((x) => identical(x, dose))) {
        dose
          ..evalStatus = null
          ..evalReason = null;
      }
    }
    // Correction 2 (OpenEvidence 2026-12-24, question 2): "If a documented
    // live dose already followed the recalled one within 28 days, keep it
    // valid and flag it for review."
    for (final (recalled, cvx) in recalledOut) {
      if (!isLiveForSpacing(cvx)) continue;
      for (final dose in pastDoses) {
        if (isLiveForSpacing(dose.cvx) &&
            recalled < dose.dateGiven &&
            dose.dateGiven < recalled.change('28 days')) {
          clinicalNotes.add((
            code: 'recalled-live-dose',
            text:
                'CVX ${dose.cvx} on '
                '${dose.dateGiven} follows a live dose reported from memory '
                'on $recalled by under 28 days. Counted; review.',
            references: ['Immunization/${dose.doseId}'],
            observations: const <String>[],
          ));
        }
      }
    }

    if (patient == null) {
      ref
          .read(operationOutcomesProvider.notifier)
          .addError('No Patient was found in the parameters');
      return null;
    } else if (birthdate == null) {
      // CDSi Logic Spec v4.6 Tables 5-2, 6-14 and 7-2: Date of Birth,
      // "Assumed Value if Empty" "-" (none; Gender's is "Unknown"), and
      // CALCDTAGE-1..5 (Table 3-6) compute every age date from it. With no
      // date of birth there is nothing to evaluate or forecast from. The
      // engine used to substitute 1900-01-01, which no specification names,
      // and returned a full forecast (fhirant REVIEW-2026-10-17 finding 7).
      ref
          .read(operationOutcomesProvider.notifier)
          .addError(
            'The Patient has no birthDate; CDSi computes every age '
            'from the date of birth and assumes none',
          );
      return null;
    } else {
      return _createVaxPatient(
        patient!,
        assessmentDate,
        birthdate,
        conditions,
        immunizations,
        allergies,
        _byDate(pastDoses),
        otherResourceCodes,
        plannedProcedures,
        implausibleDoses,
        dosesAfterAssessment,
        chartObservations,
        clinicalNotes,
        recalledOut,
      );
    }
  }

  VaxPatient _createVaxPatient(
    Patient patient,
    DateTime? assessmentDate,
    VaxDate? birthdate,
    List<Condition> conditions,
    List<Immunization> immunizations,
    List<AllergyIntolerance> allergies,
    List<VaxDose> pastDoses,
    List<
      ({
        CodeableConcept code,
        String? reference,
        Period? period,
        bool point,
        Set<(String, String)> results,
        bool medication,
        bool procedure,
      })
    >
    otherResourceCodes,
    List<({CodeableConcept code, String? reference, Period? period})>
    plannedProcedures,
    List<ImplausibleDose> implausibleDoses,
    List<VaxDose> dosesAfterAssessment,
    List<Observation> chartObservations,
    List<ClinicalNote> clinicalNotes,
    List<(VaxDate, String?)> recalledOut,
  ) {
    final bd = birthdate ?? VaxDate(1900, 01, 01);
    // Which resource asserted each CDSi observation, so a risk-driven
    // recommendation can point at it via supportingPatientInformation.
    // A resource with no id cannot be referenced and is left out.
    final observationSources = <String, Set<SupportingResource>>{};
    // Allergy records that are candidates for an observation but carry no
    // severe reaction (OpenEvidence 2026-12-13): forecast as not met, and
    // reported so a clinician can check them.
    final observationsToVerify = <String, Set<SupportingResource>>{};
    final verifyReasons = <(String, SupportingResource), Set<VerifyReason>>{};
    final observations = <VaxObservation>[];
    final metAllergyCodes = <String>{};
    void apply(
      ObservationVerdict verdict,
      String? reference,
      CodeableConcept? code, {
      bool once = false,
    }) {
      final observationCode = verdict.observation.observationCode;
      if (observationCode == null) return;
      final display = _displayOf(code);
      final source = (reference: reference, display: display);
      final known = reference != null || display != null;
      switch (verdict.assertion) {
        case AllergyAssertion.met:
          // An observation is listed once however many allergies assert it.
          if (!once || metAllergyCodes.add(observationCode)) {
            observations.add(verdict.observation);
          }
          if (known) {
            (observationSources[observationCode] ??= <SupportingResource>{})
                .add(source);
          }
        case AllergyAssertion.verify:
          if (known) {
            (observationsToVerify[observationCode] ??= <SupportingResource>{})
                .add(source);
            if (verdict.reason != null) {
              (verifyReasons[(observationCode, source)] ??= <VerifyReason>{})
                  .add(verdict.reason!);
            }
          }
        case AllergyAssertion.notMet:
          break;
      }
    }

    // Conditions that carry an allergy record's note (CDC's VXC25 Arthus).
    final allergyNotesFromConditions =
        <SupportingResource, Map<AllergyNote, Set<String>>>{};
    // Observations from Condition resources, then AllergyIntolerance.
    // Procedures and Observations can record the delivery or loss that ends
    // a pregnancy ([endsPregnancy]).
    final otherRecords = [
      for (final r in otherResourceCodes) (code: r.code, period: r.period),
    ];
    final conditionVerdicts = conditionsObservationVerdicts(
      conditions,
      bd,
      otherRecords: otherRecords,
    );
    final assessedDay = assessmentDate == null
        ? VaxDate.now()
        : VaxDate.fromDateTime(assessmentDate);
    for (var i = 0; i < conditions.length; i++) {
      final condition = conditions[i];
      for (final v in conditionVerdicts[i]) {
        // CDC's VXC23 met 030 on its own date only; after it, the clinician
        // re-checks it (OpenEvidence 2026-12-22, R3: "a default expiry or a
        // re-verify flag"; countsOnItsDateOnly).
        final end = VaxDate.tryFhir(v.observation.period?.end);
        // A stated end (an abatement read by periodOfCondition, or version
        // 2's expiration date) is the sender's own: past it, the illness is
        // over, not to re-check. An abatement on an active Condition
        // (con-4 broken) is not read, so it re-checks.
        final lapsed =
            v.assertion == AllergyAssertion.met &&
            v.observation.observationCode == acuteIllnessObservation &&
            countsOnItsDateOnly(condition.code) &&
            periodOfCondition(condition, bd).end == null &&
            end != null &&
            end < assessedDay;
        apply(
          lapsed
              ? (
                  observation: v.observation,
                  assertion: AllergyAssertion.verify,
                  reason: VerifyReason.illnessRecheck,
                )
              : v,
          condition.id == null ? null : 'Condition/${condition.id}',
          condition.code,
        );
      }
    }
    clinicalNotes.addAll(
      _recordCodeNotes(conditions, bd, assessedDay, (source) {
        // An Arthus reaction recorded as a Condition (CDC's VXC25) takes the
        // allergy records' Arthus note and clock (OpenEvidence 2026-12-22,
        // A9: "defer until 10 years after the last tetanus-toxoid dose").
        (allergyNotesFromConditions[source] ??=
            <AllergyNote, Set<String>>{})[AllergyNote.arthusPrecaution] = {
          ...arthusCoveredObservations,
        };
      }),
    );
    final pregnancyEnds = pregnancyEndDates(
      conditions,
      bd,
      others: otherRecords,
    );
    // Not-met allergy records that still carry a note (OpenEvidence
    // 2026-12-25, [allergyRecordNote]), by record, note and observation.
    final allergyNotes = <SupportingResource, Map<AllergyNote, Set<String>>>{
      ...allergyNotesFromConditions,
    };
    for (final allergy in allergies) {
      // Guillain-Barre syndrome within 6 weeks of a tetanus-toxoid or
      // influenza dose (OpenEvidence 2026-12-22, B6).
      final gbs = gbsAfterDoseAntigensOf(allergy);
      if (gbs.isNotEmpty) {
        clinicalNotes.addAll(
          _gbsNotes(
            allergy,
            gbs,
            _displayOf(
              allergy.code ?? allergy.reaction?.firstOrNull?.substance,
            ),
          ),
        );
      }
      // Arthus after a toxoid-carrier conjugate: about the DTaP-group
      // vaccines, not the record's own observation, so it neither needs one
      // (MenQuadfi reaches none) nor yields to another record meeting it.
      if (arthusAfterToxoidCarrier(allergy)) {
        final source = (
          reference: allergy.id == null
              ? null
              : 'AllergyIntolerance/${allergy.id}',
          display: _displayOf(
            allergy.code ?? allergy.reaction?.firstOrNull?.substance,
          ),
        );
        (allergyNotes[source] ??=
                <AllergyNote, Set<String>>{})[AllergyNote.arthusCarrierVerify] =
            <String>{};
      }
      // A COVID-19 vaccine of another type: it reaches no observation.
      if (covidOtherTypeReaction(allergy)) {
        final source = (
          reference: allergy.id == null
              ? null
              : 'AllergyIntolerance/${allergy.id}',
          display: _displayOf(
            allergy.code ?? allergy.reaction?.firstOrNull?.substance,
          ),
        );
        (allergyNotes[source] ??=
                <AllergyNote, Set<String>>{})[AllergyNote.covidOtherType] =
            <String>{};
      }
    }
    for (final allergy in allergies) {
      for (final v in allergyObservationVerdicts(allergy)) {
        final observationCode = v.observation.observationCode;
        if (v.assertion == AllergyAssertion.notMet && observationCode != null) {
          final note = allergyRecordNote(allergy, observationCode);
          if (note != null) {
            final source = (
              reference: allergy.id == null
                  ? null
                  : 'AllergyIntolerance/${allergy.id}',
              display: _displayOf(
                allergy.code ?? allergy.reaction?.firstOrNull?.substance,
              ),
            );
            final byNote = allergyNotes[source] ??=
                <AllergyNote, Set<String>>{};
            (byNote[note] ??= <String>{}).add(observationCode);
          }
        }
        // B9 with a reaction date: encephalopathy within 7 days of a
        // pertussis-containing dose is 079 itself (OpenEvidence 2026-12-22,
        // "disorder of brain: yes; with no reaction date, 079 as possible,
        // verify"; CDSi 079 "within 7 days of administration of a previous
        // dose of Tdap, DTP, or DTaP").
        final dated =
            observationCode == '079' &&
            v.assertion == AllergyAssertion.verify &&
            v.reason == VerifyReason.possibleMatch &&
            _brainDisorderWithin7Days(allergy, pastDoses);
        apply(
          dated
              ? (
                  observation: v.observation,
                  assertion: AllergyAssertion.met,
                  reason: null,
                )
              : v,
          allergy.id == null ? null : 'AllergyIntolerance/${allergy.id}',
          allergy.code ?? allergy.reaction?.firstOrNull?.substance,
          once: true,
        );
      }
    }
    // Observations from Observation, Procedure, Medication* resources. Such
    // a record has no reaction or severity, so a severe-tier allergy
    // observation it reaches needs its code to be a severe reaction.
    for (final pair in otherResourceCodes) {
      for (final (part, obs) in [
        // The engine's own code and a chart code in one record are read each
        // by itself in WHO mode ([recordParts]).
        for (final part in recordParts(pair.code))
          for (final obs in observationsFromPart(
            part,
            whole: pair.code,
            results: pair.results,
            infant: madeBefore18Months(pair.period, bd),
          ))
            (part.concept, obs),
      ]) {
        // DELIBERATE DEVIATION (no CDSi rule covers chart codes): a
        // MedicationStatement, MedicationRequest or MedicationAdministration
        // names a product given or ordered, never a reaction to it, so it
        // asserts no allergy observation, not even "verify". OpenEvidence
        // 2026-12-13: a CVX alone never meets an "after previous dose of"
        // condition. Before 2026-12-26 a flu shot recorded as a
        // MedicationAdministration raised "allergy to verify" for 085.
        //
        // The same for a Procedure or Observation coded with a CVX: it is a
        // dose given, not a reaction (found 2026-12-27 by review: a DTaP
        // Procedure raised "allergy to verify" for 086-088, and with R2's
        // diphtheria rows for 117 on the pneumococcal recommendation too).
        // The engine's own code names the reaction, whatever vaccine code is
        // beside it.
        if ((pair.medication ||
                _namesVaccine(part) && !isDirectCdsiCode(part)) &&
            (severeAllergyObservations.contains(obs.observationCode) ||
                nonSevereAllergyObservations.contains(obs.observationCode))) {
          continue;
        }
        // What this record says about when a stem cell transplant was
        // ([TransplantWhen]); a Procedure dated by an age or an age range is
        // read as the days that age covers.
        final ages = _performedAges[pair.code];
        final performed = transplantWhen(
          pair.period ??
              switch (ages) {
                final Age a => periodOfAges(bd, low: a, high: a),
                final Range r => periodOfAges(bd, low: r.low, high: r.high),
                final FhirString s => _periodOf(
                  FhirDateTime.tryParse(s.valueString),
                ),
                _ => null,
              },
          bd,
          point: pair.point || ages is FhirString,
        );
        // A Pregnant observation from a record other than a Condition counts
        // at most 42 weeks from its date, or until a delivery or loss code
        // (OpenEvidence 2026-12-19, [pregnancyPeriods]).
        final period =
            obs.observationCode == pregnantObservation && pair.period != null
            ? pregnancyPeriods([
                (code: pair.code, period: pair.period!, recordedDate: null),
              ], pregnancyEnds).single
            // A dose taken on one day ends that day, so a waiting period
            // after the last dose runs from it ([waitingPeriods]).
            : pair.point &&
                  waitingPeriods[obs.observationCode]?.afterEnd != null
            ? Period(start: pair.period?.start, end: pair.period?.start)
            // What a transplant record says about when the transplant was
            // ([TransplantWhen]); a transplant date Observation's value is
            // read before the date the observation was made.
            : obs.observationCode == transplantDateObservation
            ? transplantDatePeriod(
                // A Procedure sent with the transplant date code is read
                // like any transplant Procedure (age, range and text too).
                pair.procedure
                    ? performed
                    : transplantWhen(
                        _statedDates[pair.code]?.period ?? pair.period,
                        bd,
                        point: _statedDates[pair.code]?.point ?? pair.point,
                      ),
              )
            : obs.observationCode == stemCellTransplantObservation
            ? recipientPeriod(performed)
            : pair.period;
        apply(
          (
            observation: obs.copyWith(
              period: period,
              endIgnored: obs.endIgnored && !(_notFinal[pair.code] ?? false),
            ),
            // A CDSi observation code sent directly is met as stated.
            assertion: isDirectCdsiCode(part)
                ? AllergyAssertion.met
                : codedRecordAssertion(part, obs.observationCode ?? ''),
            reason: isDirectCdsiCode(part)
                ? null
                : codedRecordDecision(part, obs.observationCode ?? '').reason,
          ),
          pair.reference,
          pair.code,
        );
        // A completed stem cell transplant Procedure with a date is the
        // transplant on that date: CDSi 171, "Date of hematopoietic stem
        // cell transplant" (schedule supporting data 4.66, read 2026-12-29).
        // R4B Procedure.performed[x] (hl7.fhir.r4b.core#4.3.0
        // StructureDefinition-Procedure.json, read 2026-12-29, verbatim):
        // "Estimated or actual date, date-time, period, or age when the
        // procedure was performed." CDSi lists no code for 171, so without
        // this no chart record dates a transplant, and two transplants read
        // as one first recorded on the earlier date ([undatedTransplant];
        // OpenEvidence 2026-12-29: its rule "holds only if ... there has
        // been no later transplant"). CALCDTINT-9 takes the most recent;
        // a later one known only as a latest day outranks an earlier dated
        // one ([observationEventDate]).
        // A procedure over more than one day says only that the transplant
        // was no later than its end ([TransplantWhen]).
        final transplantDate =
            pair.procedure &&
                obs.observationCode == stemCellTransplantObservation &&
                (performed.on ??
                        performed.noLaterThan ??
                        performed.noEarlierThan) !=
                    null &&
                currentForecastMode == ForecastMode.cdc
            ? (activeScheduleData.observations?.observation ??
                      const <VaxObservation>[])
                  .where((o) => o.observationCode == transplantDateObservation)
                  .firstOrNull
            : null;
        if (transplantDate != null) {
          apply(
            (
              observation: transplantDate.copyWith(
                period: transplantDatePeriod(performed),
              ),
              assertion: AllergyAssertion.met,
              reason: null,
            ),
            pair.reference,
            pair.code,
          );
        }
      }
    }

    // A record left to verify is not reported once another record met the
    // same observation: the observation holds either way.
    for (final code in observationsToVerify.keys.toList()) {
      if (observations.any((o) => o.observationCode == code)) {
        observationsToVerify.remove(code);
      }
    }

    final metCodes = {for (final o in observations) o.observationCode};
    final immuneComplexNotes = _allergyNoteTexts(
      allergyNotes,
      metCodes,
      // A dose reported from memory and left out of evaluation is still a
      // tetanus-toxoid exposure for the Arthus clock.
      [for (final d in pastDoses) (d.dateGiven, d.cvx), ...recalledOut],
      assessmentDate == null
          ? VaxDate.now()
          : VaxDate.fromDateTime(assessmentDate),
    );

    // Race from the Patient's US Core race extension (CDSi 245, see
    // raceOfPatient), asserted for the whole record: race has no period.
    final race = raceOfPatient(patient);
    observations.addAll(observationsFromCodeableConcept(race));

    void index(
      String? reference,
      CodeableConcept? code, {
      Set<(String, String)> results = const <(String, String)>{},
    }) {
      final display = _displayOf(code);
      if (reference == null && display == null) return;
      for (final obs in observationsFromCodeableConcept(
        code,
        results: results,
      )) {
        final observationCode = obs.observationCode;
        if (observationCode == null) continue;
        (observationSources[observationCode] ??= <SupportingResource>{}).add((
          reference: reference,
          display: display,
        ));
      }
    }

    index(patient.id == null ? null : 'Patient/${patient.id}', race);
    // A planned procedure asserts its own observation, never the one the
    // completed procedure would; it is added and indexed here.
    for (final planned in plannedProcedures) {
      final display = _displayOf(planned.code);
      for (final obs in _plannedObservations(planned.code)) {
        observations.add(
          planned.period == null ? obs : obs.copyWith(period: planned.period),
        );
        final observationCode = obs.observationCode;
        if (observationCode == null) continue;
        if (planned.reference == null && display == null) continue;
        (observationSources[observationCode] ??= <SupportingResource>{}).add((
          reference: planned.reference,
          display: display,
        ));
      }
    }
    // Observation 170, Onset of pregnancy, from the chart's dating sources
    // when the patient is pregnant on the assessment date and none was sent
    // (OpenEvidence 2026-12-24, [pregnancyDating]).
    final assessedOn = assessmentDate == null
        ? VaxDate.now()
        : VaxDate.fromDateTime(assessmentDate);
    final pregnantNow = observations.any(
      (o) =>
          o.observationCode == pregnantObservation && o.isCurrentOn(assessedOn),
    );
    final onsetSent = observations.any(
      (o) => o.observationCode == onsetOfPregnancyObservation,
    );
    final dating = pregnantNow && !onsetSent
        ? pregnancyDating(
            conditions: conditions,
            observations: chartObservations,
            endDates: pregnancyEnds,
            assessmentDate: assessedOn,
          )
        : null;
    // OpenEvidence 2026-12-27 (oe_answers/condition-end-date-2026-12-27.md):
    // a lasting history or a transplant is not cleared by an end date
    // ([withEndRules]); the notes read the observations as sent.
    final endNotes = [
      ...endedLastingNotes(observations, assessedOn, observationSources),
      ...eventDateNotes(observations, assessedOn, observationSources),
      ...therapyWaitNotes(observations, assessedOn, observationSources),
      // OpenEvidence 2026-12-28: "this should appear as an urgent task".
      if (hivCd4Unconfirmed(observations))
        (
          code: 'hiv-cd4-unconfirmed',
          text: hivCd4HoldText,
          references: [
            for (final c in hivObservations)
              for (final s
                  in observationSources[c] ?? const <SupportingResource>{})
                ?s.reference,
          ],
          observations: const ['186'],
        ),
    ];
    return VaxPatient(
      assessmentDate: assessedOn,
      birthdate: birthdate ?? VaxDate(1900, 01, 01),
      patient: patient,
      gender: genderFromPatient(patient),
      conditions: conditions,
      immunizations: immunizations,
      observations: VaxObservations(
        observation: withEndRules(observations),
        pregnancyDating: dating,
      ),
      allergies: allergies,
      pastDoses: pastDoses,
      observationSources: observationSources,
      observationsToVerify: observationsToVerify,
      verifyReasons: verifyReasons,
      implausibleDoses: implausibleDoses,
      dosesAfterAssessment: dosesAfterAssessment,
      clinicalNotes: [
        ...clinicalNotes,
        ...immuneComplexNotes,
        ...endNotes,
        ...influenzaTypePrecautionNotes(
          metCodes,
          mrnaAllowed: _mrnaInfluenzaAllowed(bd, assessedOn),
        ),
        // OpenEvidence 2026-12-24 (engine-pregnancy-dating-recall-2026-12-24.md
        // 1c, 1e): "show 'confirm gestational age before giving'" beside RSV.
        // OpenEvidence 2026-12-24 (1b): Tdap "recommended through 36w6d; may
        // still be given until delivery". OpenEvidence 2026-12-25
        // (v2-reply-2026-12-25.md, 7): "State the full window. ACOG advises
        // Tdap as early as possible within 27-36 weeks, so 'through 36 weeks
        // 6 days' alone may encourage delay."
        if (dating != null)
          (
            code: 'tdap-in-pregnancy',
            text:
                'Tdap: recommended from 27 weeks 0 days through 36 weeks 6 '
                'days of pregnancy, as early in that window as possible; may '
                'still be given until delivery.',
            references: const <String>[],
            observations: const <String>[],
          ),
        if (dating != null && dating.confirmGestationalAge)
          (
            code: 'confirm-gestational-age',
            // OpenEvidence 2026-12-25 (Question 2) wording, or 1c's third
            // trimester.
            // OpenEvidence 2026-12-25 (v2-reply-2026-12-25.md, 7): "For RSV,
            // give 32 weeks 0 days through 36 weeks 6 days, plus the season,
            // which is September-January in most of the continental US". The
            // season is CDSi 4.66's maternal RSV seasonal recommendation
            // (2026-09-01 to 2027-01-31, rsv.dart).
            text:
                '${dating.rsvNote ?? 'Pregnancy dated only by '
                        '${dating.source}. Confirm gestational age before '
                        'giving RSV vaccine.'} $rsvMaternalWindow',
            references: const <String>[], observations: const <String>[],
          ),
        // OpenEvidence 2026-12-25: "Keep the 7-day flag as a separate,
        // general dating alert."
        if (dating != null && dating.datesDisagree)
          (
            code: 'pregnancy-dates-disagree',
            text:
                'Pregnancy dating sources disagree by more than 7 days; '
                'dated from ${dating.source}. Confirm the due date.',
            references: const <String>[],
            observations: const <String>[],
          ),
        // 1f: "flag the missing outcome".
        if (dating != null && dating.missingOutcome)
          (
            code: 'pregnancy-outcome-missing',
            // OpenEvidence 2026-12-25 (Question 1): "Confirm the pregnancy
            // due 2026-08-08 ended".
            text:
                'Confirm the pregnancy due ${dating.missingOutcomeDue} ended: '
                'no delivery or loss is recorded. This pregnancy is dated '
                'from ${dating.source}.',
            references: const <String>[], observations: const <String>[],
          ),
        if (pregnantNow && !onsetSent && dating == null)
          (
            code: 'pregnancy-timing-unknown',
            text:
                'Pregnant, with no due date or gestational age in the record: '
                'Tdap and RSV vaccine are indicated, timing unknown. Enter a '
                'due date or gestational age.',
            references: const <String>[],
            observations: const <String>[],
          ),
      ],
    );
  }
}

/// Whole years from [dob] to [on].
int _ageInYears(VaxDate dob, VaxDate on) {
  var years = on.year - dob.year;
  if (on.month < dob.month || (on.month == dob.month && on.day < dob.day)) {
    years--;
  }
  return years;
}

/// Notes on a recalled dose that counts (OpenEvidence 2026-12-24): v2-followup
/// 2a, influenza, "Flag prior-season doses in children under 9. They decide 1
/// versus 2 doses"; engine-pregnancy-dating-recall-2026-12-24.md question 2,
/// correction 3, a recalled influenza dose of unknown type: "do not delay, but
/// show the alert".
List<ClinicalNote> _countedRecallNotes(
  Immunization immunization,
  VaxDose dose,
  VaxDate assessment,
  int ageYears,
) {
  final reference = immunization.id == null
      ? null
      : 'Immunization/${immunization.id}';
  final influenza = antigensFromCvx(dose.cvx).contains('Influenza');
  if (!influenza) return const <ClinicalNote>[];
  // The influenza season starts 1 July (CDSi influenza seasonal
  // recommendation start dates, generated_files/influenza.dart).
  final seasonStart = VaxDate(
    assessment.month >= 7 ? assessment.year : assessment.year - 1,
    7,
    1,
  );
  return [
    if (ageYears < 9 && dose.dateGiven < seasonStart)
      (
        code: 'recalled-dose-counted',
        text:
            'Influenza on ${dose.dateGiven} is reported from memory and '
            'counted; it is from an earlier season and decides 1 versus 2 '
            'doses. Confirm it.',
        references: [?reference],
        observations: const <String>[],
      ),
    if (!isLiveForSpacing(dose.cvx) &&
        !_typedInfluenza(dose.cvx) &&
        dose.dateGiven < assessment &&
        assessment < dose.dateGiven.change('28 days'))
      (
        code: 'recalled-live-dose',
        text:
            'Influenza of unknown type on ${dose.dateGiven} is reported from '
            'memory. If it was the nasal (live) vaccine, wait until '
            '${dose.dateGiven.change('28 days')} before another live vaccine.',
        references: [?reference],
        observations: const <String>[],
      ),
  ];
}

/// CVX 88, influenza unspecified formulation, names no type; every other
/// influenza CVX names inactivated, recombinant or live vaccine.
bool _typedInfluenza(String? cvx) => cvx != '88';

/// Human-readable name for a coded concept, for a Reference that has no target.
String? _displayOf(CodeableConcept? code) {
  final text = code?.text?.valueString;
  if (text != null && text.isNotEmpty) return text;
  for (final coding in code?.coding ?? <Coding>[]) {
    final display = coding.display?.valueString;
    if (display != null && display.isNotEmpty) return display;
  }
  // No words at all: the code itself, so two records still read apart in a
  // sentence (an HL7 version 2 reply carries the sentence, not the record).
  for (final coding in code?.coding ?? <Coding>[]) {
    final c = coding.code?.valueString;
    if (c == null || c.isEmpty) continue;
    final system = coding.system?.valueString;
    return '${_systemNames[system] ?? system ?? 'code'} $c';
  }
  return null;
}

/// Short names for the code systems a record most often carries, as HL7
/// Terminology names them.
const _systemNames = <String, String>{
  'http://hl7.org/fhir/sid/cvx': 'CVX',
  'http://snomed.info/sct': 'SNOMED CT',
  'http://www.nlm.nih.gov/research/umls/rxnorm': 'RxNorm',
  'http://hl7.org/fhir/sid/icd-10-cm': 'ICD-10-CM',
  'http://loinc.org': 'LOINC',
  // CDC's local codes (VXC18 and the like): HL7 Terminology's NamingSystem
  // CDCLocal lists both forms, and _systemAliases reads both.
  'urn:oid:2.16.840.1.114222.4.5.274': 'CDC',
  'https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274':
      'CDC',
};

/// Whether a Condition or AllergyIntolerance verificationStatus marks the
/// record as not valid.
///
/// Quoted from R4B StructureDefinition-Condition.json, read 2026-10-18:
/// verificationStatus is a modifier "because the status contains the code
/// refuted and entered-in-error that mark the Condition as not currently
/// valid". AllergyIntolerance's verification codes include the same two
/// (CodeSystem-allergyintolerance-verification.json). Measured the same day:
/// a refuted asplenia still asserted 160 (test/invalid_status_test.dart).
///
/// Unconfirmed, provisional and differential are not excluded here: the
/// base specification does not mark them invalid.
bool _isInvalidAssertion(CodeableConcept? verificationStatus) =>
    (verificationStatus?.coding ?? const <Coding>[]).any(
      (c) =>
          c.code?.toString() == 'refuted' ||
          c.code?.toString() == 'entered-in-error',
    );

/// Planned procedure -> the CDSi observation it asserts, keyed by the
/// observation the completed procedure asserts through the map.
///
/// CDSi observation 002 "Undergoing elective splenectomy" (CDSi 4.65
/// ScheduleSupportingData.xml) lists no code: `<codedValues/>`. Its clarifying
/// text: "Vaccination 14 or more days before splenectomy is suggested". A
/// completed total splenectomy asserts 160 asplenia through the map (Grey,
/// 2026-10-18: CPT 38100, 38102, 38120; partial splenectomy 38101 and
/// splenorrhaphy 38115 are not mapped). An order for one of those
/// procedures is therefore a planned total splenectomy, 002. OpenEvidence,
/// 2026-11-09 (CDSI-OE-ADJUDICATED.md section 18): drive 002 from an active
/// ServiceRequest; a Procedure exists only on or after the day of surgery,
/// too late to vaccinate 14 days before; leave partial splenectomy and
/// splenorrhaphy out.
const Map<String, String> _plannedObservationFor = {'160': '002'};

/// The observations an open order for [code] asserts: for each observation
/// the completed procedure would assert, its planned counterpart in
/// [_plannedObservationFor]. Any other order asserts nothing: an order for
/// chemotherapy is not receipt of it. In WHO mode, which has no 002, nothing.
List<VaxObservation> _plannedObservations(CodeableConcept code) {
  final planned = <String>{
    for (final obs in observationsFromCodeableConcept(code))
      if (_plannedObservationFor[obs.observationCode] != null)
        _plannedObservationFor[obs.observationCode]!,
  };
  if (planned.isEmpty) return const <VaxObservation>[];
  return [
    for (final obs
        in activeScheduleData.observations?.observation ??
            const <VaxObservation>[])
      if (planned.contains(obs.observationCode)) obs,
  ];
}

/// Whether a ServiceRequest is a live order or plan for the procedure.
///
/// Read 2026-11-09 at hl7.org/fhir/R4B/servicerequest.html, Scope and Usage:
/// ServiceRequest is "a record of a request for a procedure or diagnostic or
/// other service to be planned, proposed, or performed, as distinguished by
/// the ServiceRequest.intent field value". Only status active is a live
/// request; draft, on-hold, revoked, completed, entered-in-error and unknown
/// are not (OpenEvidence 2026-11-09 left on-hold as a judgment call; it is
/// out until a ruling says otherwise). Every intent counts except option:
/// R4B CodeSystem-request-intent.json (read 2026-11-09) defines it as "a
/// component or option for a RequestGroup", not a request on its own.
/// OpenEvidence 2026-11-09: a documented plan or proposal is already reason
/// to vaccinate. doNotPerform true is an instruction not to do it.
bool _isOpenRequest(ServiceRequest request) =>
    request.status.toString() == 'active' &&
    request.intent.toString() != 'option' &&
    request.doNotPerform?.valueBoolean != true;

/// Whether the answer's words say the habit or the job is over: "Yes, quit
/// 2019", "Yes, former nurse". Only the words straight after the yes say so:
/// not "trying to quit", "never quit", or "former EMT, now RN".
bool _saysQuit(Observation observation) {
  final value = observation.valueX;
  final words = [
    if (value is FhirString) value.valueString,
    if (value is CodeableConcept) ...[
      value.text?.valueString,
      for (final c in value.coding ?? const <Coding>[]) c.display?.valueString,
    ],
  ];
  final ofWork = (observation.code.coding ?? const <Coding>[]).any(
    (c) => c.code?.toString() == '11341-5',
  );
  return words.any((w) {
    final text = w ?? '';
    // The opening is enough: no answer is longer.
    final read = text.length > 1000 ? text.substring(0, 1000) : text;
    return _quit.hasMatch(read) &&
        !_again.hasMatch(read) &&
        !(ofWork && _works.hasMatch(read));
  });
}

final _quit = RegExp(
  r'^(yes\W+)?(but )?((has|have|just|recently|was able to) )*'
  '(quit|stopped|former|formerly|ex|previous|previously)'
  r'\b(?!\W*(attempt|vaccinat))',
  caseSensitive: false,
);
final _again = RegExp(
  r'\b(now|current|currently)\b(?!\W*(abstinent|retired|unemployed|not'
  r'|former|quit|((using|on) )?((a|the) )?(nicotine|nrt|gum|patch\w*|vap\w*'
  '|varenicline|chantix|bupropion|leave|disability)))'
  r'|(?<!\b(not|never) )\brestarted\b',
  caseSensitive: false,
);
final _works = RegExp(
  r'\bworks\b|(?<!\b(not|longer|stopped|quit) )\bworking\b',
  caseSensitive: false,
);

/// The concept an Observation asserts, as the published guides send it
/// (TEST-RESOURCE-REVIEW.md):
/// - a social-history Observation (occupation LOINC 11341-5, smoking status
///   72166-2, pregnancy status 82810-3) asserts its coded value;
/// - an Observation whose code the observation map asserts on asserts its
///   code. A laboratory row asserts only with a positive result
///   (ObservationMapTarget.resultAnyOf: interpretation POS/DET/RR, or value
///   SNOMED 10828004 and its kin), which [resultsOfObservation] supplies;
/// - any other Observation asserts its coded value, then its code.
/// Cancelled and entered-in-error Observations assert nothing, nor does one
/// answered no ([observationSaysNo]).
CodeableConcept? _observationConcept(Observation observation) {
  if (const {
    'cancelled',
    'entered-in-error',
  }.contains(observation.status.toString())) {
    return null;
  }
  // The transplant date (171) is a date, not a question: a no there leaves a
  // transplant whose date is unknown, which is held ([_statedDates]).
  final transplantDate = (observation.code.coding ?? const <Coding>[]).any(
    (c) =>
        c.code?.toString() == transplantDateObservation &&
        cdsiObservationSystems.contains(c.system?.toString()),
  );
  if (!transplantDate && observationSaysNo(observation)) return null;
  final value = observation.valueX is CodeableConcept
      ? observation.valueX! as CodeableConcept
      : null;
  final codes = observation.code.coding ?? const <Coding>[];
  final isLoinc = codes.any((c) => c.system?.toString() == 'http://loinc.org');
  const valueBearing = {'11341-5', '72166-2', '82810-3'};
  if (isLoinc && codes.any((c) => valueBearing.contains(c.code?.toString()))) {
    // "Pregnancy status: Pregnant" in the answer codes IPS binds (LOINC
    // LA15173-0), in words, or as true says what SNOMED CT 77386006, CDC's
    // own code for 007, says. Until 2027-01-02 IPS's published example
    // (hl7.fhir.uv.ips#2.0.1 Observation-pregnancy-status-example.json)
    // asserted nothing.
    final pregnancyStatus = codes.any((c) => c.code?.toString() == '82810-3');
    if (pregnancyStatus &&
        observationsFromCodeableConcept(value).isEmpty &&
        (observationAnswer(observation) ?? false)) {
      return CodeableConcept(
        coding: [
          Coding(
            system: FhirUri('http://snomed.info/sct'),
            code: FhirCode('77386006'),
            display: 'Pregnancy'.toFhirString,
          ),
        ],
      );
    }
    // A code beside the question that names a condition (007, or SNOMED CT
    // 77386006, beside 82810-3) stands when the answer is yes, or when there
    // is none and no reason given for that. Any other answer, "not yet
    // confirmed", "unknown" or "never smoked" too, is the answer. "Yes, quit
    // 2019" to the smoking question is no smoker.
    if (!(!pregnancyStatus && _saysQuit(observation)) &&
        ((observationAnswer(observation) ?? false) ||
            observation.valueX == null &&
                observation.dataAbsentReason == null) &&
        (value == null || observationsFromCodeableConcept(value).isEmpty) &&
        observationsFromCodeableConcept(
          observation.code,
          results: resultsOfObservation(observation),
        ).isNotEmpty) {
      return observation.code;
    }
    return value;
  }
  if (observationsFromCodeableConcept(
    observation.code,
    results: resultsOfObservation(observation),
  ).isNotEmpty) {
    return observation.code;
  }
  return value ?? observation.code;
}

/// The dates a resource's `effective[x]` or `performed[x]` carries, as the
/// observation's period: a dateTime or instant starts it, a Period gives
/// both ends. CDSi date observations (120 "Begin Date of antiviral therapy",
/// 171 "Date of hematopoietic stem cell transplant") are read from here when
/// they arrive on an Observation, Procedure or medication record rather
/// than as a Condition's onset.
/// Whether a resource's `effective[x]`, `performed[x]` or `occurrence[x]` is
/// a single date or instant: a dose taken on a day, not a course. R4
/// Period.end (hl7.fhir.r4.core#4.0.1 StructureDefinition-Period.json, read
/// 2026-12-28, verbatim): "If the end of the period is missing, it means no
/// end was known or planned", so only a Period without an end is ongoing.
bool _isPoint(dynamic value) => value is FhirDateTime || value is FhirInstant;

Period? _periodOf(dynamic value) => switch (value) {
  final FhirDateTime d => Period(start: d),
  final FhirInstant i => Period(start: FhirDateTime.tryParse(i.valueString)),
  final Period p => p,
  _ => null,
};

/// The systems HL7 table 0136 (Yes/no indicator) arrives under: its own
/// CodeSystem, and v2-0532 (Expanded yes/no indicator), which HL7's version
/// 2 map gives for it (cicada_v2 v2_table_systems.dart, '0136').
const _yesNoSystems = <String>{
  'http://terminology.hl7.org/CodeSystem/v2-0136',
  'http://terminology.hl7.org/CodeSystem/v2-0532',
  'urn:oid:2.16.840.1.113883.12.136',
  'urn:oid:2.16.840.1.113883.12.532',
};

/// The age, age range or text a Procedure gives for when it was performed,
/// kept with its code object until the birth date is known.
final _performedAges = Expando<Object>();

/// The date an Observation states as its value, kept with its code object.
final _statedDates = Expando<({Period period, bool point})>();

/// The codes of Observations that are not final, amended or corrected: an end
/// date on one is not overruled ([VaxObservation.endIgnored]).
final _notFinal = Expando<bool>();

/// The maternal RSV vaccine window, appended to the confirm-gestational-age
/// note (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md, 7).
const rsvMaternalWindow =
    'RSV vaccine is given at 32 weeks 0 days through 36 weeks 6 days of '
    'pregnancy, September through January in most of the continental '
    'United States.';

/// The notes not-met allergy records carry ([allergyRecordNote]):
/// OpenEvidence 2026-12-25 (oe_answers/
/// allergy-immune-complex-arthus-2026-12-25.md), whose suggested texts these
/// are. An observation another record met is left out: it is a
/// contraindication either way. Each note lists its observations, so a reader
/// can put it with those vaccines.
List<ClinicalNote> _allergyNoteTexts(
  Map<SupportingResource, Map<AllergyNote, Set<String>>> notes,
  Set<String?> metCodes,
  List<(VaxDate, String?)> doses,
  VaxDate assessedOn,
) {
  final titles = <String, String>{
    for (final o
        in activeScheduleData.observations?.observation ??
            const <VaxObservation>[])
      if (o.observationCode != null)
        o.observationCode!: o.observationTitle ?? '',
  };
  // The vaccine an observation names: "after previous dose of Pertussis",
  // "to tetanus toxoid".
  String vaccineOf(String code) {
    final title = titles[code] ?? code;
    final m = RegExp(
      r'(?:after (?:a )?previous dose(?: or to a component)? of|to) (.+)$',
      caseSensitive: false,
    ).firstMatch(title);
    return (m?.group(1) ?? title).replaceFirst(RegExp(r' vaccine$'), '');
  }

  final clock = _arthusClock(doses, assessedOn);
  final out = <ClinicalNote>[];
  final sources = notes.keys.toList()
    ..sort(
      (a, b) => '${a.reference}|${a.display}'.compareTo(
        '${b.reference}|${b.display}',
      ),
    );
  for (final source in sources) {
    final byNote = <AllergyNote, List<String>>{
      for (final e in notes[source]!.entries)
        if (e.key == AllergyNote.arthusCarrierVerify ||
            e.key == AllergyNote.covidOtherType ||
            e.value.any((c) => !metCodes.contains(c)))
          e.key: [
            for (final c in e.value)
              if (!metCodes.contains(c)) c,
          ]..sort(),
    };
    final record = recordName(source);
    final arthus = byNote[AllergyNote.arthusPrecaution];
    if (arthus != null) {
      out.add((
        code: 'arthus-precaution',
        text: _arthusText(record, clock),
        references: [?source.reference],
        observations: arthus,
      ));
    }
    final carrier = byNote[AllergyNote.arthusCarrierVerify];
    if (carrier != null && arthus == null) {
      out.add((
        code: 'arthus-carrier-verify',
        text: _arthusCarrierText(record, clock),
        references: [?source.reference],
        observations: const <String>[],
      ));
    }
    final rabies = byNote[AllergyNote.rabiesImmuneComplex];
    if (rabies != null) {
      out.add((
        code: 'rabies-immune-complex',
        text:
            'Immune complex-like reaction after rabies vaccine ($record): '
            'avoid further pre-exposure or booster doses unless exposure risk '
            'is high and titer is unsatisfactory. Do not withhold '
            'post-exposure prophylaxis on this basis; seek specialist or '
            'health department advice.',
        references: [?source.reference],
        observations: rabies,
      ));
    }
    // Not when another record blocks every COVID-19 vaccine (122).
    if (byNote.containsKey(AllergyNote.covidOtherType) &&
        !metCodes.contains('122')) {
      out.add((
        code: 'covid-allergist-review',
        text:
            'Allergic reaction recorded after a COVID-19 vaccine that is '
            'neither mRNA nor Novavax ($record). Not a contraindication to '
            'either type: refer to an allergist before the next COVID-19 '
            'dose. A confirmed severe allergy to a shared component, such as '
            'polysorbate 80, contraindicates any vaccine containing it.',
        references: [?source.reference],
        observations: const <String>[],
      ));
    }
    final general = byNote[AllergyNote.immuneComplexAfterDose];
    if (general != null) {
      final vaccines = {for (final c in general) vaccineOf(c)}.toList()..sort();
      out.add((
        code: 'immune-complex-after-dose',
        text:
            'Not a contraindication. Immune-complex reaction or vasculitis '
            'recorded after a previous dose of ${vaccines.join(', ')} '
            '($record): clinical review before the next dose. Confirm '
            'diagnosis, timing, organ involvement and other causes; consider '
            'whether the dose is still needed (antibody titer where useful).',
        references: [?source.reference],
        observations: general,
      ));
    }
  }
  return out;
}

/// The notes chart codes carry that meet no CDSi observation
/// ([recordNoteCodes]; OpenEvidence 2026-12-22,
/// oe_answers/v2-condition-codes-2026-12-22.md, calls them displays: CDSi 4.66
/// has no observation for acute illness, an Arthus reaction, thrombocytopenia
/// or a rabies exposure). [arthus] takes each Arthus record, whose note is the
/// allergy records' own.
///
/// - acute-illness-precaution (A7, A8: "display ACIP's acute-illness
///   precaution, which applies to every vaccine"): on the date the illness
///   was recorded, as VXC23's 030 counts (countsOnItsDateOnly), or while an
///   abatement date has not passed. A record with no onset is dated by its
///   recorded date (illnessPeriod); one with no date at all gets the note
///   asking the clinician to confirm the illness is current (R3, "a
///   re-verify flag"; VXC24 has no observation to re-check).
/// - rabies-exposure (E1: "an urgent clinician alert"): while the assessment
///   date is within the code's own 10 days of the record's date ("Rabies
///   exposure in previous 10 days"). A record with no date is alerted, saying
///   so: post-exposure prophylaxis missed is the worse error (our reading;
///   no ruling covers an undated exposure).
/// - mmr-thrombocytopenia-precaution (A22, A23: "display as an MMR
///   precaution"): always; the response shows it while an MMR series owes a
///   dose.
List<ClinicalNote> _recordCodeNotes(
  List<Condition> conditions,
  VaxDate birthdate,
  VaxDate assessedOn,
  void Function(SupportingResource source) arthus,
) {
  final out = <ClinicalNote>[];
  for (final condition in conditions) {
    final kinds = <String>{
      for (final c in condition.code?.coding ?? const <Coding>[])
        if (c.system != null && c.code != null)
          ?recordNoteCodes['${canonicalCodeSystem(c.system.toString())}|'
              '${c.code}'],
    };
    if (kinds.isEmpty) continue;
    final reference = condition.id == null ? null : 'Condition/${condition.id}';
    final source = (reference: reference, display: _displayOf(condition.code));
    final record = recordName(source);
    final period = illnessPeriod(condition, birthdate);
    final start = VaxDate.tryFhir(period.start);
    final end = VaxDate.tryFhir(period.end);
    final dated = start == null ? '' : ' on $start';
    for (final kind in kinds.toList()..sort()) {
      switch (kind) {
        case 'acute-illness-precaution':
          // Undated means no start and no end; an end alone holds until it.
          final undated = start == null && end == null;
          final current =
              !(conditionStatedOver(condition) && end == null) &&
              (undated ||
                  (start == null
                      ? assessedOn <= end!
                      : start <= assessedOn && assessedOn <= (end ?? start)));
          if (!current) continue;
          out.add((
            code: kind,
            text: undated
                ? 'Moderate or severe acute illness, with or without fever, '
                      'recorded with no date ($record): a precaution for '
                      'every vaccine. Confirm whether it is current; if it '
                      'is, defer vaccination until the illness improves.'
                : 'Moderate or severe acute illness, with or without fever, '
                      'recorded$dated ($record): a precaution for every '
                      'vaccine. Defer vaccination until the illness improves.',
            references: [?reference],
            observations: const <String>[],
          ));
        case 'rabies-exposure':
          final current =
              start == null ||
              (start <= assessedOn && assessedOn < start.change('10 days'));
          if (!current) continue;
          out.add((
            code: kind,
            text:
                'Urgent: rabies exposure recorded'
                '${start == null ? ' with no date' : dated} ($record). Assess '
                'for rabies post-exposure prophylaxis today; it is not part of '
                'the routine forecast.',
            references: [?reference],
            observations: const <String>[],
          ));
        case 'mmr-thrombocytopenia-precaution':
          out.add((
            code: kind,
            text:
                'History of thrombocytopenia or thrombocytopenic purpura '
                '($record): a precaution for MMR and MMRV vaccine. Weigh the '
                'benefit of immunity against the risk of thrombocytopenia '
                'recurring.',
            references: [?reference],
            observations: const <String>[],
          ));
        case 'arthus-precaution':
          arthus(source);
      }
    }
  }
  return out;
}

/// Whether [code] carries a CVX coding (a vaccine product).
bool _namesVaccine(CodeableConcept? code) => (code?.coding ?? const <Coding>[])
    .any((c) => c.system?.toString() == 'http://hl7.org/fhir/sid/cvx');

/// Whether [allergy] records a reaction coded as one of the reaction codes
/// that reach 079 (SNOMED CT 81308009 Disorder of brain), dated by its own
/// onset (AllergyIntolerance.reaction.onset) on or within 7 days after a
/// dose carrying pertussis.
bool _brainDisorderWithin7Days(
  AllergyIntolerance allergy,
  List<VaxDose> doses,
) {
  for (final r in allergy.reaction ?? const <AllergyIntoleranceReaction>[]) {
    final day = VaxDate.tryFhir(r.onset);
    if (day == null) continue;
    final reaches079 = r.manifestation.any(
      (m) => (m.coding ?? const <Coding>[]).any(
        (c) =>
            c.system != null &&
            c.code != null &&
            reactionObservations['${canonicalCodeSystem(c.system.toString())}'
                        '|${c.code}']
                    ?.observation ==
                '079',
      ),
    );
    if (!reaches079) continue;
    for (final d in doses) {
      if (!antigensFromCvx(d.cvx).contains('Pertussis')) continue;
      if (d.dateGiven <= day && day <= d.dateGiven.change('7 days')) {
        return true;
      }
    }
  }
  return false;
}

/// Guillain-Barre syndrome within 6 weeks of a dose of a vaccine carrying
/// [antigens] (tetanus, influenza): ACIP's precaution for the next dose
/// (OpenEvidence 2026-12-22, B6).
List<ClinicalNote> _gbsNotes(
  AllergyIntolerance allergy,
  Set<String> antigens,
  String? display,
) {
  final reference = allergy.id == null
      ? null
      : 'AllergyIntolerance/${allergy.id}';
  final record = recordName((reference: reference, display: display));
  final cvx = recordCvx(allergy).toList()..sort();
  // One note per vaccine type, so each goes with its own recommendation
  // ("warn only for the implicated vaccine", OpenEvidence 2026-12-25).
  return [
    for (final (antigen, code, vaccine) in const [
      (
        'Tetanus',
        'gbs-tetanus-precaution',
        'tetanus-toxoid-containing vaccine',
      ),
      ('Influenza', 'gbs-influenza-precaution', 'influenza vaccine'),
    ])
      if (antigens.contains(antigen))
        (
          code: code,
          text:
              'Guillain-Barre syndrome within 6 weeks of a dose of CVX '
              '${cvx.join(', ')} ($record): a precaution for further doses of '
              '$vaccine.',
          references: [?reference],
          observations: const <String>[],
        ),
  ];
}

/// ACIP's Arthus clock (General Best Practice Guidelines, Table 4-1: "defer
/// vaccination until at least 10 years have elapsed since the last
/// tetanus-toxoid-containing vaccine"): the last dose with a tetanus antigen
/// on or before the assessment date (OpenEvidence 2026-12-25: "10 years from
/// the last tetanus toxoid-containing dose, not from the reaction"), and the
/// date 10 years on; null with no dated tetanus dose.
({VaxDate last, VaxDate until, bool passed})? _arthusClock(
  List<(VaxDate, String?)> doses,
  VaxDate assessedOn,
) {
  VaxDate? last;
  for (final (date, cvx) in doses) {
    if (cvx == null || date > assessedOn) continue;
    if (!antigensFromCvx(cvx).contains('Tetanus')) continue;
    if (last == null || date > last) last = date;
  }
  if (last == null) return null;
  final until = last.change('10 years');
  return (last: last, until: until, passed: until <= assessedOn);
}

const _arthusConfirm =
    'Confirm the reaction: Arthus usually starts 4-12 hours after the dose, '
    'with severe pain, swelling and induration, sometimes hemorrhage or '
    'necrosis. Assess the need for tetanus immune globulin separately.';

/// OpenEvidence 2026-12-25: "Show the dose with the warning and a calculated
/// 'defer until' date, and suppress automated reminders until then"; past 10
/// years, "show the history without a deferral"; no date, "warn without a
/// date".
String _arthusText(
  String record,
  ({VaxDate last, VaxDate until, bool passed})? clock,
) {
  const head =
      'Arthus-type reaction after a previous tetanus- or '
      'diphtheria-toxoid vaccine';
  if (clock == null) {
    return '$head ($record): ACIP precaution. Defer DTaP, Tdap, DT and Td '
        'until 10 years after the last tetanus-toxoid dose, including for '
        'wound care; no dated tetanus-toxoid dose is recorded. '
        '$_arthusConfirm';
  }
  final lastDate = clock.last.toFhirDate();
  if (clock.passed) {
    return '$head ($record). The last tetanus-toxoid dose was $lastDate, '
        '10 or more years ago, so the ACIP precaution no longer defers a dose.';
  }
  return '$head ($record): ACIP precaution. Defer DTaP, Tdap, DT and Td '
      'until ${clock.until.toFhirDate()}, 10 years after the last '
      'tetanus-toxoid dose ($lastDate), including for wound care; suppress '
      'reminders until then. $_arthusConfirm';
}

/// OpenEvidence 2026-12-25: a conjugate vaccine with a toxoid carrier as the
/// Arthus trigger, "Verify is a reasonable policy choice".
String _arthusCarrierText(
  String record,
  ({VaxDate last, VaxDate until, bool passed})? clock,
) {
  final when = clock == null
      ? 'no dated tetanus-toxoid dose is recorded to count 10 years from'
      : clock.passed
      ? 'it no longer defers a dose: the last tetanus-toxoid dose '
            '(${clock.last.toFhirDate()}) was 10 or more years ago'
      : 'it would defer them until ${clock.until.toFhirDate()}, 10 years '
            'after the last tetanus-toxoid dose (${clock.last.toFhirDate()})';
  return 'Arthus-type reaction after a conjugate vaccine with a tetanus- or '
      'diphtheria-toxoid carrier ($record): verify whether the ACIP Arthus '
      'precaution for DTaP, Tdap, DT and Td applies; ACIP does not say. If it '
      'does, $when. $_arthusConfirm';
}

/// The influenza vaccine types each type-specific allergy observation blocks
/// (CDSi 4.66, with 194's list corrected in the generator): 192 egg-based IIV
/// or LAIV, 193 ccIIV, 194 RIV.
const Map<String, Set<String>> _influenzaTypesBlocked = {
  '192': {'egg-based IIV or LAIV'},
  '193': {'egg-based IIV or LAIV', 'cell-culture (ccIIV)'},
  '194': {'egg-based IIV or LAIV', 'recombinant (RIV)'},
};

/// Whether the patient is old enough on [assessedOn] for mRNA influenza
/// vaccine (CVX 338), by CDC's own allowable-vaccine begin age (4.66: 50
/// years less 4 days). Table 3 has no mRNA row (review 2026-12-26).
bool _mrnaInfluenzaAllowed(VaxDate birthDate, VaxDate assessedOn) {
  for (final series
      in activeAntigenMap['Influenza']?.series ?? const <Series>[]) {
    for (final dose in series.seriesDose ?? const <SeriesDose>[]) {
      for (final v in [...?dose.preferableVaccine, ...?dose.allowableVaccine]) {
        if (v.cvx == '338') {
          return birthDate.changeNullableOrElse(v.beginAge, VaxDate.min()) <=
              assessedOn;
        }
      }
    }
  }
  return false;
}

/// The influenza vaccine type each type-specific observation is a reaction to.
const Map<String, String> _influenzaTypeOf = {
  '192': 'egg-based IIV or LAIV',
  '193': 'cell-culture (ccIIV)',
  '194': 'recombinant (RIV)',
};

/// The precaution after a severe reaction to one influenza vaccine type: the
/// types its observation does not block are not simply due. OpenEvidence
/// 2026-12-26 (oe_answers/previous-dose-influenza-covid-2026-12-26.md), from
/// CDC's 2026-27 influenza Table 3: "vaccination should generally be
/// deferred, but can be considered in a supervised medical setting able to
/// manage severe allergic reactions"; with reactions to more than one type
/// "apply the union of the blocks". Nothing when 085 (every type) holds.
List<ClinicalNote> influenzaTypePrecautionNotes(
  Set<String?> metCodes, {
  bool mrnaAllowed = true,
}) {
  if (metCodes.contains('085')) return const <ClinicalNote>[];
  final met = [
    for (final o in _influenzaTypesBlocked.keys)
      if (metCodes.contains(o)) o,
  ];
  if (met.isEmpty) return const <ClinicalNote>[];
  final blocked = {for (final o in met) ..._influenzaTypesBlocked[o]!};
  // mRNA influenza (CVX 338) has no row in Table 3 and none of 192-194
  // blocks it, so it is among the types left when the patient is old
  // enough for it (review 2026-12-26).
  final left = [
    for (final t in [
      'cell-culture (ccIIV)',
      'recombinant (RIV)',
      if (mrnaAllowed) 'mRNA',
    ])
      if (!blocked.contains(t)) t,
  ];
  final reacted = [for (final o in met) _influenzaTypeOf[o]].join(' and ');
  return [
    (
      code: 'influenza-type-precaution',
      text:
          'Severe allergic reaction recorded after a previous dose of '
          '$reacted influenza '
          'vaccine. ${left.join(', ')} influenza vaccine is a precaution, '
          'not routinely due: generally defer, or give in a supervised '
          'setting able to manage severe allergic reactions.',
      references: const <String>[],
      observations: met,
    ),
  ];
}

/// [doses] by date given, those of one day in the order they came in
/// (`List.sort` is not stable, so the position breaks the tie). Logic
/// specification 4.6, section 4.2 step 3 (logic-spec-acip-rec-4.6.txt line
/// 2273, verbatim): "sort the antigen administered records by antigen and then
/// by ascending date order". It gives no order for doses of one day, nor for a
/// date with no day or month, which reads as the first (asked of OpenEvidence,
/// OE-PASTE/004). A sender may list its
/// records in any order; until 2027-01-01 that order was the order evaluated.
List<VaxDose> _byDate(List<VaxDose> doses) {
  final indexed = doses.indexed.toList()
    ..sort((a, b) {
      final byDate = a.$2.dateGiven.compareTo(b.$2.dateGiven);
      return byDate != 0 ? byDate : a.$1.compareTo(b.$1);
    });
  return [for (final (_, dose) in indexed) dose];
}

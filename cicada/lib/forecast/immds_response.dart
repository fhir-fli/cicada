import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// CDC official vaccine group CVX codes.
///
/// Source: https://www2a.cdc.gov/vaccines/iis/iisstandards/vaccines.asp?rpt=vg
/// These are the "CVX for Vaccine Group" codes used in HL7 messages to identify
/// the vaccine group a forecast recommendation applies to. Public because the
/// HL7 version 2 reply (cicada_v2) names the vaccine group of each evaluated
/// dose with the same code (OBX 30956-7).
///
/// Every CDSi vaccine group has one; test/vaccine_group_cvx_test.dart checks
/// both against CDC's table (test/cdc_tables/VG.txt, downloaded 2026-12-27).
/// Chikungunya was missing until 2026-12-27, so its recommendations named no
/// vaccine and the version 2 reply opened its OBX set with no 30956-7.
const vaccineGroupCvx = <String, (String cvx, String display)>{
  'Chikungunya': ('317', 'Chikungunya live attenuated vaccine, 0.5 mL, PF'),
  'Cholera': ('26', 'cholera, unspecified formulation'),
  'COVID-19': ('213', 'SARS-COV-2 (COVID-19) vaccine, unspecified'),
  'Dengue': ('330', 'Dengue Fever, unspecified'),
  'DTaP/Tdap/Td': ('107', 'DTaP, unspecified formulation'),
  'Ebola': ('214', 'Ebola, unspecified'),
  'HepA': ('85', 'Hep A, unspecified formulation'),
  'HepB': ('45', 'Hep B, unspecified formulation'),
  'Hib': ('17', 'Hib, unspecified formulation'),
  'HPV': ('137', 'HPV, unspecified formulation'),
  'Influenza': ('88', 'influenza, unspecified formulation'),
  'Japanese Encephalitis': ('129', 'Japanese Encephalitis, unspecified'),
  'Meningococcal': ('108', 'meningococcal, unspecified formulation'),
  'Meningococcal B': ('164', 'meningococcal B, unspecified'),
  'MMR': ('03', 'MMR'),
  'Orthopoxvirus': ('325', 'vaccinia (smallpox, mpox), unspecified'),
  'Pneumococcal': ('152', 'Pneumococcal Conjugate, unspecified formulation'),
  'Polio': ('89', 'polio, unspecified formulation'),
  'Rabies': ('90', 'rabies, unspecified formulation'),
  'Rotavirus': ('122', 'rotavirus, unspecified formulation'),
  'RSV': ('304', 'RSV, unspecified'),
  'TBE': ('222', 'tick-borne encephalitis, unspecified'),
  'Typhoid': ('91', 'typhoid, unspecified formulation'),
  'Varicella': ('21', 'varicella'),
  'Yellow Fever': ('184', 'yellow fever, unspecified formulation'),
  'Zoster': ('188', 'zoster, unspecified formulation'),
};

/// SNOMED CT disease concept for each CDSi target disease: (code, display).
///
/// The display is SNOMED's preferred term, verbatim from tx.fhir.org $lookup
/// on 2026-09-06; the IG publisher reports anything else as "Wrong Display
/// Name" (9 errors on the forecast example). The CDSi antigen name goes in
/// CodeableConcept.text, not in the coding.
///
/// Codes follow hl7.fhir.us.immds 1.0.0 ValueSet/targetDisease where it has
/// the disease: Polio, Rotavirus and seasonal Influenza moved to
/// its concepts on 2026-09-06. Where it has none, the concept was found by
/// SNOMED search: Meningococcal B is the serogroup B disease concept (the
/// previous 860805006 was "Encephalomyelitis caused by Neisseria
/// meningitidis", a complication), and Orthopoxvirus is "Disease caused by
/// Orthopoxvirus" (the previous 359814004 was Mpox alone; the antigen also
/// covers smallpox). Kept against ImmDS: COVID-19 840539006 (ImmDS has only
/// the generic 186747009 Coronavirus infection), HPV 240532009 (ImmDS lists
/// cervical cancer and genital warts, which are outcomes, not the infection),
/// Ebola 37109004 (ImmDS has none).
const _diseaseSnomed = <String, (String, String)>{
  'Cholera': ('63650001', 'Cholera'),
  'COVID-19': ('840539006', 'COVID-19'),
  'Dengue': ('38362002', 'Dengue'),
  // Not ImmDS's 397428000 "Diphtheria": tx.fhir.org $lookup reports it
  // inactive in both the International (2025-02-01) and US (2025-09-01)
  // editions, checked 2026-09-07 for all 29 codes here; it was the only one.
  'Diphtheria': (
    '397430003',
    'Diphtheria caused by Corynebacterium diphtheriae',
  ),
  'Pertussis': ('27836007', 'Pertussis'),
  'Tetanus': ('76902006', 'Tetanus'),
  'Ebola': ('37109004', 'Ebola virus disease'),
  'HepA': ('40468003', 'Viral hepatitis, type A'),
  'HepB': ('66071002', 'Type B viral hepatitis'),
  'Hib': ('709410003', 'Haemophilus influenzae type b infection'),
  'HPV': ('240532009', 'Human papilloma virus infection'),
  'Influenza': ('719590007', 'Influenza caused by seasonal influenza virus'),
  'Japanese Encephalitis': ('52947006', 'Japanese encephalitis virus disease'),
  'Meningococcal': ('23511006', 'Meningococcal infectious disease'),
  'Meningococcal B': (
    '1354584007',
    'Meningococcal infectious disease caused by Neisseria meningitidis '
        'serogroup B',
  ),
  'Measles': ('14189004', 'Measles'),
  'Mumps': ('36989005', 'Mumps'),
  'Rubella': ('36653000', 'Rubella'),
  'Orthopoxvirus': ('414015000', 'Disease caused by Orthopoxvirus'),
  'Pneumococcal': ('16814004', 'Pneumococcal infectious disease'),
  'Polio': ('721764008', 'Infection caused by Human poliovirus'),
  'Rabies': ('14168008', 'Rabies'),
  'Rotavirus': ('415822001', 'Viral gastroenteritis caused by Rotavirus'),
  'RSV': ('55735004', 'Respiratory syncytial virus infection'),
  'TBE': ('712986001', 'Encephalitis caused by tick-borne encephalitis virus'),
  'Typhoid': ('4834000', 'Typhoid fever'),
  'Varicella': ('38907003', 'Varicella'),
  'Yellow Fever': ('16541001', 'Yellow fever'),
  'Zoster': ('4740000', 'Herpes zoster'),
};

/// Names CVX on any coding the caller left without a system.
///
/// A caller may send `vaccineCode` as a bare `<code value="45"/>`; FITS does.
/// R4 gives [ImmunizationEvaluation] no `vaccineCode`, so a reader wanting the
/// vaccine has to follow `immunizationEvent` to the [Immunization], and an
/// unlabelled coding cannot be recognised there as CVX. We resolved this dose's
/// antigens from CVX, so we name the system we already relied on. Fills a blank
/// only; never rewrites a system the caller supplied.
Immunization _withCvxSystem(Immunization immunization) => immunization.copyWith(
  vaccineCode: CodeableConcept(
    text: immunization.vaccineCode.text,
    coding: immunization.vaccineCode.coding
        ?.map(
          (c) => c.system == null
              ? c.copyWith(system: 'http://hl7.org/fhir/sid/cvx'.toFhirUri)
              : c,
        )
        .toList(),
  ),
);

/// Converts a [ForecastResult] into a FHIR [Parameters] resource conforming
/// to the ImmDS IG `$immds-forecast` operation output.
///
/// Output parameters:
///   - `evaluation` (0..*): [ImmunizationEvaluation] per dose per antigen
///   - `recommendation` (1..1): [ImmunizationRecommendation] with forecast
Parameters buildImmdsResponse(ForecastResult result) {
  final outParams = <ParametersParameter>[];

  // Echo each administered Immunization back as a top-level parameter.
  //
  // R4 gives ImmunizationEvaluation no vaccineCode, so a reader wanting the
  // vaccine must follow immunizationEvent to the Immunization. In an operation
  // response there is no server to fetch it from, and the ImmDS
  // OperationDefinition declares no output parameter for it, so a literal
  // `Immunization/<id>` reference resolves to nothing. Returning the resources
  // alongside the evaluations gives a resolver something to find.
  //
  // The parameter name mirrors the input parameter (`immunization`), since the
  // operation defines no output name to use.
  for (final immunization in result.patient.immunizations) {
    if (immunization.id == null) continue;
    // A caller may send vaccineCode as a bare code with no system; FITS does.
    // R4 gives ImmunizationEvaluation no vaccineCode, so a reader wanting the
    // vaccine has to follow immunizationEvent to here, and an unlabelled coding
    // cannot be recognised as CVX. We resolved this dose's antigens from CVX,
    // so name the system we already relied on. Fills a blank only; never
    // rewrites a system the caller supplied.
    outParams.add(
      ParametersParameter(
        name: 'immunization'.toFhirString,
        resource: _withCvxSystem(immunization),
      ),
    );
  }

  // Build ImmunizationEvaluation resources (one per evaluated dose per series)
  final evaluations = _buildEvaluations(result);
  for (final eval in evaluations) {
    outParams.add(
      ParametersParameter(name: 'evaluation'.toFhirString, resource: eval),
    );
  }

  // Doses whose dates cannot describe an administration, reported rather than
  // dropped.
  final outcome = _implausibleDoseOutcome(result);
  if (outcome != null) {
    outParams.add(
      ParametersParameter(name: 'outcome'.toFhirString, resource: outcome),
    );
  }

  // Build ImmunizationRecommendation resource (one per patient)
  final recommendation = _buildRecommendation(result);
  outParams.add(
    ParametersParameter(
      name: 'recommendation'.toFhirString,
      resource: recommendation,
    ),
  );

  return Parameters(parameter: outParams);
}

/// Reports doses that were left out because their dates cannot describe an
/// administration.
///
/// Returned as an `outcome` parameter rather than as evaluations. R4 makes
/// `ImmunizationEvaluation.targetDisease` 1..1, so an evaluation for a dose we
/// refused to evaluate would have to invent a disease, and `doseStatus` is a
/// clinical verdict this is not: we are not saying the dose does not count, we
/// are saying the record cannot be read as an administration. The Immunization
/// itself still travels back in its own parameter, so nothing is dropped.
OperationOutcome? _implausibleDoseOutcome(ForecastResult result) {
  final bad = result.patient.implausibleDoses;
  final issues = <OperationOutcomeIssue>[
    ..._sameDayIssues(result),
    ..._afterAssessmentIssues(result),
    ..._allergyToVerifyIssues(result),
    ..._clinicalNoteIssues(result),
  ];
  if (bad.isEmpty && issues.isEmpty) return null;

  final dob = result.patient.birthdate;

  issues.addAll(
    bad.map((entry) {
      final (String code, String detail) = switch (entry.reason) {
        ImplausibleDoseReason.beforeBirth => (
          'dose-before-birth',
          'The CVX ${entry.dose.cvx} dose dated '
              '${entry.dose.dateGiven} is before the patient date of birth '
              '$dob. It was not evaluated. Check the birth date, the '
              'administration date, and that the record belongs to this '
              'patient.',
        ),
      };
      // Shape taken from the published R4 examples, diffed both directions:
      // operationoutcome-example.json, -validationfail, -searchfail, -allok,
      // -exception and -break-the-glass. Every one carries the human sentence
      // in `details.text`, and break-the-glass carries a coding beside it, so
      // the code and the sentence travel together there. `diagnostics` in
      // their examples holds a technical location, not the message, so it is
      // left empty. `expression` points at the element at fault, as
      // -validationfail and -searchfail do.
      return OperationOutcomeIssue(
        severity: IssueSeverity.warning,
        // `value` is defined "An element or header value is invalid."
        // (issue-type CodeSystem, R4B valuesets.json, read 2026-09-21). The
        // older note here said fhir_r4 0.9.0 lacked `business-rule`; 0.12.0,
        // which this package resolves, has IssueType.businessRule. Which of
        // the two fits a dose before birth is not re-decided here.
        code: IssueType.value_,
        details: CodeableConcept(
          coding: <Coding>[
            Coding(
              system: '$_cicadaCs/data-integrity'.toFhirUri,
              code: code.toFhirCode,
            ),
          ],
          text: detail.toFhirString,
        ),
        expression: <FhirString>[_immunizationPath(entry.dose.doseId)],
      );
    }),
  );

  return OperationOutcome(issue: issues);
}

/// Notes each allergy record that is a candidate for a CDSi allergy
/// observation but records no severe allergic reaction.
///
/// OpenEvidence 2026-12-13 (cicada/CLAUDE.md): such a record is "possible,
/// verify", counted only where a clinician sees it and can override, never in
/// unattended forecasting. The forecast treats it as not met; this warning,
/// and the record's reference on each recommendation it bears on
/// ([_allergiesToVerify]), are how a clinician sees it.
List<OperationOutcomeIssue> _allergyToVerifyIssues(ForecastResult result) {
  final titles = <String, String>{
    for (final o
        in activeScheduleData.observations?.observation ??
            const <VaxObservation>[])
      if (o.observationCode != null)
        o.observationCode!: o.observationTitle ?? '',
  };
  final reasons = result.patient.verifyReasons;
  final entries = result.patient.observationsToVerify.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return <OperationOutcomeIssue>[
    for (final entry in entries)
      for (final source in entry.value)
        OperationOutcomeIssue(
          severity: IssueSeverity.warning,
          code: IssueType.informational,
          details: CodeableConcept(
            coding: <Coding>[
              Coding(
                system: '$_cicadaCs/clinical-check'.toFhirUri,
                code: _verifyIssueCode(reasons[(entry.key, source)]).toFhirCode,
              ),
              // The CDSi observation the record may meet, in the system the
              // observation ConceptMap targets.
              Coding(
                system: '$_cicadaCs/cdsi-observation-codes'.toFhirUri,
                code: entry.key.toFhirCode,
              ),
            ],
            text:
                '${_capitalized(recordName(source))} may meet CDSi '
                        'observation ${entry.key} "${titles[entry.key]}", but '
                        '${_verifyReasonsText(reasons[(entry.key, source)])}. '
                        'It was treated as not met. '
                        '${_lastSentence(entry.key)}'
                    .toFhirString,
          ),
          // The record at fault, as a FHIRPath into the request (R4
          // OperationOutcome.issue.expression is "A simple subset of
          // FHIRPath"), as the dose issues name theirs ([_immunizationPath]).
          // With the observation coding above, a reader can put the note
          // beside each recommendation it bears on, the ones listing the
          // same record in supportingPatientInformation for this observation
          // (OpenEvidence 2026-12-25, v2-reply-2026-12-25.md, 7: "Put 'verify
          // this allergy record' in every recommendation set the allergy
          // affects").
          expression: _requestPath(source.reference),
        ),
  ];
}

/// The last sentence of a record-to-verify warning, for an observation that
/// is evidence of immunity and for one that is a contraindication.
const _ifImmune =
    'If it is confirmed, the vaccine against that disease is not needed.';
const _ifContraindication =
    'Check it before giving a vaccine it would contraindicate.';

String _lastSentence(String observation) =>
    _immunityCodes().contains(observation) ? _ifImmune : _ifContraindication;

/// Why the record was left to verify, as the warning says it
/// ([VerifyReason]; each path is OpenEvidence's, 2026-12-13, cicada/CLAUDE.md).
/// Until 2026-12-25 every warning gave the first reason below: false for a
/// severe delayed reaction marked severe and for another aminoglycoside with
/// anaphylaxis ("records no severe allergic reaction"), and beside the point
/// for three more paths.
/// Several records with no id and the same display are one source; each of
/// their reasons is given, in the enum's order, so the warning does not
/// depend on the order the records arrived in.
String _verifyReasonsText(Set<VerifyReason>? reasons) {
  final sorted = [...?reasons]..sort((a, b) => a.index.compareTo(b.index));
  if (sorted.isEmpty) return _verifyReasonText(null);
  return sorted.map(_verifyReasonText).join('; or ');
}

String _verifyReasonText(VerifyReason? reason) => switch (reason) {
  VerifyReason.noSevereReaction =>
    'records no severe allergic reaction (anaphylaxis or an equivalent '
        'reaction, severity severe, or criticality high)',
  // Only the SNOMED CT code 24484000 counts as severe (codedRecordDecision);
  // a severity sent as text alone does not.
  VerifyReason.noSeverity =>
    'its code is not a severe reaction and it carries no coded severity of '
        'severe (SNOMED CT 24484000)',
  // The set is allergy_rules.dart severeDelayedReactions (policy
  // severe_delayed), each code with its SNOMED subtypes.
  VerifyReason.severeDelayedReaction =>
    'records a severe delayed reaction (Stevens-Johnson syndrome, toxic '
        'epidermal necrolysis, DRESS, acute generalized exanthematous '
        'pustulosis or vasculitis), which neither meets nor rules out this '
        'allergy',
  VerifyReason.otherAminoglycoside =>
    'records a severe reaction to an aminoglycoside no vaccine contains; a '
        'cross-reaction with this one is possible',
  VerifyReason.onlyNonAllergicReactions =>
    'it is recorded as an allergy, yet every reaction it lists is '
        'non-allergic',
  VerifyReason.unclassifiedReaction =>
    'it records no allergy or intolerance type, and its reaction cannot be '
        'classed as allergic or non-allergic',
  // OpenEvidence 2026-12-22 (oe_answers/v2-condition-codes-2026-12-22.md):
  // "possible, verify".
  VerifyReason.possibleMatch => 'its code is only a possible match for it',
  VerifyReason.illnessRecheck =>
    'it counts only on the date it was recorded, which has passed; confirm '
        'the illness has resolved',
  VerifyReason.illnessUndated =>
    'it has no date; confirm whether the illness is current',
  null => 'its record could not be classed',
};

/// The issue code of a record to verify: allergy-to-verify for an allergy
/// record's reasons, record-to-verify when every reason is a possible match
/// or a re-check, which are not about an allergy (hepatitis A disease, an
/// acute illness).
String _verifyIssueCode(Set<VerifyReason>? reasons) =>
    reasons != null &&
        reasons.isNotEmpty &&
        reasons.every(
          (r) =>
              r == VerifyReason.possibleMatch ||
              r == VerifyReason.illnessRecheck ||
              r == VerifyReason.illnessUndated,
        )
    ? 'record-to-verify'
    : 'allergy-to-verify';

/// The CDSi observations that are evidence of immunity (each antigen's
/// immunity clinical history), where a record to verify would stop a
/// recommendation rather than a contraindication.
Set<String> _immunityCodes() => {
  for (final ag in activeAntigenMap.values)
    for (final h in ag.immunity?.clinicalHistory ?? const <ClinicalHistory>[])
      ?h.guidelineCode,
};

/// The records to verify ([_allergyToVerifyIssues]) whose observation is a
/// contraindication of a vaccine group or vaccine in [vgf]'s series, or
/// evidence of immunity to its disease (hepatitis A disease to verify, on
/// the hepatitis A recommendation).
List<SupportingResource> _allergiesToVerify(
  VaccineGroupForecast vgf,
  VaxPatient patient,
) {
  if (patient.observationsToVerify.isEmpty) return const <SupportingResource>[];
  final codes = <String>{};
  for (final s in vgf.contributingSeries) {
    final ci = activeAntigenMap[s.targetDisease]?.contraindications;
    for (final c
        in ci?.vaccineGroup?.contraindication ??
            const <GroupContraindication>[]) {
      if (c.observationCode != null) codes.add(c.observationCode!);
    }
    for (final c
        in ci?.vaccine?.contraindication ?? const <VaccineContraindication>[]) {
      if (c.observationCode != null) codes.add(c.observationCode!);
    }
    for (final h
        in activeAntigenMap[s.targetDisease]?.immunity?.clinicalHistory ??
            const <ClinicalHistory>[]) {
      if (h.guidelineCode != null) codes.add(h.guidelineCode!);
    }
  }
  final refs = <SupportingResource>{
    for (final code in codes) ...?patient.observationsToVerify[code],
  };
  return refs.toList()..sort(
    (a, b) =>
        '${a.reference}|${a.display}'.compareTo('${b.reference}|${b.display}'),
  );
}

/// Notes each dose dated after the assessment date.
///
/// Information only: the dose was evaluated and counted like any other.
/// Evaluation anchors on the date administered (Logic Spec v4.6 section 3.3,
/// CONDSKIP-2); the assessment date governs forecasting, and "current date" is
/// only its assumed value when empty (Tables 6-4, 7-9). The note is there
/// because a forecast as of a date before a recorded dose usually means one of
/// the two dates was entered wrongly, and the caller should see that.
///
/// Severity `information` with code `informational`, as the published R4
/// example operationoutcome-example-allok.json pairs them.
/// The engine's notes for the clinician ([VaxPatient.clinicalNotes]): doses
/// not counted, pregnancy dating, partial doses to review. Each is a warning
/// with a code in the cicada clinical-check code system and the sentence in
/// details.text, as the allergy-to-verify issues are; `expression` names the
/// record when there is one.
///
/// The Tdap and RSV pregnancy notes are shown only while the series that
/// counts from observation 170 still owes a dose: after a dose, or once RSV
/// is not recommended (an earlier maternal dose, 1f "one-time dose"), the
/// reminder says nothing a clinician can act on.
List<OperationOutcomeIssue> _clinicalNoteIssues(ForecastResult result) => [
  for (final note in result.patient.clinicalNotes)
    if (switch (note.code) {
      'tdap-in-pregnancy' => _pregnancySeriesOwes(result, 'Pertussis'),
      // OpenEvidence 2026-12-22, A22-A23: "display as an MMR precaution",
      // so only while a measles series owes a dose.
      'mmr-thrombocytopenia-precaution' =>
        // Asked of the series the MMR forecast was made from
        // ([reportedSeries]), not of any measles series.
        reportedSeries(result).any(
          (s) => s.targetDisease == 'Measles' && s.shouldRecieveAnotherDose,
        ),
      // "Season: show it only when RSV vaccine is in season" (OpenEvidence
      // 2026-12-25). The same code carries 1c's third-trimester note, which
      // also asks for confirmation "before giving RSV vaccine"; out of season
      // no RSV vaccine is given, so it is hidden too (our reading).
      'confirm-gestational-age' =>
        // Also when another series' RSV dose is forecast for a patient
        // recorded as pregnant: until 2026-12-31 (pull request 119) the note
        // went missing there.
        (_pregnancySeriesOwes(result, 'RSV') ||
                (result.vaccineGroupForecasts['RSV'] ??
                        const <VaccineGroupForecast>[])
                    .any((f) => f.pregnancyCaution != null)) &&
            _rsvInSeason(result),
      _ => true,
    })
      OperationOutcomeIssue(
        severity: IssueSeverity.warning,
        code: IssueType.informational,
        details: CodeableConcept(
          coding: <Coding>[
            Coding(
              system: '$_cicadaCs/clinical-check'.toFhirUri,
              code: note.code.toFhirCode,
            ),
            // The observations the note concerns, so a reader can put it
            // with the vaccines sharing that antigen (OpenEvidence
            // 2026-12-25: "warn only for the implicated vaccine and others
            // sharing its antigen").
            for (final code in note.observations)
              Coding(
                system: '$_cicadaCs/cdsi-observation-codes'.toFhirUri,
                code: code.toFhirCode,
              ),
          ],
          text: note.text.toFhirString,
        ),
        // Each record as a FHIRPath into the request, as the other issues
        // name theirs (R4 OperationOutcome.issue.expression is "A simple
        // subset of FHIRPath"); the sentence no longer names it.
        expression: note.references.isEmpty
            ? null
            : [
                for (final r in note.references)
                  ..._requestPath(r) ?? [r.toFhirString],
              ],
      ),
];

/// Whether the assessment date falls in the maternal RSV series' season, CDSi's
/// seasonal recommendation on the dose counting from observation 170.
bool _rsvInSeason(ForecastResult result) {
  final on = result.patient.assessmentDate;
  for (final s
      in result.agMap['RSV']?.groups.values.expand((g) => g.series) ??
          const <VaxSeries>[]) {
    for (final dose in s.series.seriesDose ?? const <SeriesDose>[]) {
      final fromOnset =
          dose.preferableInterval?.any(
            (i) => i.fromRelevantObs?.code == onsetOfPregnancyObservation,
          ) ??
          false;
      final season = dose.seasonalRecommendation;
      if (!fromOnset || season == null) continue;
      final start = VaxDate.fromNullableString(season.startDate);
      final end = VaxDate.fromNullableString(season.endDate, true);
      return on >= start && on <= end;
    }
  }
  return true;
}

/// Whether a [disease] series that counts from observation 170 still owes
/// a dose.
///
/// Asked of the series the forecast was made from ([reportedSeries]), not of
/// any series of the antigen. Over CDC's 1,425 test cases the two never
/// differ (cicada/tool/note_gate_census.dart, 2026-12-30).
bool _pregnancySeriesOwes(ForecastResult result, String disease) =>
    reportedSeries(result).any(
      (s) =>
          s.targetDisease == disease &&
          s.shouldRecieveAnotherDose &&
          (s.series.seriesDose
                  ?.elementAtOrNull(s.targetDose)
                  ?.preferableInterval
                  ?.any(
                    (i) =>
                        i.fromRelevantObs?.code == onsetOfPregnancyObservation,
                  ) ??
              false),
    );

List<OperationOutcomeIssue> _afterAssessmentIssues(ForecastResult result) {
  final assessment = result.patient.assessmentDate;
  return result.patient.dosesAfterAssessment
      .map(
        (dose) => OperationOutcomeIssue(
          severity: IssueSeverity.information,
          code: IssueType.informational,
          details: CodeableConcept(
            coding: <Coding>[
              Coding(
                system: '$_cicadaCs/data-integrity'.toFhirUri,
                code: 'dose-after-assessment'.toFhirCode,
              ),
            ],
            text:
                'The CVX ${dose.cvx} dose dated ${dose.dateGiven} is '
                        'after the assessment date $assessment. It was '
                        'evaluated and counted. Check both dates if this was '
                        'not intended.'
                    .toFhirString,
          ),
          expression: <FhirString>[_immunizationPath(dose.doseId)],
        ),
      )
      .toList();
}

/// A FHIRPath naming the resource a `Type/id` reference points at in the
/// request, or null for any other reference.
List<FhirString>? _requestPath(String? reference) {
  final m = RegExp(r'^([A-Za-z]+)/([A-Za-z0-9\-.]{1,64})$')
      .firstMatch(reference ?? '');
  if (m == null) return null;
  return <FhirString>[
    'Parameters.parameter.resource.ofType(${m.group(1)})'
            ".where(id='${m.group(2)}')"
        .toFhirString,
  ];
}

String _capitalized(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// A FHIRPath naming one Immunization in the request.
FhirString _immunizationPath(String doseId) =>
    "Parameters.parameter.where(name='immunization').resource"
            ".ofType(Immunization).where(id='$doseId')"
        .toFhirString;

/// Two doses covering the same antigen on the same day.
///
/// Reported, never evaluated differently: both records may be real, and the
/// engine cannot tell a duplicated record from a second injection. Whatever the
/// second dose is worth, CDSi decides that by the ordinary rules — usually too
/// soon, but not always, since 180 of 1,135 minimum intervals in the supporting
/// data are zero days.
///
/// Matched on the ANTIGEN, not the product. Pediarix (CVX 110) and Pentacel
/// (CVX 120) are different codes that both carry diphtheria, tetanus, pertussis
/// and polio, so a check comparing CVX would miss the case that actually
/// happens on a ward. The engine already evaluates per antigen, so the two
/// doses sit side by side there.
List<OperationOutcomeIssue> _sameDayIssues(ForecastResult result) {
  final issues = <OperationOutcomeIssue>[];

  for (final antigen in result.agMap.values) {
    // One series per antigen is enough: every series of a group holds the same
    // administered doses, so reading them all would report each clash twice.
    // Only the administered doses and their dates are read, which every
    // series of the antigen shares; a dose counts here when any series
    // evaluated it. No series is chosen.
    final allSeries = antigen.groups.values.expand((g) => g.series).toList();
    final series = allSeries.firstOrNull;
    if (series == null) continue;
    final evaluated = {
      for (final s in allSeries)
        for (final dose in s.doses)
          if (dose.evalStatus != null) dose.doseId,
    };

    final byDate = <String, List<VaxDose>>{};
    for (final dose in series.doses) {
      if (!evaluated.contains(dose.doseId)) continue;
      (byDate['${dose.dateGiven}'] ??= <VaxDose>[]).add(dose);
    }

    for (final day in byDate.entries) {
      if (day.value.length < 2) continue;
      // The records are named in `expression`; the sentence, which a
      // clinician reads (and HL7 version 2 replies carry), names vaccines.
      final cvxs = day.value.map((d) => 'CVX ${d.cvx}').toSet().join(' and ');
      issues.add(
        OperationOutcomeIssue(
          severity: IssueSeverity.warning,
          code: IssueType.duplicate,
          details: CodeableConcept(
            coding: <Coding>[
              Coding(
                system: '$_cicadaCs/data-integrity'.toFhirUri,
                code: 'duplicate-same-day'.toFhirCode,
              ),
            ],
            text:
                '${day.value.length} doses covering ${antigen.targetDisease} '
                        'were administered on ${day.key}: $cvxs. Each is '
                        'evaluated on its own merits. If these are one '
                        'injection '
                        'recorded twice, or one product recorded alongside a '
                        'combination containing it, the duplicate should be '
                        'removed '
                        'rather than the patient revaccinated.'
                    .toFhirString,
          ),
          expression: day.value
              .map((d) => _immunizationPath(d.doseId))
              .toList(),
        ),
      );
    }
  }
  return issues;
}

/// Builds [ImmunizationEvaluation] resources from all evaluated doses across
/// all antigens and series.
///
/// One evaluation per administered dose, target disease and reported series
/// ([reportedEvaluations]).
List<ImmunizationEvaluation> _buildEvaluations(ForecastResult result) {
  final evaluations = <ImmunizationEvaluation>[];
  final patientRef =
      'Patient/${result.patient.patient.id ?? 'unknown'}'.toFhirString;

  // The series behind each vaccine group forecast (FORECASTVG-1, Table 8-14),
  // from [reportedEvaluations]: one evaluation per dose and series, each
  // naming its series. Never a series picked here.
  for (final reportedEvaluation in reportedEvaluations(result)) {
    final dose = reportedEvaluation.dose;
    final series = reportedEvaluation.series;
    final antigen = result.agMap[series.targetDisease]!;
    {
      {
        // One evaluation per (dose, target disease, reported series). R4
        // gives ImmunizationEvaluation a single targetDisease, so an MMR dose
        // takes three; and a patient with a standard and a risk forecast for
        // one disease has two series that may judge the dose differently
        // (Chapter 9), each reported under its own series name. The id names
        // the series group, so it means the same series in every reply: a
        // patient who gains a second forecast keeps the first one's ids.
        // Section 8.7 leaves one prioritized series to a series group, so
        // dose, disease and group are unique within a reply.

        evaluations.add(
          ImmunizationEvaluation(
            // The ImmDS example carries an id and a profile claim; we carried
            // neither. A consumer that indexes resources by id had nothing to
            // index.
            id: evaluationId(
              dose.doseId,
              antigen.targetDisease,
              series.seriesGroupKey,
            ).toFhirId,
            meta: FhirMeta(
              profile: <FhirCanonical>[
                'http://hl7.org/fhir/us/immds/StructureDefinition/immds-immunizationevaluation'
                    .toFhirCanonical,
              ],
            ),
            status: ImmunizationEvaluationStatusCodes.completed,
            patient: Reference(reference: patientRef),
            // R4: "The date the evaluation of the vaccine administration event
            // was performed" — the assessment date, not the date of the dose.
            // The ImmDS example agrees: date 2020-05-26 against an immunization
            // that occurred 2020-04-28.
            //
            // Measured against NIST FITS 1.4.6: FITS only builds an evaluation
            // candidate when this field equals the dose's administration date.
            // We ran it both ways. Under the dose date every event produced a
            // `[CHECKING AGAINST]` line; under the assessment date events with
            // doses before it produced none. But the candidate FITS then builds
            // carries no vaccine either way, so it matches nothing and the
            // score
            // is 0% under both. The deviation buys nothing, so we send what the
            // specification and the published example say.
            date: result.patient.assessmentDate.toFhirDateTime(),
            targetDisease: _evalTargetDisease(antigen.targetDisease),
            // Literal reference, as all four R4 ImmunizationEvaluation examples
            // use (`Immunization/example`); none uses a fragment. The
            // Immunization it names travels back as its own top-level
            // `immunization` parameter, so the reference resolves within the
            // response.
            //
            // A contained Immunization reached by `#fragment` was tried against
            // NIST FITS 1.4.6 with the date filter satisfied, so the candidate
            // was genuinely built, and the candidate's vaccine was still null.
            // Neither route reaches FITS, so we send the example's form.
            immunizationEvent: Reference(
              reference: 'Immunization/${dose.doseId}'.toFhirString,
            ),
            doseStatus: _mapDoseStatus(dose.evalStatus!),
            // R4 types doseStatusReason 0..*, and CDSi Table 6-31 can set
            // several reasons on one dose. VaxDose.evalReasons is the full set
            // the evaluation worked out, and the suites assert against it; we
            // used to emit only the singular evalReason, so the caller saw one
            // of them. Send all of them, primary first.
            doseStatusReason: () {
              final reasons = <EvalReason>[
                if (dose.evalReason != null) dose.evalReason!,
                ...dose.evalReasons.where((r) => r != dose.evalReason),
              ];
              return reasons.isEmpty
                  ? null
                  : reasons.map(_mapDoseStatusReason).toList();
            }(),
            series: series.series.seriesName?.toFhirString,
            doseNumberPositiveInt: dose.targetDoseSatisfied >= 0
                ? (dose.targetDoseSatisfied + 1).toFhirPositiveInt
                : null,
            // seriesDoses[x] is a count. The ImmDS example uses
            // seriesDosesPositiveInt; we were sending seriesDosesString, a
            // different choice element, so a reader looking for the integer
            // found nothing. positiveInt cannot be 0, so omit when there are
            // no doses defined.
            seriesDosesPositiveInt: (series.series.seriesDose?.length ?? 0) > 0
                ? series.series.seriesDose!.length.toFhirPositiveInt
                : null,
            extension_: <FhirExtension?>[
              _versionExt(),
              if (series.evaluatedTargetDose[dose.targetDoseSatisfied] != null)
                _targetDoseStatusExt(
                  series.evaluatedTargetDose[dose.targetDoseSatisfied]!,
                ),
              _evaluationDetailExt(dose),
            ].whereType<FhirExtension>().toList(),
          ),
        );
      }
    }
  }

  return evaluations;
}

/// The id of the evaluation of dose [doseId] for [disease] by the series of
/// series group [seriesGroup]: `eval-<dose>-<disease>-g<group>`.
///
/// R4B's `id` type is `[A-Za-z0-9\-\.]{1,64}` (hl7.fhir.r4b.core 4.3.0,
/// StructureDefinition-id.json). An Immunization id may itself run to 64
/// characters, and a sender's may carry characters the type does not allow
/// (CDC's test cases use '_'), so when the readable form is not a valid id
/// the dose id is replaced by a short digest of it. Two doses get the same
/// digest about once in 4 x 10^15 pairs.
String evaluationId(String doseId, String disease, String seriesGroup) {
  final tail = '${_idToken(disease)}-g${_idToken(seriesGroup)}';
  final readable = 'eval-$doseId-$tail';
  if (_fhirId.hasMatch(readable)) return readable;
  final short = 'eval-${_digest(doseId)}-$tail';
  return _fhirId.hasMatch(short) ? short : 'eval-${_digest('$doseId|$tail')}';
}

final _fhirId = RegExp(r'^[A-Za-z0-9\-.]{1,64}$');

/// A 52-bit digest of [text] in base 36. Two polynomial hashes whose
/// intermediate products stay under 2^53, so the compiled web page (JavaScript
/// numbers) gives the same id as the server.
String _digest(String text) {
  var a = 7;
  var b = 11;
  for (final unit in text.codeUnits) {
    a = (a * 31337 + unit) % 67108859;
    b = (b * 65599 + unit) % 67108837;
  }
  return '${a.toRadixString(36)}${b.toRadixString(36)}';
}

/// A target disease name as a FHIR id token: lower case, non-alphanumerics
/// collapsed to '-'. FHIR ids allow [A-Za-z0-9-.] only, and disease names
/// carry spaces ('Meningococcal B') and hyphens ('COVID-19').
String _idToken(String name) => name
    .toLowerCase()
    .replaceAll(RegExp('[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

/// A CVX [CodeableConcept]: the code system's own display on the coding,
/// CDC's description (if any) as the text. A code the CVX release does not
/// carry keeps the description as its display, so nothing is lost.
CodeableConcept _cvxConcept(String cvx, String? description) {
  final display = cvxDisplays[cvx] ?? description;
  return CodeableConcept(
    coding: [
      Coding(
        system: 'http://hl7.org/fhir/sid/cvx'.toFhirUri,
        code: cvx.toFhirCode,
        display: display?.toFhirString,
      ),
    ],
    text: description?.toFhirString,
  );
}

/// The vaccine recommendation category of one contributing series, as an
/// extension: `series` (the Best Patient Series name), `category` (a coding
/// from CodeSystem/vaccine-recommendation-category with CDC's text as the
/// display), and one `material` URL per link CDC gives for it.
FhirExtension? _recommendationCategoryExt(VaxSeries s, VaxPatient patient) {
  final antigen = activeAntigenMap[s.targetDisease];
  final seriesName = s.series.seriesName;
  if (antigen == null || seriesName == null) return null;
  final codes = (patient.observations.observation ?? const <VaxObservation>[])
      .map((o) => o.observationCode)
      .whereType<String>()
      .toSet();
  final r = determineVaccineRecommendationCategory(
    antigen: antigen,
    seriesName: seriesName,
    status: s.seriesStatus,
    // targetDose indexes seriesDose; CDC numbers doses from 1.
    forecastTargetDoseNumber: s.targetDose + 1,
    birthdate: patient.birthdate,
    assessmentDate: patient.assessmentDate,
    patientObservationCodes: codes,
    seriesIndications: s.series.indication ?? const <Indication>[],
  );
  if (r == null) return null;
  final code = switch (r.category.toUpperCase()) {
    'ROUTINE' => 'routine',
    'HIGH-RISK' => 'high-risk',
    'SCDM' => 'scdm',
    _ => r.category.toLowerCase(),
  };
  return FhirExtension(
    url: 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/vaccine-recommendation-category-ext'
        .toFhirUri,
    extension_: [
      FhirExtension(
        url: 'series'.toFhirUri,
        valueString: seriesName.toFhirString,
      ),
      FhirExtension(
        url: 'category'.toFhirUri,
        valueCodeableConcept: CodeableConcept(
          coding: [
            Coding(
              system: 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/vaccine-recommendation-category'
                  .toFhirUri,
              code: code.toFhirCode,
              display: r.category.toFhirString,
            ),
          ],
        ),
      ),
      for (final url in r.material)
        FhirExtension(url: 'material'.toFhirUri, valueUrl: url.toFhirUrl),
    ],
  );
}

/// Returns a [CodeableConcept] for evaluation targetDisease.
///
/// SNOMED disease codes only.
///
/// R4 defines targetDisease as "the vaccine preventable **disease** the dose is
/// being evaluated against". Its example binding is
/// ValueSet/immunization-evaluation-target-disease, and the ImmDS binding is 43
/// SNOMED disease concepts. Neither contains a CVX code, because a CVX names a
/// vaccine, not a disease.
///
/// This used to emit the vaccine GROUP CVX here, first. That was wrong twice
/// over: it put a vaccine code in a disease element, and the group code is not
/// the product administered. A child given TriHibit (CVX 50) had an evaluation
/// reading CVX 107 "DTaP, unspecified formulation" and CVX 17 "Hib,
/// unspecified", so no reader could tell what was actually given. The product
/// CVX now travels on the contained Immunization, which is the only element
/// R4 gives it, so there is nothing left for a CVX to do here.
CodeableConcept _evalTargetDisease(String targetDisease) {
  final codings = <Coding>[];
  final snomed = _diseaseSnomed[targetDisease];
  // No CVX here. R4 defines this as the vaccine preventable DISEASE, and
  // both the R4 and ImmDS bindings are SNOMED disease concepts with no CVX
  // in them. A CVX was put here first to feed NIST FITS, which reads
  // `targetDisease.getCoding().get(0).getCode()` as a CVX number; measured,
  // it changed no FITS result, so a vaccine code in a disease element is all
  // it bought.
  if (snomed != null) {
    codings.add(
      Coding(
        system: 'http://snomed.info/sct'.toFhirUri,
        code: snomed.$1.toFhirCode,
        display: snomed.$2.toFhirString,
      ),
    );
  }
  return CodeableConcept(
    coding: codings.isNotEmpty ? codings : null,
    text: targetDisease.toFhirString,
  );
}

/// Builds the [ImmunizationRecommendation] resource from vaccine group
/// forecasts.
ImmunizationRecommendation _buildRecommendation(ForecastResult result) {
  final patientRef =
      'Patient/${result.patient.patient.id ?? 'unknown'}'.toFhirString;
  final assessmentDate = result.patient.assessmentDate;
  // VaxDate extends DateTime, so completed years is the year difference less
  // one when the birthday has not come round yet in the assessment year.
  final dob = result.patient.birthdate;
  final ageInYears =
      assessmentDate.year -
      dob.year -
      ((assessmentDate.month < dob.month ||
              (assessmentDate.month == dob.month &&
                  assessmentDate.day < dob.day))
          ? 1
          : 0);
  final recommendations = <ImmunizationRecommendationRecommendation>[];

  // A vaccine group can carry more than one forecast: FORECASTVG-1 scopes a
  // forecast to a series group, and a group may hold both a standard and a risk
  // series group. Each becomes its own recommendation.
  for (final vgf in result.vaccineGroupForecasts.values.expand((l) => l)) {
    final dateCriteria = <ImmunizationRecommendationDateCriterion>[];

    // Earliest date (LOINC 30981-5)
    if (vgf.earliestDate != null && !_isSentinel(vgf.earliestDate!)) {
      dateCriteria.add(
        ImmunizationRecommendationDateCriterion(
          code: CodeableConcept(
            coding: [
              Coding(
                system: 'http://loinc.org'.toFhirUri,
                code: '30981-5'.toFhirCode,
                display: 'Earliest date to give'.toFhirString,
              ),
            ],
          ),
          value: vgf.earliestDate!.toFhirDateTime(),
        ),
      );
    }

    // Recommended date (LOINC 30980-7)
    if (vgf.recommendedDate != null && !_isSentinel(vgf.recommendedDate!)) {
      dateCriteria.add(
        ImmunizationRecommendationDateCriterion(
          code: CodeableConcept(
            coding: [
              Coding(
                system: 'http://loinc.org'.toFhirUri,
                code: '30980-7'.toFhirCode,
                display: 'Date vaccine due'.toFhirString,
              ),
            ],
          ),
          value: vgf.recommendedDate!.toFhirDateTime(),
        ),
      );
    }

    // Past due date (LOINC 59778-1)
    if (vgf.pastDueDate != null && !_isSentinel(vgf.pastDueDate!)) {
      dateCriteria.add(
        ImmunizationRecommendationDateCriterion(
          code: CodeableConcept(
            coding: [
              Coding(
                system: 'http://loinc.org'.toFhirUri,
                code: '59778-1'.toFhirCode,
                display: 'Date when overdue for immunization'.toFhirString,
              ),
            ],
          ),
          value: vgf.pastDueDate!.toFhirDateTime(),
        ),
      );
    }

    // Latest date (LOINC 59777-3)
    if (vgf.latestDate != null && !_isSentinel(vgf.latestDate!)) {
      dateCriteria.add(
        ImmunizationRecommendationDateCriterion(
          code: CodeableConcept(
            coding: [
              Coding(
                system: 'http://loinc.org'.toFhirUri,
                code: '59777-3'.toFhirCode,
                display: 'Latest date to give immunization'.toFhirString,
              ),
            ],
          ),
          value: vgf.latestDate!.toFhirDateTime(),
        ),
      );
    }

    // Build targetDisease with SNOMED coding for each antigen in the group
    final diseaseCodings = <Coding>[];
    for (final antigenName in vgf.antigenNames) {
      final snomed = _diseaseSnomed[antigenName];
      if (snomed != null) {
        diseaseCodings.add(
          Coding(
            system: 'http://snomed.info/sct'.toFhirUri,
            code: snomed.$1.toFhirCode,
            display: snomed.$2.toFhirString,
          ),
        );
      }
    }

    // vaccineCode is 0..*, bound extensible to US Core CVX. The group code
    // says "some Hep A"; the engine also worked out which products actually
    // satisfy the next target dose (preferableVaccine with
    // forecastVaccineType = Y), and those were being discarded. Group code
    // first, then each specific product.
    // Coding.display is always the CVX code system's own display
    // (generated_files/cvx_displays.dart); the IG publisher validates it and
    // reports anything else as "Wrong Display Name". CDC's short product name
    // ("PCV15") and the hand-written group name go in CodeableConcept.text.
    final vaccineCodeList = <CodeableConcept>[];
    final groupCvx = vaccineGroupCvx[vgf.vaccineGroupName];
    if (groupCvx != null) {
      vaccineCodeList.add(_cvxConcept(groupCvx.$1, groupCvx.$2));
    }
    for (var i = 0; i < vgf.forecastCvxCodes.length; i++) {
      final cvx = vgf.forecastCvxCodes[i];
      if (groupCvx != null && cvx == groupCvx.$1) continue;
      final description = i < vgf.forecastVaccineDescriptions.length
          ? vgf.forecastVaccineDescriptions[i]
          : null;
      vaccineCodeList.add(_cvxConcept(cvx, description));
    }

    // contraindicatedVaccineCode is 0..*, same binding. The series removed
    // these products because a vaccine contraindication applied to this
    // patient; saying which ones is the difference between "contraindicated"
    // and a clinician knowing what not to give.
    final contraindicatedList = vgf.contraindicatedCvxCodes
        .map((cvx) => _cvxConcept(cvx, null))
        .toList();

    // Determine due vs overdue for Not Complete status
    final isOverdue =
        vgf.status == SeriesStatus.notComplete &&
        vgf.pastDueDate != null &&
        !_isSentinel(vgf.pastDueDate!) &&
        assessmentDate.isAfter(vgf.pastDueDate!);

    recommendations.add(
      ImmunizationRecommendationRecommendation(
        targetDisease: CodeableConcept(
          coding: diseaseCodings.isNotEmpty ? diseaseCodings : null,
          text: vgf.vaccineGroupName.toFhirString,
        ),
        vaccineCode: vaccineCodeList.isNotEmpty ? vaccineCodeList : null,
        contraindicatedVaccineCode: contraindicatedList.isNotEmpty
            ? contraindicatedList
            : null,
        forecastStatus: _mapForecastStatus(
          vgf.status,
          isOverdue: isOverdue,
          reason: vgf.forecastReason,
        ),
        // Why the engine forecast this. The reason was computed on the series
        // and thrown away, so a reader saw "Not Complete, due <date>" with no
        // statement of why, and "Immune" with no statement of what made the
        // patient immune.
        // 0..*, so the series' own reason and the shared-decision qualifier can
        // both travel: a series can be Not Complete AND recommended only by
        // shared clinical decision-making.
        forecastReason: () {
          final reasons = <CodeableConcept>[
            // FORECASTVG-7: every contained series forecast's reason.
            for (final reason in vgf.forecastReasons)
              _mapForecastReason(reason),
            if (_isSharedDecisionSeries(vgf, ageInYears))
              _mapForecastReason(ForecastReason.sharedClinicalDecisionMaking),
          ];
          return reasons.isEmpty ? null : reasons;
        }(),
        dateCriterion: dateCriteria.isNotEmpty ? dateCriteria : null,
        // 🛑 doseNumberString, deliberately, do not "fix" this to positiveInt.
        //
        // R4 types this element `doseNumber[x] : positiveInt|string`, so BOTH
        // are conformant, and HL7's examples are explicitly "not a normative
        // part of the specification". Switching to doseNumberPositiveInt was
        // measured against NIST FITS as the ONLY change in a run: every
        // criterion went from scoring to 0%, including Series Status and the
        // dates, so FITS stops reading the recommendation entirely. Reverting
        // it
        // alone restored the scores.
        // The engine gives a number only when a dose is due. That includes a
        // Contraindicated DTaP/Tdap/Td whose diphtheria and tetanus are due.
        doseNumberString: vgf.doseNumber?.toString().toFhirString,
        // description is 0..1 and unbound. The CDSi supporting data carries
        // administrative guidance per series, which the engine accumulated and
        // never sent. It is written for the person giving the vaccine, so it
        // leads; the antigen list follows it.
        description: () {
          final parts = <String>[
            if (vgf.administrativeGuidance != null &&
                vgf.administrativeGuidance!.isNotEmpty)
              vgf.administrativeGuidance!,
            if (vgf.antigenNames.length > 1)
              'Antigens: ${vgf.antigenNames.join(", ")}',
          ];
          return parts.isEmpty ? null : parts.join('\n').toFhirString;
        }(),
        // The series group this forecast is scoped to (CDSi FORECASTVG-1).
        // Core element: "One possible path to achieve presumed immunity against
        // a disease - within the context of an authority."
        // Only when there genuinely is one series. A multi-antigen group blends
        // several, and `series` is 0..1 and means a path to immunity, not a
        // category — the series GROUP name does not belong here. The coded
        // standard/risk distinction is carried by the extension below instead.
        series: vgf.seriesName?.toFhirString,
        // The patient information that made this series apply: the Condition or
        // Observation carrying the risk indication (CDSi Table 5-4). "Patient
        // Information that supports the status and recommendation."
        //
        // An allergy record to verify (OpenEvidence 2026-12-13) follows: it
        // bears on this recommendation, since met it would contraindicate a
        // vaccine here, and the outcome parameter says why it is listed.
        supportingPatientInformation: () {
          // A set: one record can be met by one of its codes and be left to
          // verify for another.
          final refs = <SupportingResource>{
            ...vgf.supportingReferences,
            ..._allergiesToVerify(vgf, result.patient),
          };
          return refs.isEmpty
              ? null
              : refs
                    .map(
                      (r) => Reference(
                        reference: r.reference?.toFhirString,
                        display: r.display?.toFhirString,
                      ),
                    )
                    .toList();
        }(),
        // Which pathway this recommendation describes. A vaccine group can
        // yield both a standard and a risk recommendation for the same target
        // disease,
        // and nothing in core FHIR or the US ImmDS IG distinguishes them.
        extension_: <FhirExtension?>[
          _versionExt(),
          _dosesRemainingExt(vgf),
          // The series group this forecast is scoped to (FORECASTVG-1).
          // `series` 0..1 already names the series; core FHIR has nowhere
          // for the group,
          // and it was computed and dropped.
          if (vgf.seriesGroupName != null)
            FhirExtension(
              url: 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/series-group-ext'
                  .toFhirUri,
              valueString: vgf.seriesGroupName!.toFhirString,
            ),
          // Which antigens in this group actually need the dose. A
          // multi-antigen group forecasts as one recommendation, so without
          // this the caller cannot tell whether all of MMR is due or only
          // the measles component.
          for (final String antigenName in vgf.antigensNeedingDose)
            FhirExtension(
              url: 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/antigen-needing-dose-ext'
                  .toFhirUri,
              valueString: antigenName.toFhirString,
            ),
          for (final VaxSeries s in vgf.contributingSeries) _seriesDetailExt(s),
          // CDC's vaccine recommendation category (Routine, High-Risk,
          // SCDM),
          // decided per Best Patient Series after the forecast, from the
          // "Vaccine Recommendation Category" worksheet new in 4.65. One
          // extension per contributing series that has a category; a series
          // that is not Not Complete, or matches no row, has none.
          for (final VaxSeries s in vgf.contributingSeries)
            _recommendationCategoryExt(s, result.patient),
          FhirExtension(
            url: 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition/series-type-ext'
                .toFhirUri,
            valueCodeableConcept: CodeableConcept(
              coding: [
                Coding(
                  system:
                      'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/series-type'
                          .toFhirUri,
                  code: (vgf.isRiskForecast ? 'risk' : 'standard').toFhirCode,
                  display:
                      (vgf.isRiskForecast ? 'Risk' : 'Standard').toFhirString,
                ),
              ],
            ),
          ),
        ].whereType<FhirExtension>().toList(),
      ),
    );
  }

  return ImmunizationRecommendation(
    patient: Reference(reference: patientRef),
    date: assessmentDate.toFhirDateTime(),
    recommendation: recommendations,
  );
}

/// Maps [EvalStatus] to the FHIR dose status CodeableConcept.
///
/// Uses two coding layers:
/// 1. HL7 THO: `http://terminology.hl7.org/CodeSystem/immunization-evaluation-dose-status`
///    Codes: valid, notvalid
/// 2. Cicada IG (extraneous only): `http://fhirfli.dev/fhir/ig/cicada/CodeSystem/EvalStatus`
///    Code: extraneous — no standard exists for this status
///
/// Sub-standard maps to `notvalid` (FHIR's `isSubpotent` on the input
/// Immunization covers the potency distinction).
CodeableConcept _mapDoseStatus(EvalStatus status) {
  const hl7System =
      'http://terminology.hl7.org/CodeSystem/immunization-evaluation-dose-status';
  const cicadaSystem =
      'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/EvalStatus';

  final hl7Code = status == EvalStatus.valid ? 'valid' : 'notvalid';
  final hl7Display = status == EvalStatus.valid ? 'Valid' : 'Not Valid';

  final codings = <Coding>[
    Coding(
      system: hl7System.toFhirUri,
      code: hl7Code.toFhirCode,
      display: hl7Display.toFhirString,
    ),
  ];

  // Add Cicada-specific code for extraneous (no standard equivalent)
  if (status == EvalStatus.extraneous) {
    codings.add(
      Coding(
        system: cicadaSystem.toFhirUri,
        code: 'extraneous'.toFhirCode,
        display: 'Extraneous'.toFhirString,
      ),
    );
  }

  return CodeableConcept(coding: codings);
}

/// Maps [EvalReason] to a FHIR dose status reason CodeableConcept.
///
/// Uses the ImmDS CodeSystem:
/// `http://hl7.org/fhir/us/immds/CodeSystem/StatusReason`
CodeableConcept _mapDoseStatusReason(EvalReason reason) {
  const system = 'http://hl7.org/fhir/us/immds/CodeSystem/StatusReason';
  final (String code, String display) = switch (reason) {
    EvalReason.expired => ('expired', 'Expired Product'),
    EvalReason.ageTooOld => ('tooold', 'Too Old'),
    EvalReason.ageTooYoung => ('tooyoung', 'Too Young'),
    EvalReason.inadvertentVaccine => ('inappropriate', 'Inappropriate Vaccine'),
    EvalReason.notPreferableOrAllowable => (
      'inappropriate',
      'Not a Preferable or Allowable Vaccine',
    ),
    EvalReason.notRecommendedVolume => ('quantity', 'Quantity'),
    EvalReason.partialDose => ('quantity', 'Partial Dose'),
    EvalReason.coldChainBreak => ('storage', 'Cold Chain Break'),
    EvalReason.recall => ('recall', 'Manufacturer Recall'),
    EvalReason.adverseStorage => ('storage', 'Adverse Storage'),
    EvalReason.intervalTooShort => ('toosoon', 'Too Soon'),
    EvalReason.liveVirusConflict => ('productconflict', 'Product Conflict'),
    EvalReason.seriesAlreadyCompleted => (
      'notevaluated',
      'Series Already Completed',
    ),
    EvalReason.noDateGiven => ('notevaluated', 'No Date Given'),
    EvalReason.noCvx => ('notevaluated', 'No CVX Code'),
  };

  return CodeableConcept(
    coding: [
      Coding(
        system: system.toFhirUri,
        code: code.toFhirCode,
        display: display.toFhirString,
      ),
    ],
  );
}

const _cicadaSd = 'http://fhirfli.dev/fhir/ig/cicada/StructureDefinition';
const _cicadaCs = 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem';

/// A date sub-extension, dropped when the date is absent or a sentinel.
FhirExtension? _dateExt(String url, VaxDate? date) =>
    date == null || _isSentinel(date)
    ? null
    : FhirExtension(url: url.toFhirUri, valueDateTime: date.toFhirDateTime());

/// The CDSi target dose status this dose satisfied.
///
/// Chapter 6 evaluates each administered dose against a target dose and
/// records satisfied, not satisfied, or skipped. Only `doseNumber` derived
/// from it was leaving, so a skipped target dose and a satisfied one read the
/// same to a caller.
FhirExtension _targetDoseStatusExt(TargetDoseStatus status) {
  final code = switch (status) {
    TargetDoseStatus.satisfied => 'satisfied',
    TargetDoseStatus.skipped => 'skipped',
    TargetDoseStatus.notSatisfied => 'not-satisfied',
  };
  return FhirExtension(
    url: '$_cicadaSd/target-dose-status-ext'.toFhirUri,
    valueCodeableConcept: CodeableConcept(
      coding: <Coding>[
        Coding(
          system: '$_cicadaCs/target-dose-status'.toFhirUri,
          code: code.toFhirCode,
          display: status.toString().toFhirString,
        ),
      ],
    ),
  );
}

/// The Chapter 6 sub-step outcomes behind a dose's evaluation.
///
/// `doseStatusReason` carries the coded reasons, of which there are fifteen.
/// The engine knows more than that: which of age, interval, conflict or
/// vaccine choice passed, and for the ones that failed, which rule failed.
/// Returns null when the evaluation recorded nothing beyond the status.
FhirExtension? _evaluationDetailExt(VaxDose dose) {
  FhirExtension boolExt(String url, bool value) =>
      FhirExtension(url: url.toFhirUri, valueBoolean: value.toFhirBoolean);
  FhirExtension codeExt(String url, String value) =>
      FhirExtension(url: url.toFhirUri, valueString: value.toFhirString);

  final parts = <FhirExtension>[
    if (dose.inadvertent) boolExt('inadvertent', true),
    if (dose.validAgeReason != null)
      codeExt('validAgeReason', dose.validAgeReason!.toString()),
    if (dose.preferredInterval != null)
      boolExt('preferredInterval', dose.preferredInterval!),
    if (dose.preferredIntervalReason != null)
      codeExt(
        'preferredIntervalReason',
        dose.preferredIntervalReason!.toString(),
      ),
    if (dose.allowedInterval != null)
      boolExt('allowedInterval', dose.allowedInterval!),
    if (dose.allowedIntervalReason != null)
      codeExt('allowedIntervalReason', dose.allowedIntervalReason!.toString()),
    if (dose.conflict != null) boolExt('conflict', dose.conflict!),
    if (dose.conflictReason != null)
      codeExt('conflictReason', dose.conflictReason!),
    if (dose.preferredVaccine != null)
      boolExt('preferredVaccine', dose.preferredVaccine!),
    if (dose.preferredVaccineReason != null)
      codeExt(
        'preferredVaccineReason',
        dose.preferredVaccineReason!.toString(),
      ),
    if (dose.allowedVaccine != null)
      boolExt('allowedVaccine', dose.allowedVaccine!),
    if (dose.allowedVaccineReason != null)
      codeExt('allowedVaccineReason', dose.allowedVaccineReason!.toString()),
  ];

  return parts.isEmpty
      ? null
      : FhirExtension(
          url: '$_cicadaSd/evaluation-detail-ext'.toFhirUri,
          extension_: parts,
        );
}

/// One contributing series: its own status, its own four dates, and the
/// component dates that produced them.
///
/// A vaccine group forecast reports the aggregate. Everything here was worked
/// out per series and then merged away, so "due 2027-03-01" arrived with no
/// way to see whether age or interval drove it, and a group covered by several
/// series reported one answer for all of them.
FhirExtension _seriesDetailExt(VaxSeries series) {
  final parts = <FhirExtension?>[
    if (series.series.seriesName != null)
      FhirExtension(
        url: 'seriesName'.toFhirUri,
        valueString: series.series.seriesName!.toFhirString,
      ),
    if (series.series.selectSeries?.seriesGroupName != null)
      FhirExtension(
        url: 'seriesGroupName'.toFhirUri,
        valueString: series.series.selectSeries!.seriesGroupName!.toFhirString,
      ),
    FhirExtension(
      url: 'seriesType'.toFhirUri,
      valueString:
          (series.series.seriesType == SeriesType.risk ? 'risk' : 'standard')
              .toFhirString,
    ),
    FhirExtension(
      url: 'status'.toFhirUri,
      valueCodeableConcept: _mapForecastStatus(
        series.seriesStatus,
        reason: series.forecastReason,
      ),
    ),
    if (series.targetDose > 0)
      FhirExtension(
        url: 'targetDoseNumber'.toFhirUri,
        valuePositiveInt: series.targetDose.toFhirPositiveInt,
      ),
    _dateExt('earliestDate', series.candidateEarliestDate),
    _dateExt('recommendedDate', series.adjustedRecommendedDate),
    _dateExt('pastDueDate', series.adjustedPastDueDate),
    _dateExt('latestDate', series.latestDate),
    _dateExt('minimumAgeDate', series.minimumAgeDate),
    _dateExt('maximumAgeDate', series.maximumAgeDate),
    _dateExt('earliestRecommendedAgeDate', series.earliestRecommendedAgeDate),
    _dateExt('latestRecommendedAgeDate', series.latestRecommendedAgeDate),
    _dateExt(
      'earliestRecommendedIntervalDate',
      series.earliestRecommendedIntervalDate,
    ),
    _dateExt(
      'latestRecommendedIntervalDate',
      series.latestRecommendedIntervalDate,
    ),
    _dateExt(
      'seasonalRecommendationStartDate',
      series.seasonalRecommendationStartDate,
    ),
  ];

  return FhirExtension(
    url: '$_cicadaSd/series-detail-ext'.toFhirUri,
    extension_: parts.whereType<FhirExtension>().toList(),
  );
}

/// Stamps the engine and the supporting-data release onto a response resource.
///
/// A forecast is a function of both, and a stored response that names neither
/// cannot be traced back to what produced it. ICE does the same with
/// `dataSourceType`. Parameters is not a DomainResource and carries no
/// extension, so the stamp goes on each evaluation and on the recommendation.
FhirExtension _versionExt() => FhirExtension(
  url: '$_cicadaSd/engine-version-ext'.toFhirUri,
  extension_: <FhirExtension>[
    FhirExtension(
      url: 'engine'.toFhirUri,
      valueString: 'cicada/$cicadaEngineVersion'.toFhirString,
    ),
    FhirExtension(
      url: 'supportingData'.toFhirUri,
      valueString: 'CDSi $cdsiSupportingDataVersion'.toFhirString,
    ),
  ],
);

/// Doses left in the series after the one being forecast.
///
/// ICE returns a number of doses remaining, and "Recurring" when the series
/// ends in a recurring dose, which no count can express. seriesDoses and
/// doseNumber let a reader subtract, but they cannot tell them it never ends.
///
/// A forecast can stand on several series (one for each antigen of a
/// combination group, or two series groups that are both best). The count is
/// sent only when every one of them gives the same answer; until 2026-12-30
/// the first series listed answered for all, and over CDC's test cases the
/// series behind one forecast disagreed in 911 of the 4,794 forecasts that
/// stand on more than one (measured that day, before the Equivalent Series
/// Groups reading was corrected).
FhirExtension? _dosesRemainingExt(VaccineGroupForecast vgf) {
  final answers = <String?>{
    for (final series in vgf.contributingSeries)
      _dosesRemaining(series, vgf.doseNumber),
  };
  final answer = answers.length == 1 ? answers.single : null;
  if (answer == null) return null;
  return FhirExtension(
    url: '$_cicadaSd/doses-remaining-ext'.toFhirUri,
    valueString: answer.toFhirString,
  );
}

/// One series' doses left after dose [next]: a count, 'Recurring', or null
/// when it cannot say.
String? _dosesRemaining(VaxSeries series, int? next) {
  final doses = series.series.seriesDose ?? const <SeriesDose>[];
  if (doses.isEmpty) return null;
  // `Binary` is ambiguous here: fhir_r4 exports a Binary resource too.
  if (doses.last.recurringDose?.toString() == 'Yes') return 'Recurring';
  if (next == null) return null;
  final remaining = doses.length - next + 1;
  return remaining < 0 ? null : '$remaining';
}

/// CDC's own marking that a whole series is shared clinical decision-making.
///
/// Case-insensitive and hyphen-tolerant on purpose: the supporting data writes
/// it both ways — "Shared Clinical Decision Making" on the MenB series and
/// "shared clinical decision-making" on the COVID-19 ones.
final RegExp _scdmSeriesName = RegExp(
  r'shared\s+clinical\s+decision[-\s]?making',
  caseSensitive: false,
);

/// True when every patient this series applies to is an SCDM patient.
///
/// Read from the series NAME, never the guidance prose. Series whose guidance
/// mentions SCDM for part of their range (HPV at 27-45 years, several
/// pneumococcal risk series) are routine for the rest, and there is no scoped
/// SCDM attribute in the data to read. Their prose travels in
/// `recommendation.description` instead.
bool _isSharedDecisionSeries(VaccineGroupForecast vgf, int ageInYears) {
  if (vgf.contributingSeries.any(
        (s) => _scdmSeriesName.hasMatch(s.series.seriesName ?? ''),
      ) ||
      _scdmSeriesName.hasMatch(vgf.seriesName ?? '')) {
    return true;
  }
  // HPV is the one series where the SCDM range is stated plainly enough to
  // structure. CDC's own guidance in the supporting data: "Shared clinical
  // decision-making (SCDM) is recommended regarding Human papillomavirus (HPV)
  // vaccination for persons 27-45 years of age." The series is routine below
  // 27, so the flag is scoped to the band rather than set on the series.
  //
  // Pneumococcal is deliberately not handled the same way. Its SCDM prose is
  // not an age band at all: "1 dose of PCV20 or PCV21 may be administered at
  // least 5 years after the last pneumococcal vaccine dose provided the
  // patient previously received both PCV13 and PPSV23 with at least one dose
  // of PPSV23 received on or after 65 years of age." That is a conditional
  // extra dose, not a property of the series, and there is nothing in the data
  // to hang it on.
  if (vgf.vaccineGroupName == 'HPV' && ageInYears >= 27 && ageInYears <= 45) {
    return true;
  }
  return false;
}

/// Maps [ForecastReason] to a `recommendation.forecastReason` CodeableConcept.
///
/// Two coding layers, because the ImmDS value set does not cover the engine:
/// 1. `http://hl7.org/fhir/us/immds/CodeSystem/ForecastReason` when one of its
///    five concepts says the same thing. Read first by consumers that know the
///    IG.
/// 2. The cicada CodeSystem always, carrying the precise CDSi reason. The
///    ImmDS binding on this element is **example** strength, so a code from
///    outside the value set is conformant, and four of our eight reasons —
///    evidence of immunity, contraindication, unable to finish before the
///    maximum age, below the minimum age to start — have no ImmDS concept.
///    Dropping them to fit the value set would be losing the answer to keep
///    the vocabulary tidy.
CodeableConcept _mapForecastReason(ForecastReason reason) {
  const immdsSystem = 'http://hl7.org/fhir/us/immds/CodeSystem/ForecastReason';
  const cicadaSystem =
      'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/forecast-reason';

  final (
    String code,
    String? immdsCode,
    String? immdsDisplay,
  ) = switch (reason) {
    ForecastReason.patientSeriesIsComplete => (
      'series-complete',
      'complete',
      'Complete',
    ),
    ForecastReason.notRecommendedAtThisTimeDueToPastImmunizationHistory => (
      'not-recommended-history',
      'notRecommended',
      'Not Recommended',
    ),
    ForecastReason.patientHasExceededTheMaximumAge => (
      'exceeded-maximum-age',
      'maximumAge',
      'Maximum Age Exceeded',
    ),
    ForecastReason.pastSeasonalRecommendationEndDate => (
      'past-seasonal-end',
      'seasonalPast',
      'Seasonal End Date Passed',
    ),
    ForecastReason.patientHasEvidenceOfImmunity => (
      'evidence-of-immunity',
      null,
      null,
    ),
    ForecastReason.patientHasAContraindication => (
      'contraindication',
      null,
      null,
    ),
    ForecastReason.patientIsUnableToFinishTheSeriesPriorToTheMaximumAge => (
      'cannot-finish-before-maximum-age',
      null,
      null,
    ),
    ForecastReason.patientHasNotReachedTheMinimumAgeToStart => (
      'below-minimum-age-to-start',
      null,
      null,
    ),
    ForecastReason.completeForTheSeason => (
      'complete-for-the-season',
      'seasonalComplete',
      'Complete for the Season',
    ),
    ForecastReason.sharedClinicalDecisionMaking => (
      'shared-clinical-decision-making',
      null,
      null,
    ),
    ForecastReason.pregnancyTimingUnknown => (
      'pregnancy-timing-unknown',
      null,
      null,
    ),
    ForecastReason.pregnancyWindowClosed => (
      'pregnancy-window-closed',
      null,
      null,
    ),
    ForecastReason.cd4ResultNeeded => ('cd4-result-needed', null, null),
    ForecastReason.transplantDateNeeded => (
      'transplant-date-needed',
      null,
      null,
    ),
  };

  return CodeableConcept(
    coding: <Coding>[
      if (immdsCode != null)
        Coding(
          system: immdsSystem.toFhirUri,
          code: immdsCode.toFhirCode,
          display: immdsDisplay?.toFhirString,
        ),
      Coding(
        system: cicadaSystem.toFhirUri,
        code: code.toFhirCode,
        display: reason.toString().toFhirString,
      ),
    ],
    text: reason.toString().toFhirString,
  );
}

/// Maps [SeriesStatus] to a forecast status [CodeableConcept].
///
/// Uses three coding layers:
/// 1. CDSi status text via ImmDS IG CodeSystem — read first by testing tools
///    (FITS parses `getCoding().get(0).getCode()` case-insensitively)
/// 2. HL7 standard: `http://terminology.hl7.org/CodeSystem/immunization-recommendation-status`
///    Codes: due, overdue, immune, contraindicated, complete, agedout
/// 3. LOINC answer list LL940-8 for LOINC 59783-1 "Status in immunization
///    series"
///
/// For [SeriesStatus.notComplete], pass [isOverdue] = true when the assessment
/// date is past the past due date to distinguish `due` from `overdue`, and
/// the forecast [reason]: a dose needed but on hold
/// ([ForecastReason.isOnHold]) is ImmDS `conditional`, and LOINC Not
/// Recommended for HL7 version 2; HL7's recommendation status has no such
/// code.
CodeableConcept _mapForecastStatus(
  SeriesStatus status, {
  bool isOverdue = false,
  ForecastReason? reason,
}) {
  const cdsiSystem = 'http://hl7.org/fhir/us/immds/CodeSystem/ForecastStatus';
  const hl7System =
      'http://terminology.hl7.org/CodeSystem/immunization-recommendation-status';
  const loincSystem = 'http://loinc.org';

  final codings = <Coding>[];
  if ((reason?.isOnHold ?? false) && status == SeriesStatus.notComplete) {
    return CodeableConcept(
      coding: [
        Coding(
          system: cdsiSystem.toFhirUri,
          code: 'conditional'.toFhirCode,
          display: 'Conditional'.toFhirString,
        ),
        // LL940-8 has seven answers (tx.fhir.org $expand, read 2026-12-28)
        // and none is "on hold"; HL7 version 2 carries status only as LOINC
        // (OBX 59783-1). OpenEvidence 2026-12-28: "If the engine can only
        // show 'due' or 'not recommended,' use 'not recommended until
        // confirmed'".
        Coding(
          system: loincSystem.toFhirUri,
          code: 'LA4695-8'.toFhirCode,
          display: 'Not Recommended'.toFhirString,
        ),
      ],
      text: reason.toString().toFhirString,
    );
  }

  // Primary: the ImmDS ForecastStatus CodeSystem (hl7.fhir.us.immds 1.0.0).
  // Its codes are camelCase and its displays are the CDSi status text; the
  // published example ImmunizationRecommendation-immunizationrecommendation-
  // forecast-example carries code "notComplete", display "Not Complete".
  // Until 2026-09-06 the status TEXT was emitted as the code, so every
  // forecast failed IG validation ("Unknown code 'Not Complete'").
  final (String cdsiCode, String cdsiDisplay) = switch (status) {
    SeriesStatus.complete => ('complete', 'Complete'),
    SeriesStatus.notComplete => ('notComplete', 'Not Complete'),
    SeriesStatus.immune => ('immune', 'Immune'),
    SeriesStatus.contraindicated => ('contraindicated', 'Contraindicated'),
    SeriesStatus.agedOut => ('agedOut', 'Aged Out'),
    SeriesStatus.notRecommended => ('notRecommended', 'Not Recommended'),
  };
  codings.add(
    Coding(
      system: cdsiSystem.toFhirUri,
      code: cdsiCode.toFhirCode,
      display: cdsiDisplay.toFhirString,
    ),
  );

  // Secondary: HL7 standard code (where a standard code exists)
  switch (status) {
    case SeriesStatus.complete:
      // Read whole from hl7.terminology.r4 7.3.0,
      // CodeSystem-immunization-recommendation-status.json (version 2.0.0):
      // "complete" carries property status = retired; "seriescomplete",
      // display "Series Complete", has the identical definition text, "The
      // patient is fully protected and no further doses are recommended."
      // The IG publisher flagged the retired code on every Complete forecast.
      codings.add(
        Coding(
          system: hl7System.toFhirUri,
          code: 'seriescomplete'.toFhirCode,
          display: 'Series Complete'.toFhirString,
        ),
      );
    case SeriesStatus.immune:
      codings.add(
        Coding(
          system: hl7System.toFhirUri,
          code: 'immune'.toFhirCode,
          display: 'Immune'.toFhirString,
        ),
      );
    case SeriesStatus.contraindicated:
      codings.add(
        Coding(
          system: hl7System.toFhirUri,
          code: 'contraindicated'.toFhirCode,
          display: 'Contraindicated'.toFhirString,
        ),
      );
    case SeriesStatus.notComplete:
      codings.add(
        Coding(
          system: hl7System.toFhirUri,
          code: isOverdue ? 'overdue'.toFhirCode : 'due'.toFhirCode,
          display: isOverdue ? 'Overdue'.toFhirString : 'Due'.toFhirString,
        ),
      );
    case SeriesStatus.agedOut:
      codings.add(
        Coding(
          system: hl7System.toFhirUri,
          code: 'agedout'.toFhirCode,
          display: 'Aged Out'.toFhirString,
        ),
      );
    case SeriesStatus.notRecommended:
      break; // No HL7 standard code exists
  }

  // Tertiary: LOINC answer list LL940-8 (LOINC 59783-1). Displays are LOINC's
  // own, verbatim from tx.fhir.org $lookup on 2026-09-06; the IG publisher
  // rejects an abbreviated display as "Wrong Display Name".
  final (String laCode, String laDisplay) = switch (status) {
    SeriesStatus.complete => (
      'LA13421-5',
      'Complete - all required doses have been received to meet the '
          'requirements for a particular vaccine group.',
    ),
    SeriesStatus.notComplete =>
      isOverdue
          ? (
              'LA13423-1',
              'Overdue - person is late getting the next dose in the series.',
            )
          : (
              'LA13422-3',
              'On schedule - person is not overdue for a given dose in the '
                  'series. Includes a person too young to start the series.',
            ),
    SeriesStatus.immune => ('LA27183-5', 'Immune'),
    SeriesStatus.contraindicated => ('LA4216-3', 'Contraindicated'),
    SeriesStatus.notRecommended => ('LA4695-8', 'Not Recommended'),
    SeriesStatus.agedOut => (
      'LA13424-9',
      'Too old - cannot complete the series because the latest age for '
          'receiving dose has passed.',
    ),
  };
  codings.add(
    Coding(
      system: loincSystem.toFhirUri,
      code: laCode.toFhirCode,
      display: laDisplay.toFhirString,
    ),
  );

  return CodeableConcept(coding: codings);
}

/// Returns true if the date is a VaxDate sentinel (min or max boundary).
bool _isSentinel(VaxDate date) => date.year <= 1900 || date.year >= 2999;

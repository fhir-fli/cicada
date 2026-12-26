import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// What one allergy record says about one CDSi allergy observation.
///
/// Ruled by OpenEvidence on 2026-12-13 (two answers, recorded in
/// cicada/CLAUDE.md): CDC's "Severe allergic reaction to" and "after previous
/// dose of" observations need a severe allergic reaction, CDC's own codes
/// included, since those ("Allergy to neomycin", "Neomycin adverse reaction")
/// carry no severity. A record without one is [verify]: counted only where a
/// clinician sees it and can override, never in unattended forecasting.
enum AllergyAssertion {
  /// The observation holds.
  met,

  /// A candidate with no severity: forecast as not met, and reported so a
  /// clinician can check it.
  verify,

  /// The record's reactions rule the observation out.
  notMet,
}

/// Why a record was left to verify ([AllergyAssertion.verify]): each path
/// that leads there in OpenEvidence's 2026-12-13 answers (cicada/CLAUDE.md),
/// so the warning a clinician reads gives the record's actual reason.
enum VerifyReason {
  /// A severe-tier observation, and the allergy record has no severe allergic
  /// reaction, no reaction severity "severe" and no criticality "high".
  noSevereReaction,

  /// A severe-tier observation from a Condition or other coded record, whose
  /// code is not a severe reaction and whose severity is not severe.
  noSeverity,

  /// Stevens-Johnson syndrome, toxic epidermal necrolysis or DRESS: "SJS/TEN/
  /// DRESS go to verify", even when marked severe.
  severeDelayedReaction,

  /// A severe reaction to an aminoglycoside no vaccine contains (tobramycin,
  /// amikacin, ...): "verify for neomycin and gentamicin".
  otherAminoglycoside,

  /// Typed allergy, but every recorded reaction is non-allergic: "type
  /// allergy with only non-allergic manifestations is verify".
  onlyNonAllergicReactions,

  /// No type, and a reaction that is neither clearly allergic nor clearly
  /// non-allergic (unrecognised, free text, or vomiting after egg).
  unclassifiedReaction,
}

/// A note a not-met allergy record still carries (OpenEvidence 2026-12-25,
/// oe_answers/allergy-immune-complex-arthus-2026-12-25.md): an immune-complex
/// reaction tied to a vaccine dose is not a "severe allergic reaction", but a
/// clinician should see it before the next dose.
enum AllergyNote {
  /// An Arthus reaction after a tetanus- or diphtheria-toxoid dose, or to the
  /// toxoid: ACIP's precaution for DT, Td, DTaP and Tdap (General Best
  /// Practice Guidelines, Table 4-1), defer until 10 years after the last
  /// tetanus-toxoid dose.
  arthusPrecaution,

  /// An immune-complex reaction or vasculitis after a previous rabies vaccine
  /// dose: the Imovax label restricts further doses, but post-exposure
  /// prophylaxis is never withheld for it.
  rabiesImmuneComplex,

  /// An Arthus reaction after a conjugate vaccine whose carrier protein is
  /// tetanus or diphtheria toxoid: ACIP's table "does not say whether these
  /// count. Verify is a reasonable policy choice."
  arthusCarrierVerify,

  /// A reaction to a COVID-19 vaccine of a known type that is neither mRNA
  /// nor Novavax: it meets neither type-specific contraindication (287, 288)
  /// and blocks nothing, but is noted for allergist review (OpenEvidence
  /// 2026-12-26: "Non-blocking alert with allergist referral").
  covidOtherType,

  /// Any other immune-complex reaction or vasculitis after a previous dose:
  /// "Not a contraindication ... clinical review before the next dose".
  immuneComplexAfterDose,
}

/// The note [allergy] carries for [observationCode] when its verdict there is
/// [AllergyAssertion.notMet], or null. Only an observation of a previous
/// vaccine dose or of a toxoid takes one: an immune-complex reaction to a
/// component alone (neomycin) gets none ("not met, no message").
AllergyNote? allergyRecordNote(
  AllergyIntolerance allergy,
  String observationCode,
) {
  if (!doseLinkedAllergyObservations.contains(observationCode)) return null;
  final manifestations = _Reactions(allergy).manifestations;
  if (!manifestations.any((m) => _anyIn(m, immuneComplexReactions))) {
    return null;
  }
  final arthus = manifestations.any((m) => _anyIn(m, arthusReactions));
  // ACIP's precaution names DT, Td, DTaP and Tdap; a combination vaccine's
  // other antigens (polio, hepatitis B, Hib) take the general note
  // ("warn only for the implicated vaccine and others sharing its antigen").
  if (arthus && arthusCoveredObservations.contains(observationCode)) {
    return AllergyNote.arthusPrecaution;
  }
  if (rabiesAllergyObservations.contains(observationCode)) {
    return AllergyNote.rabiesImmuneComplex;
  }
  return AllergyNote.immuneComplexAfterDose;
}

/// Whether [allergy] records an Arthus reaction after a conjugate vaccine
/// whose carrier protein is tetanus or diphtheria toxoid (policy
/// arthus_carrier_cvx). OpenEvidence 2026-12-25: whether these trigger ACIP's
/// Arthus precaution "the table does not say ... Verify is a reasonable
/// policy choice." The vaccine itself still takes the general note.
bool arthusAfterToxoidCarrier(AllergyIntolerance allergy) =>
    _recordCvx(allergy).any(arthusCarrierCvx.contains) &&
    _Reactions(allergy).manifestations.any((m) => _anyIn(m, arthusReactions));

/// Whether [allergy] records a reaction, not ruled out by its manifestations,
/// to a COVID-19 vaccine of a known type that is neither mRNA nor Novavax
/// (policy covid_other_type_cvx). OpenEvidence 2026-12-26
/// (oe_answers/previous-dose-influenza-covid-2026-12-26.md): neither
/// type-specific contraindication is met by the prior dose alone, "but a
/// shared component may matter" (polysorbate 80); "Nothing is the wrong
/// fallback". The severity rules of 122 decide whether it is ruled out.
bool covidOtherTypeReaction(AllergyIntolerance allergy) =>
    _recordCvx(allergy).any(covidOtherTypeCvx.contains) &&
    allergyRecordDecision(allergy, '122', [
          ?allergy.code,
          for (final r
              in allergy.reaction ?? const <AllergyIntoleranceReaction>[])
            ?r.substance,
        ]).assertion !=
        AllergyAssertion.notMet;

/// The CVX codes of an allergy record's code and of each reaction's
/// substance, the two places [allergyObservationVerdicts] reads (review
/// 2026-12-26: a record coded generically with the vaccine only as the
/// reaction substance got no note).
Set<String> _recordCvx(AllergyIntolerance allergy) => {
  for (final concept in [
    allergy.code,
    for (final r in allergy.reaction ?? const <AllergyIntoleranceReaction>[])
      r.substance,
  ])
    for (final c in concept?.coding ?? const <Coding>[])
      if (c.system?.toString() == 'http://hl7.org/fhir/sid/cvx' &&
          c.code != null)
        c.code.toString(),
};

/// A verdict, with its reason when it is [AllergyAssertion.verify].
typedef AllergyDecision = ({AllergyAssertion assertion, VerifyReason? reason});

const AllergyDecision _met = (assertion: AllergyAssertion.met, reason: null);
const AllergyDecision _notMet = (
  assertion: AllergyAssertion.notMet,
  reason: null,
);
AllergyDecision _verify(VerifyReason why) =>
    (assertion: AllergyAssertion.verify, reason: why);

/// The stronger of two decisions ([strongerAssertion]); between two verify
/// decisions, the first.
AllergyDecision strongerDecision(AllergyDecision a, AllergyDecision b) =>
    a.assertion.index <= b.assertion.index ? a : b;

/// The stronger of two verdicts: met over verify over notMet.
AllergyAssertion strongerAssertion(AllergyAssertion a, AllergyAssertion b) =>
    a.index <= b.index ? a : b;

const _snomed = 'http://snomed.info/sct';

/// SNOMED CT 24484000 Severe (severity modifier), the code a Condition's
/// severity carries (R4B Condition.severity binds condition-severity, whose
/// codes are 24484000 severe, 6736007 moderate and 255604002 mild).
const _severeSeverity = '24484000';

Set<String> _snomedCodes(CodeableConcept? concept) => <String>{
  for (final c in concept?.coding ?? const <Coding>[])
    if (c.system?.toString() == _snomed && c.code != null) c.code.toString(),
};

bool _anyIn(CodeableConcept? concept, Set<String> set) =>
    _snomedCodes(concept).any(set.contains);

/// The reactions an allergy record carries, sorted into OpenEvidence's tiers.
class _Reactions {
  new(AllergyIntolerance allergy)
    : manifestations = <CodeableConcept>[
        for (final r
            in allergy.reaction ?? const <AllergyIntoleranceReaction>[])
          ...r.manifestation,
      ],
      anySevere = (allergy.reaction ?? const <AllergyIntoleranceReaction>[])
          .any((r) => r.severity?.toString() == 'severe'),
      criticalityHigh = allergy.criticality?.toString() == 'high',
      intolerance = allergy.type?.toString() == 'intolerance',
      untyped = allergy.type == null;

  final List<CodeableConcept> manifestations;
  final bool anySevere;
  final bool criticalityHigh;
  final bool intolerance;

  /// AllergyIntolerance.type is absent: "unspecified", not "allergy".
  final bool untyped;

  /// Any recorded manifestation is allergic on its own, however mild: skin
  /// or mucosa (urticaria, itching) or a severe-alone reaction. Dyspnea,
  /// syncope, vomiting and abdominal pain are allergic only together with
  /// skin, so alone they are not.
  bool get anyAllergic => manifestations.any(
    (m) => _anyIn(m, severeAloneReactions) || _anyIn(m, skinReactions),
  );

  /// Anaphylaxis or a reaction as serious on its own (airway, bronchospasm,
  /// hypotension, shock, arrest), or skin or mucosa together with a second
  /// organ system (anaphylaxis criteria, Golden 2024).
  bool get severeAllergic =>
      manifestations.any((m) => _anyIn(m, severeAloneReactions)) ||
      (manifestations.any((m) => _anyIn(m, skinReactions)) &&
          manifestations.any((m) => _anyIn(m, otherSystemReactions)));

  /// Stevens-Johnson syndrome and the other severe delayed reactions, which
  /// OpenEvidence sends to verification rather than clearing.
  bool get severeDelayed =>
      manifestations.any((m) => _anyIn(m, severeDelayedReactions));

  /// Every recorded reaction is one of [set]; false when none is recorded.
  bool allIn(Set<String> set) =>
      manifestations.isNotEmpty && manifestations.every((m) => _anyIn(m, set));

  /// Every recorded reaction is delayed-type, immune-complex, dose toxicity,
  /// vasovagal or otherwise non-allergic: these override criticality high and
  /// severity severe.
  bool get allOverride =>
      manifestations.isNotEmpty &&
      manifestations.every(
        (m) => _anyIn(m, overrideReactions) || _anyIn(m, nonAllergicReactions),
      );
}

/// The verdict of [allergy] on [observationCode], an observation the map
/// asserted for one of the record's codes ([recordCodes], every coding on
/// AllergyIntolerance.code and reaction.substance).
///
/// Observations that are neither severe-tier nor one of the other allergy
/// observations are met, as before.
AllergyAssertion allergyRecordAssertion(
  AllergyIntolerance allergy,
  String observationCode,
  List<CodeableConcept> recordCodes,
) => allergyRecordDecision(allergy, observationCode, recordCodes).assertion;

/// [allergyRecordAssertion], with the reason for a verify.
AllergyDecision allergyRecordDecision(
  AllergyIntolerance allergy,
  String observationCode,
  List<CodeableConcept> recordCodes,
) {
  final reactions = _Reactions(allergy);
  // A code that is itself anaphylaxis ("Anaphylaxis due to latex") is the
  // severe reaction.
  final codeSevere = recordCodes.any((c) => _anyIn(c, severeAloneReactions));
  if (severeAllergyObservations.contains(observationCode)) {
    return _severeDecision(reactions, codeSevere);
  }
  if (!nonSevereAllergyObservations.contains(observationCode)) {
    return _met;
  }
  if (codeSevere || reactions.severeAllergic) return _met;
  // Latex: ACIP says people with contact allergy to latex may receive vaccines
  // packaged with natural rubber. Alum: injection-site nodules are delayed
  // hypersensitivity, not a contraindication.
  if (observationCode == '104' && reactions.allIn(latexNotCountedReactions)) {
    return _notMet;
  }
  if (observationCode == '112' && reactions.allIn(alumNotCountedReactions)) {
    return _notMet;
  }
  // Vomiting after egg can be allergic; only non-specific complaints clear it.
  final nonAllergic = observationCode == '101'
      ? eggNonAllergicReactions
      : nonAllergicReactions;
  if (reactions.untyped && reactions.manifestations.isNotEmpty) {
    // No type: the manifestations decide (OpenEvidence 2026-12-13, third
    // answer). Only clearly non-allergic ones: not met; egg with vomiting
    // or another symptom that can be allergic after egg: verify; any
    // allergic one, however mild: as type allergy, met; an unrecognised
    // or free-text one: verify.
    if (reactions.allIn(nonAllergic)) return _notMet;
    if (reactions.anyAllergic) return _met;
    return _verify(VerifyReason.unclassifiedReaction);
  }
  if (reactions.allIn(nonAllergic)) {
    // The recorder asserted allergy, and manifestation fields are often
    // incomplete, so an allergy-typed record goes to verification
    // (OpenEvidence 2026-12-13, second answer, section 4).
    return reactions.intolerance
        ? _notMet
        : _verify(VerifyReason.onlyNonAllergicReactions);
  }
  // An intolerance with no recorded reaction counts: absent information is
  // not evidence of a non-allergic reaction.
  return _met;
}

AllergyDecision _severeDecision(_Reactions reactions, bool codeSevere) {
  if (codeSevere || reactions.severeAllergic) return _met;
  if (reactions.severeDelayed) {
    return _verify(VerifyReason.severeDelayedReaction);
  }
  // OpenEvidence 2026-12-25 (allergy-immune-complex-arthus-2026-12-25.md,
  // 3): the nailfold rheumatoid concepts are not met, but "Digital gangrene,
  // ulcers or neuropathy in the same record should move them to verify".
  if (reactions.manifestations.any(
        (m) => _anyIn(m, nailfoldVasculitisReactions),
      ) &&
      reactions.manifestations.any(
        (m) => _anyIn(m, nailfoldEscalatorReactions),
      )) {
    return _verify(VerifyReason.severeDelayedReaction);
  }
  if (reactions.allOverride) return _notMet;
  // Type intolerance neither qualifies nor disqualifies.
  if (reactions.anySevere || reactions.criticalityHigh) {
    return _met;
  }
  return _verify(VerifyReason.noSevereReaction);
}

/// Verdicts from codes the map leaves out: an aminoglycoside class record
/// meets 106, 107 and 108 only with a severe reaction, and a named
/// non-vaccine aminoglycoside (tobramycin, amikacin, ...) with a severe
/// reaction flags 106 and 107 for verification (OpenEvidence 2026-12-13).
Map<String, AllergyAssertion> aminoglycosideAssertions(
  AllergyIntolerance allergy,
  List<CodeableConcept> recordCodes,
) => aminoglycosideDecisions(
  allergy,
  recordCodes,
).map((k, v) => MapEntry(k, v.assertion));

/// [aminoglycosideAssertions], with the reason for a verify.
Map<String, AllergyDecision> aminoglycosideDecisions(
  AllergyIntolerance allergy,
  List<CodeableConcept> recordCodes,
) {
  bool reaches(Set<String> codes) => recordCodes.any(
    (c) => (c.coding ?? const <Coding>[]).any(
      (k) => codes.contains('${k.system}|${k.code}'),
    ),
  );
  final reactions = _Reactions(allergy);
  final codeSevere = recordCodes.any((c) => _anyIn(c, severeAloneReactions));
  // "Only with anaphylaxis or a severe reaction": a reaction, not
  // criticality, which is a forward-looking estimate (OpenEvidence
  // 2026-12-13, first answer, section 4).
  final severeReaction =
      codeSevere || reactions.severeAllergic || reactions.anySevere;
  if (!severeReaction ||
      _severeDecision(reactions, codeSevere).assertion !=
          AllergyAssertion.met) {
    return const <String, AllergyDecision>{};
  }
  return <String, AllergyDecision>{
    if (reaches(otherAminoglycosideCodes))
      for (final obs in otherAminoglycosideObservations)
        obs: _verify(VerifyReason.otherAminoglycoside),
    if (reaches(aminoglycosideClassCodes))
      for (final obs in aminoglycosideClassObservations) obs: _met,
  };
}

/// The verdict of a Condition or other coded record on [observationCode].
///
/// Such a record has no reaction or criticality: a severe-tier observation is
/// met only when the code is itself a severe reaction ("Anaphylaxis caused by
/// gelatin") or the Condition's severity is severe, and is otherwise
/// [AllergyAssertion.verify], the same as an unqualified allergy record.
AllergyAssertion codedRecordAssertion(
  CodeableConcept? code,
  String observationCode, {
  CodeableConcept? severity,
}) => codedRecordDecision(code, observationCode, severity: severity).assertion;

/// [codedRecordAssertion], with the reason for a verify.
AllergyDecision codedRecordDecision(
  CodeableConcept? code,
  String observationCode, {
  CodeableConcept? severity,
}) {
  if (!severeAllergyObservations.contains(observationCode)) {
    return _met;
  }
  if (_anyIn(code, severeAloneReactions) ||
      _snomedCodes(severity).contains(_severeSeverity)) {
    return _met;
  }
  return _verify(VerifyReason.noSeverity);
}

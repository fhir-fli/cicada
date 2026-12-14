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
  _Reactions(AllergyIntolerance allergy)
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
) {
  final reactions = _Reactions(allergy);
  // A code that is itself anaphylaxis ("Anaphylaxis due to latex") is the
  // severe reaction.
  final codeSevere = recordCodes.any((c) => _anyIn(c, severeAloneReactions));
  if (severeAllergyObservations.contains(observationCode)) {
    return _severeAssertion(reactions, codeSevere);
  }
  if (!nonSevereAllergyObservations.contains(observationCode)) {
    return AllergyAssertion.met;
  }
  if (codeSevere || reactions.severeAllergic) return AllergyAssertion.met;
  // Latex: ACIP says people with contact allergy to latex may receive vaccines
  // packaged with natural rubber. Alum: injection-site nodules are delayed
  // hypersensitivity, not a contraindication.
  if (observationCode == '104' && reactions.allIn(latexNotCountedReactions)) {
    return AllergyAssertion.notMet;
  }
  if (observationCode == '112' && reactions.allIn(alumNotCountedReactions)) {
    return AllergyAssertion.notMet;
  }
  // Vomiting after egg can be allergic; only non-specific complaints clear it.
  final nonAllergic =
      observationCode == '101' ? eggNonAllergicReactions : nonAllergicReactions;
  if (reactions.untyped && reactions.manifestations.isNotEmpty) {
    // No type: the manifestations decide (OpenEvidence 2026-12-13, third
    // answer). Only clearly non-allergic ones: not met; egg with vomiting
    // or another symptom that can be allergic after egg: verify; any
    // allergic one, however mild: as type allergy, met; an unrecognised
    // or free-text one: verify.
    if (reactions.allIn(nonAllergic)) return AllergyAssertion.notMet;
    if (reactions.anyAllergic) return AllergyAssertion.met;
    return AllergyAssertion.verify;
  }
  if (reactions.allIn(nonAllergic)) {
    // The recorder asserted allergy, and manifestation fields are often
    // incomplete, so an allergy-typed record goes to verification
    // (OpenEvidence 2026-12-13, second answer, section 4).
    return reactions.intolerance
        ? AllergyAssertion.notMet
        : AllergyAssertion.verify;
  }
  // An intolerance with no recorded reaction counts: absent information is
  // not evidence of a non-allergic reaction.
  return AllergyAssertion.met;
}

AllergyAssertion _severeAssertion(_Reactions reactions, bool codeSevere) {
  if (codeSevere || reactions.severeAllergic) return AllergyAssertion.met;
  if (reactions.severeDelayed) return AllergyAssertion.verify;
  if (reactions.allOverride) return AllergyAssertion.notMet;
  // Type intolerance neither qualifies nor disqualifies.
  if (reactions.anySevere || reactions.criticalityHigh) {
    return AllergyAssertion.met;
  }
  return AllergyAssertion.verify;
}

/// Verdicts from codes the map leaves out: an aminoglycoside class record
/// meets 106, 107 and 108 only with a severe reaction, and a named
/// non-vaccine aminoglycoside (tobramycin, amikacin, ...) with a severe
/// reaction flags 106 and 107 for verification (OpenEvidence 2026-12-13).
Map<String, AllergyAssertion> aminoglycosideAssertions(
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
      _severeAssertion(reactions, codeSevere) != AllergyAssertion.met) {
    return const <String, AllergyAssertion>{};
  }
  return <String, AllergyAssertion>{
    if (reaches(otherAminoglycosideCodes))
      for (final obs in otherAminoglycosideObservations)
        obs: AllergyAssertion.verify,
    if (reaches(aminoglycosideClassCodes))
      for (final obs in aminoglycosideClassObservations)
        obs: AllergyAssertion.met,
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
}) {
  if (!severeAllergyObservations.contains(observationCode)) {
    return AllergyAssertion.met;
  }
  if (_anyIn(code, severeAloneReactions) ||
      _snomedCodes(severity).contains(_severeSeverity)) {
    return AllergyAssertion.met;
  }
  return AllergyAssertion.verify;
}

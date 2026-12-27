import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// A resource that asserted a CDSi observation, as a FHIR Reference can carry
/// it: a literal reference when the resource had an id, a display otherwise.
typedef SupportingResource = ({String? reference, String? display});

/// How a sentence for the clinician names a chart record: by what it says,
/// never by its id. Lower case; a sentence starting with it capitalizes
/// it. The id is the sender's (or, for HL7 version 2, one the
/// adapter made up); it travels in the issue's expression instead.
String recordName(SupportingResource source) {
  final type = source.reference?.split('/').first;
  final kind = switch (type) {
    'AllergyIntolerance' => 'allergy record',
    'Condition' => 'condition record',
    'Observation' => 'observation record',
    'Procedure' => 'procedure record',
    _ => 'record',
  };
  return source.display == null ? 'an $kind' : 'the $kind "${source.display}"';
}

/// Why a dose could not be evaluated as a record of an administration.
///
/// Not a clinical verdict. A dose dated before birth was not administered to
/// this patient, so it is not a statement about immunity and does not belong
/// in an evaluation's doseStatus. 🛑 DELIBERATE DEVIATION FROM CDSi, which has
/// no rule for it; see the note where these are built in
/// `patient_for_assessment.dart`.
///
/// A dose dated after the assessment date is NOT one of these: evaluation
/// anchors on the date administered (Logic Spec v4.6 section 3.3, CONDSKIP-2),
/// and "current date" is only the assessment date's assumed value when empty
/// (Tables 6-4, 7-9). Such a dose is evaluated; see
/// [VaxPatient.dosesAfterAssessment].
enum ImplausibleDoseReason {
  /// Administered before the patient's date of birth.
  beforeBirth,
}

/// A dose left out of evaluation and forecasting because its date is
/// impossible, kept so the response can say so rather than dropping it.
typedef ImplausibleDose = ({VaxDose dose, ImplausibleDoseReason reason});

/// A note for the clinician beside the forecast: a code in the cicada
/// clinical-check code system, the sentence to show, the record it is
/// about, and the CDSi observations it concerns (empty for most notes), so a
/// reader can put it with the vaccines those observations name.
typedef ClinicalNote = ({
  String code,
  String text,
  // Every record the note is about (two partial doses name both).
  List<String> references,
  List<String> observations,
});

class VaxPatient {
  new({
    required this.assessmentDate,
    required this.birthdate,
    required this.patient,
    required this.gender,
    required this.immunizations,
    required this.conditions,
    required this.observations,
    required this.allergies,
    required this.pastDoses,
    this.observationSources = const <String, Set<SupportingResource>>{},
    this.observationsToVerify = const <String, Set<SupportingResource>>{},
    this.verifyReasons =
        const <(String, SupportingResource), Set<VerifyReason>>{},
    this.implausibleDoses = const <ImplausibleDose>[],
    this.dosesAfterAssessment = const <VaxDose>[],
    this.clinicalNotes = const <ClinicalNote>[],
  });

  VaxPatient copyWith({
    VaxDate? assessmentDate,
    VaxDate? birthdate,
    Patient? patient,
    Gender? gender,
    List<Condition>? conditions,
    List<Immunization>? immunizations,
    VaxObservations? observations,
    List<AllergyIntolerance>? allergies,
    List<VaxDose>? pastDoses,
    Map<String, Set<SupportingResource>>? observationSources,
    Map<String, Set<SupportingResource>>? observationsToVerify,
    Map<(String, SupportingResource), Set<VerifyReason>>? verifyReasons,
    List<ImplausibleDose>? implausibleDoses,
    List<VaxDose>? dosesAfterAssessment,
    List<ClinicalNote>? clinicalNotes,
  }) => VaxPatient(
    assessmentDate: assessmentDate ?? this.assessmentDate,
    birthdate: birthdate ?? this.birthdate,
    patient: patient ?? this.patient,
    gender: gender ?? this.gender,
    immunizations: immunizations ?? this.immunizations,
    conditions: conditions ?? this.conditions,
    observations: observations ?? this.observations,
    allergies: allergies ?? this.allergies,
    pastDoses: pastDoses ?? this.pastDoses,
    observationSources: observationSources ?? this.observationSources,
    observationsToVerify: observationsToVerify ?? this.observationsToVerify,
    verifyReasons: verifyReasons ?? this.verifyReasons,
    implausibleDoses: implausibleDoses ?? this.implausibleDoses,
    dosesAfterAssessment: dosesAfterAssessment ?? this.dosesAfterAssessment,
    clinicalNotes: clinicalNotes ?? this.clinicalNotes,
  );

  final VaxDate assessmentDate;
  final VaxDate birthdate;
  final Patient patient;
  final Gender gender;
  final List<Immunization> immunizations;
  final List<Condition> conditions;
  final VaxObservations observations;
  final List<AllergyIntolerance> allergies;
  final List<VaxDose> pastDoses;

  /// CDSi observation code to the resources that asserted it. Each entry is a
  /// literal reference (`Condition/123`) when the resource carried an id, and
  /// otherwise just a display string naming it — a FHIR Reference is allowed to
  /// carry `display` alone, and a request whose resources have no ids can still
  /// say which condition drove a risk series.
  final Map<String, Set<SupportingResource>> observationSources;

  /// CDSi observation code to the allergy records that are candidates for it
  /// but record no severe reaction (OpenEvidence 2026-12-13, see
  /// [AllergyAssertion.verify]). The observation is not in [observations]:
  /// the forecast treats it as not met, and the response points at these
  /// records so a clinician can check them before vaccinating.
  final Map<String, Set<SupportingResource>> observationsToVerify;

  /// Why each (observation code, record) in [observationsToVerify] was left
  /// to verify ([VerifyReason]), for the warning's wording. A set: records
  /// with no id and the same display are one record here.
  final Map<(String, SupportingResource), Set<VerifyReason>> verifyReasons;

  /// Doses excluded from evaluation because their dates are impossible.
  final List<ImplausibleDose> implausibleDoses;

  /// Doses dated after the assessment date. They are in [pastDoses] and are
  /// evaluated like any other; this list only lets the response note the
  /// date, since a forecast "as of" a date before a recorded dose is unusual.
  final List<VaxDose> dosesAfterAssessment;

  /// Notes for the clinician: doses not counted, pregnancy dating, partial
  /// doses to review. Each becomes an `outcome` issue.
  final List<ClinicalNote> clinicalNotes;
}

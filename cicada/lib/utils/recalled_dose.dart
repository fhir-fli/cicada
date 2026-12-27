import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

// HL7 Terminology 7.5.0 CodeSystem-immunization-origin.json, read 2026-12-24:
// "recall", "The data for the immunization event originated from the
// recollection of the patient or parent/guardian of the patient." CDC HL7
// 2.5.1 Implementation Guide for Immunization Messaging, Release 1.5, table
// NIP001 (read 2026-12-24 from the guide's text): 04 "Historical information
// - from parent's recall", "The reliability of this record is considered
// low." The converter writes NIP001 as urn:oid:2.16.840.1.114222.4.5.293.
const _originSystem =
    'http://terminology.hl7.org/CodeSystem/immunization-origin';
const _nip001Systems = {'urn:oid:2.16.840.1.114222.4.5.293', 'NIP001'};

/// Whether [immunization] is known only from someone's memory.
bool isRecalledDose(Immunization immunization) =>
    (immunization.reportOrigin?.coding ?? const <Coding>[]).any((c) {
      final system = c.system?.toString();
      final code = c.code?.toString();
      return (system == _originSystem && code == 'recall') ||
          (_nip001Systems.contains(system) && code == '04');
    });

/// Whether a recalled dose of [cvx] counts, for a patient aged [ageYears] on
/// the assessment date.
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi, which evaluates every dose it is given.
/// OpenEvidence 2026-12-24 (oe_answers/v2-followup-2026-12-24.md, 2a), from
/// CDC "Vaccine Administration: Before Giving Vaccine" (2025-07-10, "Review
/// Vaccination History"): influenza yes; COVID-19 yes, "Needs a usable date
/// and product to evaluate" (CVX 213, SARS-COV-2 unspecified, names no
/// product); PPSV23 yes, "Must be identified as PPSV23" (CVX 33 only); polio
/// "Only if the patient is now 18 or older"; all others no.
///
/// Returns the antigens the dose counts for: a combination vaccine counts
/// only for the accepted antigen (recalled DTaP-IPV at 26 counts for polio,
/// not for diphtheria, tetanus or pertussis). Empty: left out.
List<String> recalledDoseCounts(String? cvx, int ageYears) {
  if (cvx == null) return const <String>[];
  final antigens = antigensFromCvx(cvx);
  if (cvx == '33') return antigens;
  return [
    for (final a in antigens)
      if (a == 'Influenza' ||
          (a == 'COVID-19' && cvx != '213') ||
          (a == 'Polio' && ageYears >= 18))
        a,
  ];
}

/// Whether [cvx] is a live vaccine for the 28-day spacing rule: a "previous"
/// vaccine in CDSi's live virus conflicts (schedule supporting data; Figure
/// 6-16).
bool isLiveForSpacing(String? cvx) =>
    cvx != null &&
    (activeScheduleData.liveVirusConflicts?.liveVirusConflict ??
            const <LiveVirusConflict>[])
        .any((c) => c.previous?.cvx == cvx);

/// The notes for a recalled dose that is not counted. OpenEvidence 2026-12-24:
/// v2-followup 2b, suggested text "Reported by parent, no written record; not
/// counted. Request record."; engine-pregnancy-dating-recall-2026-12-24.md,
/// question 2, correction 1, beside a live dose recalled within 28 days:
/// "Parent reports [vaccine] on [date]; not documented and not used for
/// spacing. Verify before giving a live vaccine. If it was given, wait until
/// [date + 28 days]." Correction 4: no alert for the same day.
List<ClinicalNote> recalledDoseNotes(
  Immunization immunization,
  VaxDate given,
  VaxDate assessmentDate,
) {
  final cvx = cvxFromImmunization(immunization);
  final reference = immunization.id == null
      ? null
      : 'Immunization/${immunization.id}';
  final name =
      immunization.vaccineCode.text?.valueString ??
      (cvx == null ? 'A vaccine' : 'CVX $cvx');
  return [
    (
      code: 'recalled-dose-not-counted',
      text:
          '$name on $given: reported from memory, no written record; not '
          'counted. Request the record.',
      references: [?reference],
      observations: const <String>[],
    ),
    if (isLiveForSpacing(cvx) &&
        given < assessmentDate &&
        assessmentDate < given.change('28 days'))
      (
        code: 'recalled-live-dose',
        text:
            'Parent reports $name on $given; not documented and not used for '
            'spacing. Verify before giving a live vaccine. If it was given, '
            'wait until ${given.change('28 days')}.',
        references: [?reference],
        observations: const <String>[],
      ),
  ];
}

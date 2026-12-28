import 'package:cicada/cicada.dart';

Map<String, VaxAntigen> antigenMap(VaxPatient patient) {
  final observations = patient.observations;

  final agMap = <String, VaxAntigen>{};
  // The antigen set comes from the active mode's supporting data. Reading the
  // CDC list here gave WHO mode the CDC schedule for every antigen (Zoster,
  // RSV, Meningococcal B, Varicella; no BCG).
  for (final data in activeAntigenMap.values) {
    if (data.series != null &&
        data.series!.isNotEmpty &&
        data.series!.first.targetDisease != null) {
      // Table 7-5 at the assessment date: a group contraindication applies
      // only while its observation holds then, the test the vaccine-level
      // contraindications already apply. Without it a pregnancy, however long
      // over, blocked HPV vaccine for ever (OpenEvidence 2026-12-19).
      final groupContraindications =
          (data.contraindications?.vaccineGroup?.contraindication?.toList() ??
                <GroupContraindication>[])
            ..retainWhere(
              (element) =>
                  observations.observation?.any(
                    (o) =>
                        o.codeAsInt != null &&
                        o.codeAsInt == element.codeAsInt &&
                        o.isCurrentOn(patient.assessmentDate),
                  ) ??
                  false,
            );
      // DELIBERATE DEVIATION (Table 7-5 applies only CDC's listed
      // contraindications): HIV with no CD4 result holds MMR and varicella
      // (OpenEvidence 2026-12-28, [hivCd4Unconfirmed]).
      if (hivHeldAntigens.contains(data.series!.first.targetDisease) &&
          hivCd4Unconfirmed(observations.observation)) {
        groupContraindications.add(hivCd4Hold);
      }
      final vaccineContraindications =
          (data.contraindications?.vaccine?.contraindication?.toList() ??
                <VaccineContraindication>[])
            ..retainWhere(
              (element) =>
                  observations.codesAsInt?.contains(element.codeAsInt) ?? false,
            );
      agMap[data.series!.first.targetDisease!] = VaxAntigen.fromSeries(
        series: data.series!,
        groupContraindications: groupContraindications,
        vaccineContraindications: vaccineContraindications,
        patient: patient,
      );
    }
  }
  for (final dose in patient.pastDoses) {
    for (final ag in dose.antigens) {
      if (agMap.keys.contains(ag)) {
        dose.targetDisease = ag;
        agMap[ag]!.newDose(dose);
      }
    }
  }
  return agMap;
}

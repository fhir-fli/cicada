import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

// R4 4.0.1 and R4B 4.3.0 CodeSystem-immunization-subpotent-reason.json, read
// 2026-12-24: "partial", "The full volume of the dose was not administered to
// the patient." HL7 Terminology 7.5.0 renames it "partialdose"; both are read.
const _subpotentSystem =
    'http://terminology.hl7.org/CodeSystem/immunization-subpotent-reason';
const _partialCodes = {'partial', 'partialdose'};

/// Whether [immunization] is subpotent only because part of the dose was
/// given (HL7 v2 RXA-20 PA, as the cicada converter writes it).
bool isPartialDose(Immunization immunization) {
  if (!(immunization.isSubpotent?.valueBoolean ?? false)) return false;
  final codings = [
    for (final reason in immunization.subpotentReason ?? <CodeableConcept>[])
      ...?reason.coding,
  ];
  return codings.isNotEmpty &&
      codings.every(
        (c) =>
            c.system?.toString() == _subpotentSystem &&
            _partialCodes.contains(c.code?.toString()),
      );
}

/// Whether a partial dose of [cvx], [volume] mL given, still counts.
/// OpenEvidence 2026-12-24 (oe_answers/v2-followup-2026-12-24.md 3a):
/// rotavirus, "count it"; LAIV, "count it if the vaccine was sneezed out or
/// otherwise expelled. If only one nostril was sprayed, treat it as
/// subpotent": a recorded volume below the full one says only part was
/// sprayed. Every other partial dose stays sub-standard (Table 6-3).
bool partialDoseCounts(String? cvx, [double? volume]) {
  final antigens = antigensFromCvx(cvx);
  if (antigens.contains('Rotavirus')) return true;
  if (!(antigens.contains('Influenza') && isLiveForSpacing(cvx))) {
    return false;
  }
  final full = cvx == null ? null : (fullVolume(cvx) ?? _laivFullVolume());
  return volume == null || full == null || volume >= full;
}

/// The full LAIV volume for a live influenza CVX CDSi lists without one
/// (149 is only an allowable vaccine): the largest volume CDSi gives any
/// live influenza vaccine (0.2 mL for CVX 111 in 4.66).
double? _laivFullVolume() {
  double? most;
  for (final antigen in activeAntigenMap.values) {
    for (final series in antigen.series ?? const <Series>[]) {
      for (final dose in series.seriesDose ?? const <SeriesDose>[]) {
        for (final v in dose.preferableVaccine ?? const <Vaccine>[]) {
          final ml = double.tryParse(v.volume ?? '');
          if (ml != null &&
              isLiveForSpacing(v.cvx) &&
              antigensFromCvx(v.cvx).contains('Influenza') &&
              (most == null || ml > most)) {
            most = ml;
          }
        }
      }
    }
  }
  return most;
}

// Intradermal: HL7 v2 table 0162 "ID", HL7 v3 RouteOfAdministration
// "IDINJ", NCI Thesaurus C38238 (CDC's NCIT route codes).
const _intradermal = {'ID', 'IDINJ', 'C38238'};

/// The full volume of [cvx] in mL: the CDSi preferable vaccine volume. The
/// label is not on disk, so a vaccine CDSi gives no volume for has none.
double? fullVolume(String cvx) {
  for (final antigen in activeAntigenMap.values) {
    for (final series in antigen.series ?? const <Series>[]) {
      for (final dose in series.seriesDose ?? const <SeriesDose>[]) {
        for (final v in dose.preferableVaccine ?? const <Vaccine>[]) {
          if (v.cvx == cvx) {
            final ml = double.tryParse(v.volume ?? '');
            if (ml != null) return ml;
          }
        }
      }
    }
  }
  return null;
}

/// Two partial doses on one day, combined into one dose or sent for review.
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi Table 6-3, which makes every subpotent
/// dose sub-standard. OpenEvidence 2026-12-24 (v2-followup 3): combine only
/// when all five pass: (1) two distinct administrations after deduplication;
/// (2) same date, product, manufacturer and route, not rotavirus, LAIV or
/// intradermal; (3) both amounts known in mL ("999", blank or "1 dose"
/// fails); (4) each below the full volume; (5) together they reach it (CDSi
/// preferable vaccine volume first). "Otherwise show 'Two partial doses same
/// day; review.'"
///
/// Returns the doses to leave out (a duplicate, the second of a combined
/// pair) and writes into [counted] the doses that now count, and into
/// [notes].
Set<VaxDose> combinePartialDoses(
  List<(Immunization, VaxDose)> partials,
  Set<VaxDose> counted,
  List<ClinicalNote> notes,
) {
  final dropped = <VaxDose>{};
  final groups = <String, List<(Immunization, VaxDose)>>{};
  final seen = <String>{};
  for (final p in partials) {
    final (imm, dose) = p;
    if (partialDoseCounts(dose.cvx, dose.volume)) continue;
    // (1) deduplication: one record sent twice is one administration.
    final key =
        imm.id?.valueString ??
        '${dose.dateGiven}|${dose.cvx}|'
            '${dose.mvx}|${dose.volume}|${_route(imm)}';
    if (!seen.add(key)) {
      dropped.add(dose);
      continue;
    }
    (groups['${dose.dateGiven}'] ??= []).add(p);
  }
  for (final day in groups.values) {
    if (day.length < 2) continue;
    // Every record is named in the note's references; the sentence, which a
    // clinician reads (and HL7 version 2 replies carry), names each dose by
    // vaccine and amount, never by id.
    final ids = [for (final (_, d) in day) 'Immunization/${d.doseId}'];
    final full = fullVolume(day.first.$2.cvx);
    final routes = {for (final (i, _) in day) _route(i)};
    final ok =
        day.length == 2 &&
        {for (final (_, d) in day) d.cvx}.length == 1 &&
        {for (final (_, d) in day) d.mvx}.length == 1 &&
        day.first.$2.mvx != null &&
        routes.length == 1 &&
        // (2) "not rotavirus, LAIV or intradermal": a rotavirus partial
        // always counts (3a) and never reaches here; LAIV goes to review.
        !day.any(
          (p) =>
              antigensFromCvx(p.$2.cvx).contains('Influenza') &&
              isLiveForSpacing(p.$2.cvx),
        ) &&
        !_intradermal.contains(routes.single) &&
        full != null &&
        day.every((p) => p.$2.volume != null && p.$2.volume! < full) &&
        day.fold<double>(0, (s, p) => s + p.$2.volume!) >= full;
    if (ok) {
      counted.add(day.first.$2);
      dropped.add(day.last.$2);
      notes.add((
        code: 'partial-doses-combined',
        text:
            'Two partial doses of CVX ${day.first.$2.cvx} on '
            '${day.first.$2.dateGiven} together reach the full ${full}mL; '
            'counted as one dose.',
        references: ids,
        observations: const <String>[],
      ));
    } else {
      notes.add((
        code: 'partial-doses-to-review',
        text:
            'Two partial doses same day; review: '
            '${[for (final (_, d) in day) _named(d)].join(', ')} on '
            '${day.first.$2.dateGiven}. Neither is counted.',
        references: ids,
        observations: const <String>[],
      ));
    }
  }
  return dropped;
}

String? _route(Immunization imm) =>
    imm.route?.coding?.firstOrNull?.code?.valueString;

/// A dose as a sentence names it: vaccine and amount.
String _named(VaxDose d) =>
    'CVX ${d.cvx}${d.volume == null ? '' : ' ${d.volume}mL'}';

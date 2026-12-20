import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// CDSi observation 007, Pregnant.
const String pregnantObservation = '007';

const _icd10cmUri = 'http://hl7.org/fhir/sid/icd-10-cm';

/// The ICD-10-CM code of [concept], without its dot, if it carries one.
String? _icd10cmCode(CodeableConcept? concept) {
  for (final c in concept?.coding ?? const <Coding>[]) {
    if (c.system?.toString() == _icd10cmUri && c.code != null) {
      return c.code.toString().replaceAll('.', '').toUpperCase();
    }
  }
  return null;
}

/// The date a record dates a pregnancy code from: its onset, else the date it
/// was recorded (OpenEvidence 2026-12-19: "prefer the onset date over the
/// recorded date when both exist").
VaxDate? _anchor(Period base, FhirDateTime? recordedDate) {
  final start = base.start?.valueDateTime;
  if (start != null) return VaxDate.fromDateTime(start);
  final recorded = recordedDate?.valueDateTime;
  return recorded == null ? null : VaxDate.fromDateTime(recorded);
}

/// One record asserting Pregnant, with the period its own dates give.
typedef PregnancyRecord =
    ({
      CodeableConcept? code,
      Period period,
      FhirDateTime? recordedDate,
    });

/// The period each pregnancy record counts, in the order given.
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi, adjudicated by OpenEvidence 2026-12-19
/// (cicada CLAUDE.md, "policy answer"). CDSi reads an observation as a fact
/// about the patient; a problem-list pregnancy is often left active, or has no
/// end, long after delivery, and then kept Tdap and RSV vaccine recommended
/// and MMR, varicella, live influenza and HPV vaccine blocked for ever. Each
/// record now counts at most:
/// - its date plus the weeks left to 42 weeks of gestation
///   ([pregnancyWeeksByCode], default [pregnancyFullWeeks]), the earliest
///   ceiling winning among records of one pregnancy: records whose implied
///   last menstrual periods are within 6 weeks of each other;
/// - the short window of an ectopic-without-intrauterine, molar or
///   spontaneous-abortion code ([pregnancyShortCodes]), never grouped and never
///   ended by an end code (O01-O03 are themselves end codes);
/// - for a continuing pregnancy, until the first delivery, postpartum or loss
///   code ([pregnancyEndPrefixes]) dated on or after it, given in [endDates];
/// - until its own abatement, when the record has one.
/// A record with no date at all keeps its period: there is nothing to count
/// from.
List<Period> pregnancyPeriods(
  List<PregnancyRecord> records,
  List<VaxDate> endDates,
) {
  final anchors = [
    for (final r in records) _anchor(r.period, r.recordedDate),
  ];
  final ceilings = List<VaxDate?>.filled(records.length, null);
  // Continuing pregnancies, as (index, implied last menstrual period).
  final continuing = <(int, VaxDate)>[];
  final short = List<bool>.filled(records.length, false);
  for (var i = 0; i < records.length; i++) {
    final anchor = anchors[i];
    if (anchor == null) continue;
    final code = _icd10cmCode(records[i].code);
    final weeks =
        (code == null ? null : pregnancyWeeksByCode[code]) ??
        pregnancyFullWeeks;
    ceilings[i] = anchor.change('$weeks weeks');
    short[i] = code != null && pregnancyShortCodes.contains(code);
    if (!short[i]) {
      continuing.add((
        i,
        anchor.change('-${pregnancyFullWeeks - weeks} weeks'),
      ));
    }
  }
  // "Each code gives its own ceiling, and the earliest ceiling applies. Dates
  // that imply last menstrual periods more than 6 weeks apart belong to
  // different pregnancies."
  // A group is measured from its earliest implied period, so records 0, 5 and
  // 10 weeks apart are two pregnancies, not one chain.
  continuing.sort((a, b) => a.$2.compareTo(b.$2));
  var group = <int>[];
  VaxDate? first;
  void close() {
    if (group.isEmpty) return;
    final earliest = group
        .map((i) => ceilings[i]!)
        .reduce((a, b) => a < b ? a : b);
    for (final i in group) {
      ceilings[i] = earliest;
    }
    group = <int>[];
  }

  for (final (i, lmp) in continuing) {
    if (first != null && first.change('6 weeks') < lmp) {
      close();
      first = null;
    }
    group.add(i);
    first ??= lmp;
  }
  close();

  return [
    for (var i = 0; i < records.length; i++)
      if (anchors[i] == null)
        records[i].period
      else
        Period(
          start: records[i].period.start,
          end:
              _earliest([
                ceilings[i]!,
                if (!short[i]) ...endDates.where((d) => anchors[i]! <= d),
                if (records[i].period.end?.valueDateTime != null)
                  VaxDate.fromDateTime(records[i].period.end!.valueDateTime!),
              ]).toFhirDateTime(),
        ),
  ];
}

VaxDate _earliest(List<VaxDate> dates) => dates.reduce((a, b) => a < b ? a : b);

/// The dates of the [conditions] whose ICD-10-CM code ends a pregnancy
/// (delivery, postpartum, loss; [pregnancyEndPrefixes]), dated by onset or
/// else recorded date. An undated one ends nothing.
List<VaxDate> pregnancyEndDates(List<Condition> conditions, VaxDate birthdate) {
  final dates = <VaxDate>[];
  for (final c in conditions) {
    final code = _icd10cmCode(c.code);
    if (code == null || !pregnancyEndPrefixes.any(code.startsWith)) continue;
    final date = _anchor(periodOfCondition(c, birthdate), c.recordedDate);
    if (date != null) dates.add(date);
  }
  return dates;
}

/// Whether [patient] is pregnant on [date]: an observation 007 whose period
/// covers it, by the test contraindications use (start inclusive, end
/// exclusive, a missing end open).
bool pregnantOn(VaxPatient patient, VaxDate date) =>
    patient.observations.observation?.any(
      (o) => o.observationCode == pregnantObservation && o.isCurrentOn(date),
    ) ??
    false;

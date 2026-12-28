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
  return VaxDate.tryFhir(base.start) ?? VaxDate.tryFhir(recordedDate);
}

/// One record asserting Pregnant, with the period its own dates give.
typedef PregnancyRecord = ({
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
/// - its date plus the weeks left to 42 weeks 6 days of gestation
///   ([pregnancyWeeksByCode], default [pregnancyFullWeeks]), the earliest
///   ceiling winning among records of one pregnancy: records whose implied
///   last menstrual periods are within 6 weeks of each other. OpenEvidence
///   2026-12-24 (engine-pregnancy-dating-recall-2026-12-24.md, 1f): "use 42
///   weeks 6 days. Under the earlier rule, a Z3A.42 record expires the day it
///   is written.";
/// - the short window of an ectopic-without-intrauterine, molar or
///   spontaneous-abortion code ([pregnancyShortCodes]), never grouped and never
///   ended by an end code (O01-O03 are themselves end codes);
/// - for a continuing pregnancy, until the first delivery, postpartum or loss
///   code ([pregnancyEndPrefixes]) given in [endDates] that falls 4 weeks or
///   more after its implied week 0. OpenEvidence 2026-12-24 (1f): "compare the
///   delivery or loss date with week 0, not with the dating record's date.
///   Close the pregnancy if the event falls 4 or more weeks after week 0 (a
///   practical cutoff, not a guideline one)." A Z3A code and Z37.0 recorded
///   the same day then end the pregnancy that day. A record that sets no
///   gestational age of at least 4 weeks (Z34.90, O26.899, Z3A.01) has no
///   week 0 to measure from; it ends at the first end code on or after its
///   own date, the rule before (OpenEvidence 2026-12-19: "a later delivery,
///   postpartum or loss code ends it on its date"). Measured from its latest
///   possible week 0, its own date, a delivery 3 weeks later ended nothing
///   and kept the woman pregnant for 10 months;
/// - until its own abatement, when the record has one.
/// A record with no date at all keeps its period: there is nothing to count
/// from.
List<Period> pregnancyPeriods(
  List<PregnancyRecord> records,
  List<VaxDate> endDates,
) {
  final anchors = [for (final r in records) _anchor(r.period, r.recordedDate)];
  final ceilings = List<VaxDate?>.filled(records.length, null);
  // Continuing pregnancies, as (index, implied last menstrual period).
  final continuing = <(int, VaxDate)>[];
  final short = List<bool>.filled(records.length, false);
  // Each record's implied week 0 (last menstrual period).
  final week0 = List<VaxDate?>.filled(records.length, null);
  // Whether the record sets a gestational age of 4 weeks or more.
  final dated = List<bool>.filled(records.length, false);
  for (var i = 0; i < records.length; i++) {
    final anchor = anchors[i];
    if (anchor == null) continue;
    final code = _icd10cmCode(records[i].code);
    final weeks =
        (code == null ? null : pregnancyWeeksByCode[code]) ??
        pregnancyFullWeeks;
    short[i] = code != null && pregnancyShortCodes.contains(code);
    // 42 weeks 6 days for a continuing pregnancy (1f); a short code keeps
    // its own window.
    ceilings[i] = anchor.change(
      short[i] ? '$weeks weeks' : '$weeks weeks 6 days',
    );
    week0[i] = anchor.change('-${pregnancyFullWeeks - weeks} weeks');
    dated[i] = pregnancyFullWeeks - weeks >= 4;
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
          // A ceiling and an end code are the first day not pregnant; the
          // record's own end is its last day pregnant (R4 Period.end, read
          // 2026-12-27 in hl7.fhir.r4.core#4.0.1
          // StructureDefinition-Period.json, verbatim: "The high value
          // includes any matching date/time.").
          end: _earliest([
            ceilings[i]!.change('-1 day'),
            if (!short[i])
              for (final d in endDates)
                if (dated[i]
                    ? week0[i]!.change('4 weeks') <= d
                    : anchors[i]! <= d)
                  d.change('-1 day'),
            ?VaxDate.tryFhirEnd(records[i].period.end),
          ]).toFhirDateTime(),
        ),
  ];
}

VaxDate _earliest(List<VaxDate> dates) => dates.reduce((a, b) => a < b ? a : b);

// Every address HL7 Terminology (THO 7.5.0 NamingSystem-icd10CM, -CPT,
// -icd10PCS) lists for each system, preferred or not, and the OID form.
const Set<String> _icd10cmUris = {
  _icd10cmUri,
  'http://terminology.hl7.org/CodeSystem/icd10CM',
  'urn:oid:2.16.840.1.113883.6.90',
};
const Set<String> _snomedUris = {
  'http://snomed.info/sct',
  'urn:oid:2.16.840.1.113883.6.96',
};
const Set<String> _cptUris = {
  'http://www.ama-assn.org/go/cpt',
  'urn:oid:2.16.840.1.113883.6.12',
};
const Set<String> _icd10pcsUris = {
  'http://www.cms.gov/Medicare/Coding/ICD10',
  'http://terminology.hl7.org/CodeSystem/icd10PCS',
  'urn:oid:2.16.840.1.113883.6.4',
};

/// Whether [concept] records a delivery, postpartum state or pregnancy loss,
/// in any code system a chart uses for one: ICD-10-CM ([pregnancyEndPrefixes]),
/// SNOMED CT ([pregnancyEndSnomed]), CPT ([pregnancyEndCpt]) or ICD-10-PCS
/// ([pregnancyEndPcsPrefixes]). Grey 2026-12-19: a birth recorded only in
/// SNOMED CT or as a procedure ended nothing.
bool endsPregnancy(CodeableConcept? concept) {
  for (final c in concept?.coding ?? const <Coding>[]) {
    final code = c.code?.toString();
    if (code == null) continue;
    final system = c.system?.toString();
    final upper = code.replaceAll('.', '').toUpperCase();
    if (_icd10cmUris.contains(system) &&
        pregnancyEndPrefixes.any(upper.startsWith)) {
      return true;
    }
    if (_snomedUris.contains(system) && pregnancyEndSnomed.contains(code)) {
      return true;
    }
    if (_cptUris.contains(system) && pregnancyEndCpt.contains(upper)) {
      return true;
    }
    if (_icd10pcsUris.contains(system) &&
        pregnancyEndPcsPrefixes.any(upper.startsWith)) {
      return true;
    }
  }
  return false;
}

/// A record other than a Condition (a Procedure, an Observation) with the
/// period its own date gives.
typedef DatedRecord = ({CodeableConcept? code, Period? period});

/// The dates of the records that end a pregnancy ([endsPregnancy]): each of
/// [conditions] dated by onset or else recorded date, each of [others] by the
/// end of its period, else its start. A CPT global obstetric code (59400,
/// 59510) may carry a period from the first prenatal visit to the postpartum
/// visit; its start is still pregnant, its end is after the birth, and the
/// 42-week ceiling still applies. An undated one ends nothing.
List<VaxDate> pregnancyEndDates(
  List<Condition> conditions,
  VaxDate birthdate, {
  List<DatedRecord> others = const [],
}) {
  final dates = <VaxDate>[];
  for (final c in conditions) {
    if (!endsPregnancy(c.code)) continue;
    // A delivery or loss dated only to the month ends the pregnancy on the
    // month's last day (OpenEvidence 2026-12-27, condition-end-date: "use the
    // last day of that month"; "only a confirmed end of pregnancy should
    // clear"), or on its recorded date when that falls inside the month: a
    // record made after the event cannot predate it.
    final monthStart = VaxDate.tryFhir(c.onsetDateTime);
    final monthEnd = VaxDate.tryFhirEnd(c.onsetDateTime);
    final recorded = VaxDate.tryFhir(c.recordedDate);
    final date = monthEnd == null
        ? _anchor(periodOfCondition(c, birthdate), c.recordedDate)
        : (recorded != null && monthStart! <= recorded && recorded < monthEnd
              ? recorded
              : monthEnd);
    if (date != null) dates.add(date);
  }
  for (final r in others) {
    if (!endsPregnancy(r.code)) continue;
    final date =
        VaxDate.tryFhirEnd(r.period?.end) ??
        VaxDate.tryFhirEnd(r.period?.start);
    if (date != null) dates.add(date);
  }
  return dates;
}

/// Whether [patient] is pregnant on [date]: an observation 007 whose period
/// covers it, by the test contraindications use ([VaxObservation.isCurrentOn]:
/// start and end both included, a missing end open).
bool pregnantOn(VaxPatient patient, VaxDate date) =>
    patient.observations.observation?.any(
      (o) => o.observationCode == pregnantObservation && o.isCurrentOn(date),
    ) ??
    false;

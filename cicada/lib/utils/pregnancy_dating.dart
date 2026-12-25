import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// CDSi observation 170, Onset of pregnancy: the Tdap and maternal RSV
/// pregnancy series count their interval from it (CALCDTINT-9).
const String onsetOfPregnancyObservation = '170';

/// What the chart says about when the current pregnancy began, for the series
/// that count from observation 170.
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi, adjudicated by OpenEvidence 2026-12-24
/// (cicada_generator/lib/crosswalk/oe_answers/
/// engine-pregnancy-dating-recall-2026-12-24.md). CDSi lists one code for
/// observation 170, SNOMED CT 248986005 "Estimated date of conception"; charts
/// rarely carry it, and with no date the Tdap series fell due at birth. The
/// ruling: observation 170 is gestational week 0 ("RSV decides it"), and the
/// chart's dating sources give it.
class PregnancyDating {
  const PregnancyDating({
    this.tdapWeek0,
    this.rsvStartWeek0,
    this.rsvEndShiftDays = 0,
    this.confirmGestationalAge = false,
    this.datesDisagree = false,
    this.missingOutcome = false,
    this.missingOutcomeDue,
    this.rsvNote,
    this.earliestWeek0,
    this.source,
  });

  /// Week 0 for the Tdap series (and the diphtheria and tetanus series that
  /// share it): the latest possible week 0 of the best source (1a "the
  /// single, latest week 0 is adequate"), or the latest week 0 a lower bound
  /// allows (1c: third trimester "Due now"; second trimester "Due no later
  /// than 91 days after the code").
  final VaxDate? tdapWeek0;

  /// Week 0 for the maternal RSV series: the latest possible week 0, "so no
  /// dose is forecast before 32 weeks 0 days" (1a). Null when only a lower
  /// bound is known (1c: "Timing unknown" or "Confirm gestational age"),
  /// except past 37 weeks, where the window has closed.
  final VaxDate? rsvStartWeek0;

  /// Days between the latest and the earliest possible week 0, taken off the
  /// RSV series' end: "RSV end: yes, use the earliest possible week 0" (1a).
  final int rsvEndShiftDays;

  /// Show "confirm gestational age before giving" beside RSV vaccine (1c
  /// third trimester; 1e sources disagree).
  final bool confirmGestationalAge;

  /// Two dating sources disagree by more than 7 days (1e).
  final bool datesDisagree;

  /// The chart holds dating from an earlier pregnancy, more than 6 weeks
  /// apart in week 0, and no delivery or loss record ends it (1f: "treat
  /// week 0 dates more than 6 weeks apart as two pregnancies and flag the
  /// missing outcome").
  final bool missingOutcome;

  /// The due date (week 0 plus 280 days) of the earlier pregnancy whose
  /// outcome is missing: "Confirm the pregnancy due 2026-08-08 ended".
  final VaxDate? missingOutcomeDue;

  /// The RSV confirm note's sentence, when the sources disagree on the RSV
  /// window today (OpenEvidence 2026-12-25, Question 2).
  final String? rsvNote;

  /// The earliest week 0 this pregnancy can have: the earliest possible week
  /// 0 of the best source, or for a lower bound the record date less 42 weeks
  /// 6 days. A dose given on or after it may belong to this pregnancy.
  final VaxDate? earliestWeek0;

  /// What dated the pregnancy, for the note shown beside the forecast.
  final String? source;

  /// Week 0 for [targetDisease]'s series.
  VaxDate? week0For(String targetDisease) =>
      targetDisease == 'RSV' ? rsvStartWeek0 : tdapWeek0;
}

typedef _Source =
    ({
      int tier,
      VaxDate recorded,
      VaxDate latest,
      VaxDate earliest,
      String label,
      String code,
    });

const _loinc = {'http://loinc.org', 'urn:oid:2.16.840.1.113883.6.1'};
const _snomed = {'http://snomed.info/sct', 'urn:oid:2.16.840.1.113883.6.96'};
const _icd10cm = {
  'http://hl7.org/fhir/sid/icd-10-cm',
  'http://terminology.hl7.org/CodeSystem/icd10CM',
  'urn:oid:2.16.840.1.113883.6.90',
};

// 1d: "Rank a clinician's working due date, or one based on ultrasound or
// assisted reproduction, above one based only on last menstrual period
// (11779-6)." LOINC 2.80 (UMLS 2025AB): 11778-8 Delivery date Estimated;
// 11781-2 Delivery date US composite estimate; 11780-4 Delivery date
// Estimated from ovulation date; 53692-0 Delivery date Estimated from
// conception date; 11779-6 Delivery date Estimated from last menstrual
// period. 8665-2 Last menstrual period start date "is week 0 itself".
const _dueDateTier1 = {'11778-8', '11781-2', '11780-4', '53692-0'};
const _dueDateTier2 = {'11779-6'};
const _lastMenstrualPeriod = '8665-2';
// Gestational age: 11884-4 Estimated, 11885-1 Estimated from last menstrual
// period, 18185-9 Gestational age, 49051-6 Gestational age in weeks.
const _gestationalAge = {'11884-4', '11885-1', '18185-9', '49051-6'};
// CDSi's one coded value for observation 170.
const _conceptionDate = '248986005';

/// The current pregnancy's dating, from [conditions] and [observations], or
/// null when nothing dates it. [endDates] are the delivery and loss dates
/// ([pregnancyEndDates]): a source belongs to an earlier pregnancy when one
/// falls 4 or more weeks after its week 0 and by [assessmentDate], or when
/// its 42 weeks 6 days have passed (1f).
PregnancyDating? pregnancyDating({
  required List<Condition> conditions,
  required List<Observation> observations,
  required List<VaxDate> endDates,
  required VaxDate assessmentDate,
}) {
  final exact = <_Source>[];
  // Lower bounds: (latest week 0 the record allows, weeks, label).
  final bounds = <(VaxDate, int, String)>[];

  bool current(VaxDate latest, VaxDate earliest) =>
      assessmentDate <= latest.change('42 weeks 6 days') &&
      !endDates.any(
        (d) => earliest.change('4 weeks') <= d && d <= assessmentDate,
      );

  void addExact(
    int tier,
    VaxDate recorded,
    VaxDate week0,
    int rangeDays,
    String label, {
    String code = '',
  }) {
    if (assessmentDate < recorded) return;
    final earliest = week0.change('-$rangeDays days');
    if (!current(week0, earliest)) return;
    exact.add((
      tier: tier,
      recorded: recorded,
      latest: week0,
      earliest: earliest,
      label: label,
      code: code,
    ));
  }

  // A lower bound counts only while its own pregnancy can still last: to the
  // ceiling pregnancy_period.dart gives the code (date plus the weeks
  // pregnancy_rules.dart leaves it, plus 6 days, 1f), and until an end record
  // 4 or more weeks after its latest week 0. Without this a Z3A.49 from a
  // pregnancy two years earlier closed RSV in the current one.
  void addBound(VaxDate date, int weeks, int remaining, String label) {
    final week0 = date.change('-$weeks weeks');
    if (assessmentDate > date.change('$remaining weeks 6 days')) return;
    if (endDates.any(
      (d) => week0.change('4 weeks') <= d && d <= assessmentDate,
    )) {
      return;
    }
    bounds.add((week0, weeks, label));
  }

  for (final c in conditions) {
    // 1a: "prefer the encounter date (admission date for inpatient stays),
    // then the recorded date. A FHIR onset date may hold the start of the
    // pregnancy, so use it only if it agrees with the others." No encounter
    // is read here, so the recorded date, then the onset.
    final date =
        _date(c.recordedDate) ??
        (c.onsetX is FhirDateTime ? _date(c.onsetX! as FhirDateTime) : null) ??
        (c.onsetX is Period ? _date((c.onsetX! as Period).start) : null);
    if (date == null || assessmentDate < date) continue;
    for (final coding in c.code?.coding ?? const <Coding>[]) {
      if (!_icd10cm.contains(coding.system?.toString())) continue;
      final code = coding.code?.toString().replaceAll('.', '').toUpperCase();
      if (code == null) continue;
      final z3a = RegExp(r'^Z3A(\d\d)$').firstMatch(code);
      if (z3a != null) {
        final n = int.parse(z3a.group(1)!);
        // 1a: Z3A.08 to Z3A.42, completed weeks, "both ends of the 6-day
        // range".
        if (n >= 8 && n <= 42) {
          addExact(4, date, date.change('-$n weeks'), 6, 'ICD-10-CM Z3A.$n');
        } else if (n == 49) {
          // 1c: "Z3A.49 | Beyond 42 weeks | Due now if not given | Window
          // closed": at least 43 weeks.
          addBound(
            date,
            43,
            pregnancyWeeksByCode['Z3A49'] ?? 2,
            'ICD-10-CM Z3A.49',
          );
        }
        // Z3A.00, Z3A.01: "Timing unknown".
        continue;
      }
      // A code whose title sets a lowest gestational age (trimester, "at or
      // after 37 weeks"): pregnancy_rules.dart counts 42 minus that age.
      final remaining = pregnancyWeeksByCode[code];
      if (remaining == null || pregnancyShortCodes.contains(code)) continue;
      final weeks = pregnancyFullWeeks - remaining;
      if (weeks <= 0) continue;
      addBound(date, weeks, remaining, 'ICD-10-CM ${coding.code}');
    }
  }

  for (final o in observations) {
    final status = o.status.toString();
    if (status == 'entered-in-error' || status == 'cancelled') continue;
    final recorded = _effective(o);
    if (recorded == null) continue;
    for (final coding in o.code.coding ?? const <Coding>[]) {
      final system = coding.system?.toString();
      final code = coding.code?.toString();
      if (code == null) continue;
      if (_loinc.contains(system)) {
        final value =
            o.valueX is FhirDateTime ? _date(o.valueX! as FhirDateTime) : null;
        if (_dueDateTier1.contains(code) && value != null) {
          addExact(
            1,
            recorded,
            value.change('-280 days'),
            0,
            'LOINC $code',
            code: code,
          );
        } else if (_dueDateTier2.contains(code) && value != null) {
          addExact(2, recorded, value.change('-280 days'), 0, 'LOINC $code');
        } else if (code == _lastMenstrualPeriod && value != null) {
          addExact(2, recorded, value, 0, 'LOINC $code');
        } else if (_gestationalAge.contains(code) && o.valueX is Quantity) {
          final age = _gestationalDays(o.valueX! as Quantity);
          if (age != null) {
            // 1d: "Whole-week values carry the same 6-day uncertainty as
            // Z3A."
            addExact(
              3,
              recorded,
              recorded.change('-${age.$1} days'),
              age.$2,
              'LOINC $code',
            );
          }
        }
      } else if (_snomed.contains(system) && code == _conceptionDate) {
        final value =
            o.valueX is FhirDateTime ? _date(o.valueX! as FhirDateTime) : null;
        // 1b: "Subtract 14 days when it comes from a chart."
        if (value != null) {
          addExact(5, recorded, value.change('-14 days'), 0, 'SNOMED CT $code');
        }
      }
    }
  }

  if (exact.isEmpty && bounds.isEmpty) return null;

  // Days between two week 0 ranges, 0 when they overlap ("after allowing
  // for the Z3A range", 1e).
  int gap(_Source a, _Source b) =>
      a.earliest > b.latest
          ? a.earliest.difference(b.latest).inDays
          : b.earliest > a.latest
          ? b.earliest.difference(a.latest).inDays
          : 0;

  // Two pregnancies or one with conflicting dates. OpenEvidence 2026-12-25
  // (oe_answers/engine-pregnancy-split-rsv-note-2026-12-25.md, Question 1)
  // narrows 1f's 6-week rule: "a gap over 6 weeks makes two pregnancies
  // possible, not proven". The newest source (latest week 0) belongs to the
  // current pregnancy; for an older source more than 6 weeks (42 days) away,
  // ranges allowed for:
  // 1. a gestational-age observation or Z3A code "recorded after the later
  //    pregnancy's conception (its week 0 + 14 days): one pregnancy, dates
  //    in conflict";
  // 2. a due date "first entered before that conception: two pregnancies;
  //    flag the missing outcome";
  // 3. a due date "first entered after conception but before 14 weeks 0
  //    days of the later pregnancy: two pregnancies, provisionally";
  // 4. a due date "first entered at 14 weeks 0 days or later: one pregnancy,
  //    dates in conflict".
  // "Age at entry: use the earliest possible week 0 for the Z3A code". A
  // gestational-age observation or Z3A code recorded before conception is an
  // earlier pregnancy's. "A later independent observation that matches the
  // set-aside due date should reverse a split": a split source within 7 days
  // of a kept older source is kept. The entry date is the observation's
  // effective date; nothing on a FHIR Observation says the value was first
  // entered then, which the ruling asks for (an import date: "treat the
  // sources as in conflict").
  var missingOutcome = false;
  VaxDate? missingOutcomeDue;
  if (exact.isNotEmpty) {
    final newest = exact.reduce((a, b) => a.latest > b.latest ? a : b);
    final conception = newest.earliest.change('14 days');
    final fourteenWeeks = newest.earliest.change('14 weeks');
    final split = <_Source>[];
    for (final src in exact) {
      if (gap(src, newest) <= 42) continue;
      // Gestational-age observations and Z3A codes "describe the patient on
      // that day". A last menstrual period (8665-2) and a conception date
      // (248986005) are entered dates that persist like a due date (week 0
      // and week 0 + 14 days of the same pregnancy), so they take the
      // due-date rules: our reading; the ruling names only due dates.
      final observedThatDay = src.tier == 3 || src.tier == 4;
      final samePregnancy =
          observedThatDay
              ? src.recorded >= conception
              : src.recorded >= fourteenWeeks;
      if (!samePregnancy) split.add(src);
    }
    final keptOlder = exact.where(
      (src) => gap(src, newest) > 42 && !split.contains(src),
    );
    split.removeWhere((src) => keptOlder.any((k) => gap(src, k) <= 7));
    if (split.isNotEmpty) {
      missingOutcome = true;
      final last = split.reduce((a, b) => a.latest > b.latest ? a : b);
      missingOutcomeDue = last.latest.change('280 days');
    }
    exact.removeWhere(split.contains);
  }

  if (exact.isNotEmpty) {
    final best = exact.map((s) => s.tier).reduce((a, b) => a < b ? a : b);
    final top = exact.where((s) => s.tier == best).toList();
    // 1d: "Exception: keep a due date set by earlier reliable ultrasound over
    // one from a later scan." Of several ultrasound due dates (LOINC 11781-2)
    // only the first recorded stays.
    final scans =
        top.where((s) => s.code == '11781-2').toList()
          ..sort((a, b) => a.recorded.compareTo(b.recorded));
    if (scans.length > 1) {
      top.removeWhere((s) => scans.skip(1).contains(s));
    }
    late VaxDate latest;
    late VaxDate earliest;
    if (best == 4) {
      // 1d: "Within Z3A codes, combine them. Use the overlap of their 6-day
      // ranges. If they do not overlap, use the median week 0."
      latest = top.map((s) => s.latest).reduce((a, b) => a < b ? a : b);
      earliest = top.map((s) => s.earliest).reduce((a, b) => a > b ? a : b);
      if (latest < earliest) {
        final sorted = top.map((s) => s.latest).toList()..sort();
        latest = sorted[sorted.length ~/ 2];
        earliest = latest.change('-6 days');
      }
    } else {
      // 1d: within due dates and gestational-age observations "the most
      // recently recorded wins".
      top.sort((a, b) => b.recorded.compareTo(a.recorded));
      latest = top.first.latest;
      earliest = top.first.earliest;
    }
    // 1e: "Lower the threshold to more than 7 days, after allowing for the
    // Z3A range."
    final chosen = (
      tier: best,
      recorded: assessmentDate,
      latest: latest,
      earliest: earliest,
      label: '',
      code: '',
    );
    final disagree = exact.any((s) => gap(s, chosen) > 7);
    // OpenEvidence 2026-12-25 (Question 2): "drop the 7-day gate"; "Compare
    // three states (before, inside, after)"; "Show the note when no week 0
    // in a source's range gives the same state ... as the top-ranked
    // source." The window is 32 weeks 0 days (224 days) through 36 weeks 6
    // days (258 days) from week 0.
    _RsvState stateAt(VaxDate week0) =>
        assessmentDate < week0.change('224 days')
            ? _RsvState.before
            : assessmentDate > week0.change('258 days')
            ? _RsvState.after
            : _RsvState.inside;
    Set<_RsvState> states(VaxDate from, VaxDate to) => {
      for (var w = from; w <= to; w = w.change('1 day')) stateAt(w),
    };
    // The top-ranked source's state, by the dates the forecast uses (1a):
    // open on its latest week 0, close on its earliest.
    final topState =
        assessmentDate < latest.change('224 days')
            ? _RsvState.before
            : assessmentDate > earliest.change('258 days')
            ? _RsvState.after
            : _RsvState.inside;
    final odd = exact.where(
      (src) => !states(src.earliest, src.latest).contains(topState),
    );
    String? rsvNote;
    var rsvStart = latest;
    var rsvShift = latest.difference(earliest).inDays;
    if (odd.isNotEmpty) {
      // The source the chosen dates came from: for Z3A codes combined by
      // the median, the one whose week 0 it is.
      final chosen = top.firstWhere((x) => x.latest == latest);
      final other =
          odd.where((x) => x.label != chosen.label).firstOrNull ?? odd.first;
      // Two sources with the same code are told apart by their dates.
      final same = other.label == chosen.label;
      final topLabel =
          same ? '${chosen.label} of ${chosen.recorded}' : chosen.label;
      final otherLabel =
          same ? '${other.label} of ${other.recorded}' : other.label;
      final otherStates = states(other.earliest, other.latest);
      // One state reads as OpenEvidence worded it ("suggests under 32
      // weeks"); a range spanning two states reads as its gestational ages
      // today.
      final suggests =
          otherStates.length == 1
              ? otherStates.single.suggests
              : '${_age(assessmentDate, other.latest)} to '
                  '${_age(assessmentDate, other.earliest)}';
      // "At the closing edge: mark it for same-day confirmation, since
      // waiting can forfeit the dose. Infant antibody is the fallback." The
      // edge is reached when one source puts today inside the window and
      // another after it, whichever is top-ranked.
      final every = {
        topState,
        for (final x in exact) ...states(x.earliest, x.latest),
      };
      final closing =
          every.contains(_RsvState.inside) && every.contains(_RsvState.after);
      rsvNote =
          'RSV ${topState.byTop} by $topLabel; $otherLabel suggests '
          '$suggests. Confirm gestational age before giving.'
          '${closing ? ' Confirm today: waiting can forfeit the dose; infant '
                  'RSV antibody is the fallback.' : ''}';
      // "if dating cannot be confirmed, offer the dates on which all sources
      // agree": open on the latest week 0 of any source, close on the
      // earliest. None agree, or the agreed days are past: "show neither
      // 'due' nor 'too late'", so no RSV week 0 and the series is timing
      // unknown.
      final hi = exact.map((x) => x.latest).reduce((a, b) => a > b ? a : b);
      final lo = exact.map((x) => x.earliest).reduce((a, b) => a < b ? a : b);
      rsvStart = hi;
      rsvShift = hi.difference(lo).inDays;
    }
    final agreedEnd = rsvStart.change('258 days').change('-$rsvShift days');
    final agreedEmpty =
        rsvNote != null &&
        (rsvStart.change('224 days') > agreedEnd || assessmentDate > agreedEnd);
    return PregnancyDating(
      tdapWeek0: latest,
      rsvStartWeek0: agreedEmpty ? null : rsvStart,
      rsvEndShiftDays: rsvShift,
      confirmGestationalAge: rsvNote != null,
      rsvNote: rsvNote,
      datesDisagree: disagree,
      missingOutcome: missingOutcome,
      missingOutcomeDue: missingOutcomeDue,
      earliestWeek0: earliest,
      source: top.map((s) => s.label).toSet().join(', '),
    );
  }

  // Only lower bounds: the tightest is the earliest week 0 any allows.
  bounds.sort((a, b) => a.$1.compareTo(b.$1));
  final (week0, weeks, label) = bounds.first;
  return PregnancyDating(
    earliestWeek0: week0.change('$weeks weeks').change('-42 weeks 6 days'),
    missingOutcome: missingOutcome,
    missingOutcomeDue: missingOutcomeDue,
    tdapWeek0: week0,
    // 1c: past 37 weeks the RSV window has closed; a dated week 0 lets the
    // series say so.
    rsvStartWeek0: weeks >= 37 ? week0 : null,
    // 1c: third trimester, "Confirm gestational age" for RSV.
    confirmGestationalAge: weeks >= 28 && weeks < 37,
    source: '$label (at least $weeks weeks)',
  );
}

VaxDate? _date(FhirDateTime? d) {
  final v = d?.valueDateTime;
  return v == null ? null : VaxDate.fromDateTime(v);
}

VaxDate? _effective(Observation o) =>
    switch (o.effectiveX) {
      final FhirDateTime d => _date(d),
      final Period p => _date(p.end) ?? _date(p.start),
      final FhirInstant i =>
        i.valueDateTime == null ? null : VaxDate.fromDateTime(i.valueDateTime!),
      _ => null,
    } ??
    (o.issued?.valueDateTime == null
        ? null
        : VaxDate.fromDateTime(o.issued!.valueDateTime!));

/// A gestational age as (days, uncertainty in days): weeks in whole numbers
/// carry 6 days (1d), days carry none. UCUM wk and d, and the words.
(int, int)? _gestationalDays(Quantity q) {
  final value = q.value?.valueDouble;
  if (value == null || value < 0) return null;
  final unit = (q.code?.toString() ?? q.unit?.valueString ?? '').toLowerCase();
  if (const {'wk', 'week', 'weeks', 'w'}.contains(unit)) {
    final whole = value == value.roundToDouble();
    return ((value * 7).round(), whole ? 6 : 0);
  }
  if (const {'d', 'day', 'days'}.contains(unit)) return (value.round(), 0);
  return null;
}

/// Where today falls against a week 0's RSV window (OpenEvidence 2026-12-25).
enum _RsvState {
  before('not yet due', 'under 32 weeks'),
  inside('due', '32 weeks 0 days to 36 weeks 6 days'),
  after('window closed', '37 weeks or more');

  const _RsvState(this.byTop, this.suggests);

  /// How the top-ranked source's state reads: "RSV due by ...".
  final String byTop;

  /// How another source's state reads: "... suggests under 32 weeks".
  final String suggests;
}

/// Gestational age on [on] from [week0], as "31 weeks 3 days".
String _age(VaxDate on, VaxDate week0) {
  final days = on.difference(week0).inDays;
  return '${days ~/ 7} weeks ${days % 7} days';
}

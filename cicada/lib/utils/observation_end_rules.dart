import 'package:cicada/cicada.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// What a record's end date does to a CDSi observation. CDSi gives a patient
/// observation one date ("A patient observation must have exactly one
/// observation date", logic specification v4.6 DEFPATIENT-012, read
/// 2026-12-27 in logic-spec-acip-rec-4.6.txt, verbatim) and no rule for an
/// end. OpenEvidence 2026-12-27 (oe_answers/condition-end-date-2026-12-27.md)
/// ruled by type: a temporary state (acute illness, pregnancy) clears on its
/// end date; a one-time event (transplant) is timed from the event, so an end
/// date does "Nothing"; a permanent history (anaphylaxis to a vaccine
/// component, intussusception or SCID for rotavirus) "Does not clear; flag
/// for clinician review"; a state with a waiting period "Starts the waiting
/// period; does not clear the condition" ([waitingPeriods]).

/// Observations that last: an end date never clears them. Every allergy
/// observation, plus family history of altered immunocompetence (012), SCID
/// (013), intussusception (028), encephalopathy within 7 days of a pertussis
/// vaccine dose (079), thrombosis with thrombocytopenia after a COVID-19
/// vaccine (209), history or presence of atopic dermatitis in the patient
/// (224) or a household contact (225) and birth mother given RSV vaccine in
/// pregnancy (278).
final Set<String> lastingObservations = {
  ...severeAllergyObservations,
  ...nonSevereAllergyObservations,
  '012',
  '013',
  '028',
  '079',
  '209',
  '224',
  '225',
  '278',
};

/// Transplants, timed from the event: an end date does nothing. 004
/// Recipient of a hematopoietic stem cell transplant, 157 Solid organ
/// transplantation, 268 Islet transplantation, 269 Transplantation. 171, the
/// transplant's date, keeps an end as the latest the transplant can have been
/// ([undatedTransplant]).
const Set<String> transplantObservations = {'004', '157', '268', '269'};

/// CDSi 171, Date of hematopoietic stem cell transplant.
const String transplantDateObservation = '171';

/// CDSi 004, Recipient of a hematopoietic stem cell transplant.
const String stemCellTransplantObservation = '004';

/// CDSi 120, Begin Date of antiviral therapy [ART].
const String artBeginObservation = '120';

/// Whether an end date leaves observation [code] as it was.
bool observationIgnoresEnd(String? code) =>
    lastingObservations.contains(code) || transplantObservations.contains(code);

/// Whether an end date leaves [observation] as it was, by its own rule or by
/// what its record names ([VaxObservation.endIgnored]).
bool _ignoresEnd(VaxObservation observation) =>
    observation.endIgnored ||
    observationIgnoresEnd(observation.observationCode);

/// How long an observation keeps its contraindication around the record's
/// dates, as CDC writes them ("3 months", "48 hours"): [before] a therapy
/// starts; [afterEvent] from an immune globulin or blood product given, its
/// end ignored (OpenEvidence 2026-12-27: one-time event, an end date does
/// "Nothing; time from the event itself"); [afterEnd] from the last day of a
/// therapy or medicine, ongoing while it has no end (the ruling: "Medication
/// end dates usually mean the last day taken, so the patient is still
/// exposed that day").
typedef WaitingPeriod = ({
  String? before,
  String? afterEvent,
  String? afterEnd,
});

/// CDC's own waiting periods, read from each observation's contraindication
/// text in the active schedule supporting data (4.66: 17 immune globulin and
/// blood products "administered/received ... in the previous N months"; 033
/// influenza antivirals and 035 antimicrobials "taken ... within the previous
/// 48/72 hours"; 168 chemotherapy "including 14 days before the start of
/// therapy and 3 months after the completion of therapy").
Map<String, WaitingPeriod> get waitingPeriods {
  final out = <String, WaitingPeriod>{};
  final product = RegExp(
    r'(?:administered|received)\b[^.]*?\bin the previous (\d+) (months?)',
    caseSensitive: false,
  );
  final taken = RegExp(
    r'within the previous (\d+) (hours?|days?)',
    caseSensitive: false,
  );
  final completion = RegExp(
    r'(\d+) (months?|days?) after the completion',
    caseSensitive: false,
  );
  final before = RegExp(
    r'(\d+) (days?|weeks?) before the start',
    caseSensitive: false,
  );
  String? span(RegExpMatch? m) =>
      m == null ? null : '${m.group(1)} ${m.group(2)!.toLowerCase()}';

  for (final o
      in activeScheduleData.observations?.observation ??
          const <VaxObservation>[]) {
    final code = o.observationCode;
    final text = o.contraindicationText;
    if (code == null || text == null) continue;
    final p = product.firstMatch(text);
    final t = taken.firstMatch(text);
    final c = completion.firstMatch(text);
    final b = before.firstMatch(text);
    if (p == null && t == null && c == null && b == null) continue;
    out[code] = (
      before: span(b),
      afterEvent: span(p),
      afterEnd: span(t) ?? span(c),
    );
  }
  // CDC's contraindication text gives immunosuppressive (158) and radiation
  // (159) therapy no waiting period. OpenEvidence 2026-12-28
  // (oe_answers/therapy-wait-hiv-mmr-2026-12-28.md): "Immunosuppressive
  // therapy, drug unknown | 3 months"; "Radiation therapy | 3 months"; before
  // therapy, "Days 1-14 before the start: block".
  for (final code in therapyObservations) {
    out[code] ??= (before: '14 days', afterEvent: null, afterEnd: '3 months');
  }
  return out;
}

/// CDSi 158 Immunosuppressive therapy and 159 Radiation therapy.
const Set<String> therapyObservations = {'158', '159'};

/// Notes around immunosuppressive and radiation therapy (OpenEvidence
/// 2026-12-28): "Days 15-28 before the start: show a caution, not a block";
/// and for immunosuppressive therapy, "From 3 to 6 months, add a note: 'If
/// this was an anti-B-cell drug, wait at least 6 months.'" [observations]
/// are as read, before [withEndRules].
List<ClinicalNote> therapyWaitNotes(
  List<VaxObservation> observations,
  VaxDate assessedOn,
  Map<String, Set<SupportingResource>> sources,
) {
  List<String> refs(String code) => [
    for (final s in sources[code] ?? const <SupportingResource>{}) ?s.reference,
  ];
  final notes = <ClinicalNote>[];
  for (final code in therapyObservations) {
    final mine = observations.where((o) => o.observationCode == code);
    if (mine.isEmpty) continue;
    final title = mine.first.observationTitle ?? 'Therapy';
    final soon = mine
        .map((o) => VaxDate.tryFhir(o.period?.start))
        .whereType<VaxDate>()
        .where(
          (s) =>
              s.change('-28 days') <= assessedOn &&
              assessedOn < s.change('-14 days'),
        )
        .toList();
    if (soon.isNotEmpty) {
      notes.add((
        code: 'therapy-starting-soon',
        text:
            '$title starts on ${soon.reduce((a, b) => a < b ? a : b)}. Live '
            'vaccines are best given at least 4 weeks before it starts and '
            'are not given in the 14 days before.',
        references: refs(code),
        observations: [code],
      ));
    }
    if (code != '158') continue;
    final ends = mine
        .map((o) => VaxDate.tryFhirEnd(o.period?.end))
        .whereType<VaxDate>()
        .toList();
    final ongoing = mine.any((o) => o.period?.end == null);
    if (ongoing || ends.isEmpty) continue;
    final end = ends.reduce((a, b) => a > b ? a : b);
    if (end.change('3 months') <= assessedOn &&
        assessedOn < end.change('6 months')) {
      notes.add((
        code: 'anti-b-cell-wait',
        text:
            'Immunosuppressive therapy ended on $end. If this was an '
            'anti-B-cell drug, wait at least 6 months before a live vaccine.',
        references: refs(code),
        observations: [code],
      ));
    }
  }
  return notes;
}

/// [observations] with the end rules applied (OpenEvidence 2026-12-27): the
/// end dropped from every one that ignores it ([observationIgnoresEnd]), and
/// CDC's waiting periods ([waitingPeriods]) added ([_waited]).
List<VaxObservation> withEndRules(List<VaxObservation> observations) {
  final waits = waitingPeriods;
  return [
    for (final o in observations)
      // A transplant with a wait (WHO data's 004) is timed from its start, so
      // it takes the wait and not the plain "ignore the end".
      if (waits[o.observationCode] case final w? when w.afterEvent != null)
        o.copyWith(period: _waited(o.period, w))
      else if (_ignoresEnd(o) && o.period?.end != null)
        o.copyWith(period: Period(start: o.period!.start))
      else if (waits[o.observationCode] case final w?)
        o.copyWith(period: _waited(o.period, w))
      else
        o,
  ];
}

/// The last day [span] after [base] still blocks. A span in months or days
/// ends the day before it has passed: a dose on the day the interval ends is
/// not early, as for CDSi's minimum intervals. A span in hours, with only
/// dates to go on, is rounded up to whole days after [base] (48 hours: the
/// second day after), since a dose taken late on [base] is under 48 hours
/// old all of the next day but one.
VaxDate _lastBlocked(VaxDate base, String span) {
  final parts = span.split(' ');
  if (parts.last.startsWith('hour')) {
    return base.change('${(int.parse(parts.first) + 23) ~/ 24} days');
  }
  return base.change(span).change('-1 day');
}

/// [period] widened by [wait].
Period? _waited(Period? period, WaitingPeriod wait) {
  final start = VaxDate.tryFhir(period?.start);
  final end = VaxDate.tryFhirEnd(period?.end);
  final from = wait.before != null && start != null
      ? start.change('-${wait.before}')
      : start;
  VaxDate? to;
  if (wait.afterEvent != null) {
    // Timed from the event; its end does nothing, except as the latest
    // possible date of an event with no date of its own (OpenEvidence
    // 2026-12-27: "It may be used only as the latest possible date of a
    // one-time event").
    final event = start ?? end;
    to = event == null ? null : _lastBlocked(event, wait.afterEvent!);
  } else if (wait.afterEnd != null) {
    // Ongoing while it has no end.
    to = end == null ? null : _lastBlocked(end, wait.afterEnd!);
  } else {
    to = end;
  }
  if (from == null && to == null) return period;
  return Period(start: from?.toFhirDateTime(), end: to?.toFhirDateTime());
}

/// A note for each lasting observation that counts on [assessedOn] only
/// because its end date is ignored: OpenEvidence 2026-12-27, "flag for
/// clinician review". [observations] are as read, before [withEndRules].
List<ClinicalNote> endedLastingNotes(
  List<VaxObservation> observations,
  VaxDate assessedOn,
  Map<String, Set<SupportingResource>> sources,
) {
  final notes = <ClinicalNote>[];
  final codes = {
    for (final o in observations)
      if (lastingObservations.contains(o.observationCode) || o.endIgnored)
        o.observationCode!,
  };
  for (final code in codes.toList()..sort()) {
    final mine = observations.where((o) => o.observationCode == code);
    // Open on [assessedOn]: started, and no end on or before it. A
    // Condition's end here is its abatement as written, the first day over;
    // another record's end is its own last day, so its note comes a day
    // early, which only shows the review note on that day.
    bool open(VaxObservation o) {
      final start = VaxDate.tryFhir(o.period?.start) ?? VaxDate.min();
      final end = VaxDate.tryFhirEnd(o.period?.end);
      return start <= assessedOn && (end == null || assessedOn < end);
    }

    if (mine.any(open)) continue;
    final ended = mine.where(
      (o) =>
          (lastingObservations.contains(code) || o.endIgnored) &&
          o.period?.end != null &&
          (VaxDate.tryFhir(o.period?.start) ?? VaxDate.min()) <= assessedOn,
    );
    if (ended.isEmpty) continue;
    final title = mine.first.observationTitle ?? 'Observation $code';
    final end = ended
        .map((o) => VaxDate.tryFhirEnd(o.period!.end)!)
        .reduce((a, b) => a > b ? a : b);
    notes.add((
      code: 'ended-record-still-counts',
      text:
          '$title: the record ends on $end, but this does not clear, so it '
          'still counts. Review the record.',
      references: [
        for (final s in sources[code] ?? const <SupportingResource>{})
          ?s.reference,
      ],
      observations: [code],
    ));
  }
  return notes;
}

/// CALCDTINT-9: "the observation date of the most recent active patient
/// observation" [code]: the latest start among [observations]. With no start
/// anywhere there is no event date: OpenEvidence 2026-12-27 (question 2),
/// "An end date is never substituted for a missing event date. It may be
/// used only as the latest possible date of a one-time event, and any
/// resulting forecast is labelled provisional." A transplant date (171)
/// known only by an end is therefore a latest possible date, read by
/// [undatedTransplant] with the other dates a transplant was recorded on.
/// A transplant date with no day or no month is the last day it can mean:
/// doses count only when shown to follow the transplant (OpenEvidence
/// 2026-12-29).
VaxDate? observationEventDate(
  List<VaxObservation>? observations,
  String? code,
) {
  if (code == null || observations == null) return null;
  final transplant = int.tryParse(code) == int.parse(transplantDateObservation);
  final mine = observations.where((o) => o.codeAsInt == int.tryParse(code));
  final latest = mine
      .map(
        (o) => transplant
            ? VaxDate.tryFhirEnd(o.period?.start)
            : VaxDate.tryFhir(o.period?.start),
      )
      .whereType<VaxDate>()
      .fold<VaxDate?>(null, (a, b) => a == null || b > a ? b : a);
  // A transplant record that says only "no later than" a day after the
  // latest dated one may be a later transplant, so the dated one is not the
  // most recent known (OpenEvidence 2026-12-27: "If there was more than one
  // transplant, time from the most recent"); [undatedTransplant] takes over.
  if (transplant &&
      latest != null &&
      mine.any(
        (o) =>
            o.period?.start == null &&
            (VaxDate.tryFhirEnd(o.period?.end) ?? latest) > latest,
      )) {
    return null;
  }
  return latest;
}

/// A hematopoietic stem cell transplant recorded (004) with no transplant
/// date ([observationEventDate] gives none): [noLaterThan] is the latest
/// day the records allow the most recent transplant, null when no record
/// gives one. With transplant date records (171) it is the latest day any of
/// them allows, a start or an end (OpenEvidence 2026-12-27: "show
/// 'transplant date needed', with end date + 6 months as a provisional
/// latest date"; "If there was more than one transplant, time from the most
/// recent"). When none of them gives a day it is the earliest date a
/// recipient record (004) was recorded on (2026-12-29: "the date a
/// 'transplant status' code was first recorded"). [openEnded] when a record
/// gives no latest day ([TransplantWhen]), so that no day is the latest
/// ([transplantDatePeriod]).
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi (CALCDTINT-9 with Table 6-17, which
/// assumes 01/01/1900 for the missing date, so every dose counts).
/// OpenEvidence 2026-12-29 (oe_answers/undated-transplant-hib-2026-12-29.md):
/// "Count none of the doses on record unless one can be shown to fall at
/// least 6 months after the transplant", and "The transplant happened between
/// birth and the date a 'transplant status' code was first recorded", so that
/// date is the latest the transplant can have been. A date without a day or
/// a month is read as the last day it can mean ([VaxDate.tryFhirEnd]), and
/// one before the birth date [dob] shows nothing ([TransplantWhen]), so no
/// dose before 6 months of age counts: "Before age 6 months | Never | Cannot
/// be 6 months after any transplant". CDC mode only: WHO mode
/// numbers its observations its own way.
typedef UndatedTransplant = ({VaxDate? noLaterThan, bool openEnded});

/// What one record says about when a stem cell transplant was: the day it
/// was [on], or only a day it was [noLaterThan].
///
/// Only a single date is the transplant's date: a dateTime (one with no day
/// or month is the last day it can mean, [VaxDate.tryFhirEnd]; OpenEvidence
/// 2026-12-29 asks for "month and year, or best estimate" and says "An
/// approximate year is enough"), or a period that starts and ends on one
/// day. Anything that spans days says only that the transplant was no later
/// than its last day: a period, an age or an age range (the last day of the
/// age, [lastDayOfAge]), a Condition with an abatement. OpenEvidence
/// 2026-12-27: an end date "may be used only as the latest possible date of
/// a one-time event". A date before birth says nothing: "The transplant
/// happened between birth and the date a 'transplant status' code was first
/// recorded".
///
/// A record with no latest day ([noEarlierThan]) shows a transplant at or
/// after that day, so it may be the most recent one. Such records, each
/// read 2026-12-30 in hl7.fhir.r4b.core#4.3.0 (StructureDefinition-Period,
/// -Range and -Quantity.json): a period with a start only (Period.end: "If
/// the end of the period is missing, it means no end was known or planned
/// at the time the instance was created"); an age range with only a lower
/// age (Range.high: "If the high element is missing, the high boundary is
/// not known"); an age "older than" (Quantity.comparator: "if the
/// comparator is "<" , then the real value is < stated value"); and a
/// Condition whose abatement is given and gives no latest day, for which
/// [noEarlierThan] is the birth date. Then:
/// while such a record stands the transplant has no latest day at all
/// (OpenEvidence 2026-12-27: "If there was more than one transplant, time
/// from the most recent").
typedef TransplantWhen = ({
  VaxDate? on,
  VaxDate? noLaterThan,
  VaxDate? noEarlierThan,
});

/// [TransplantWhen] from a record's one date ([point]) or period.
TransplantWhen transplantWhen(
  Period? period,
  VaxDate dob, {
  required bool point,
}) {
  if (point) {
    return _sinceBirth((
      on: VaxDate.tryFhirEnd(period?.start),
      noLaterThan: null,
      noEarlierThan: null,
    ), dob);
  }
  // The first day the start can mean: a period is no later than its end,
  // whatever its start, unless it is written the wrong way round.
  final start = VaxDate.tryFhir(period?.start);
  final startLast = VaxDate.tryFhirEnd(period?.start);
  final end = VaxDate.tryFhirEnd(period?.end);
  if (end != null && start == end) {
    return _sinceBirth((on: end, noLaterThan: null, noEarlierThan: null), dob);
  }
  return _sinceBirth((
    on: null,
    noLaterThan: end == null || start == null || end > start
        ? end
        : VaxDate.tryFhirEnd(period?.start),
    // A start with no end. A year or month that birth falls in is not
    // before birth: the transplant was then no earlier than birth.
    noEarlierThan: end != null || start == null || startLast! < dob
        ? null
        : (start < dob ? dob : start),
  ), dob);
}

/// The period an age or an age range covers: from the first day of the age,
/// or of the lower age, to the last day of the age, or of the upper age
/// ([lastDayOfAge]). Null when no lower age can be read and no day comes of
/// the upper one.
///
/// A comparator moves the bound: "older than" an age has no upper age, and
/// "younger than" an age no lower one (R4B Quantity.comparator, a modifier,
/// hl7.fhir.r4b.core#4.3.0 StructureDefinition-Quantity.json, read
/// 2026-12-30: "if the comparator is "<" , then the real value is < stated
/// value"; "the comparator modifies the interpretation of the value
/// significantly"). "Younger than 44" ends on the last day of age 43.
Period? periodOfAges(VaxDate dob, {Quantity? low, Quantity? high}) {
  String? comparator(Quantity? q) => q?.comparator?.valueString;
  final over = const {'>', '>='}.contains(comparator(high));
  final under = const {'<', '<='}.contains(comparator(low));
  final from = over ? high : (under ? null : low);
  final to = over ? null : high;
  final start = from == null ? null : dateFromQuantity(dob, from);
  final end = to == null
      ? null
      : comparator(to) == '<'
      ? dateFromQuantity(dob, to)?.change('-1 day')
      : lastDayOfAge(dob, to);
  if (start == null && end == null) {
    // Neither day, and a lower age that can be read: the upper age beside
    // it could not be, so the span starts at the lower age and has no end;
    // or the lower age was "younger than", which bounds nothing, so the
    // span is open from birth. A lower age that cannot be read says nothing.
    final lowest = low == null ? null : dateFromQuantity(dob, low);
    return lowest == null
        ? null
        : Period(start: (under ? dob : lowest).toFhirDateTime());
  }
  return Period(start: start?.toFhirDateTime(), end: end?.toFhirDateTime());
}

/// [TransplantWhen] from a Condition, in every form R4B Condition.onset[x]
/// and abatement[x] take (dateTime, Age, Period, Range, string;
/// hl7.fhir.r4b.core#4.3.0 StructureDefinition-Condition.json). An abatement
/// counts whatever the Condition's status, and only for a transplant date
/// (171), where it closes the span the transplant lies in. With
/// [abatement] false it is not read: a recipient record (004)
/// is dated by when the transplant was recorded, and its abatement is the
/// day the record was closed (OpenEvidence 2026-12-27: "If the 'end' is a
/// problem-list closure years later, the delay could be years").
TransplantWhen transplantWhenOfCondition(
  Condition condition,
  VaxDate dob, {
  required bool abatement,
}) {
  VaxDate? text(FhirString? s) =>
      VaxDate.tryFhirEnd(FhirDateTime.tryParse(s?.valueString));
  final onset =
      VaxDate.tryFhirEnd(condition.onsetDateTime) ??
      text(condition.onsetString);
  final range = condition.onsetRange;
  final onsetSpan = transplantWhen(
    condition.onsetPeriod ??
        periodOfAges(
          dob,
          low: condition.onsetAge ?? range?.low,
          high: condition.onsetAge ?? range?.high,
        ),
    dob,
    point: false,
  );
  // An abatement is read whatever the status says: R4B con-4 makes an
  // abatement on an active Condition an error, and of two readings of a
  // contradictory record the later day is kept. One that gives no latest
  // day (an age "older than", a range with no upper age, a period with no
  // end, text that is not a date) leaves the record with none.
  final ended = abatement ? condition.abatementX : null;
  final abatedAges = periodOfAges(
    dob,
    low: condition.abatementAge ?? condition.abatementRange?.low,
    high: condition.abatementAge ?? condition.abatementRange?.high,
  );
  // The later day of a period, also when it is written the wrong way
  // round. Not passed through [transplantWhen]: an abatement before birth
  // is still an abatement, and says nothing in [_sinceBirth] below.
  // The start's first day decides which way round the period is written
  // (a year is not after a month within it).
  final periodStart = VaxDate.tryFhir(condition.abatementPeriod?.start);
  final periodEnd = VaxDate.tryFhirEnd(condition.abatementPeriod?.end);
  final abatedPeriod =
      periodEnd != null && periodStart != null && periodStart > periodEnd
      ? VaxDate.tryFhirEnd(condition.abatementPeriod?.start)
      : periodEnd;
  final abated = ended == null
      ? null
      : VaxDate.tryFhirEnd(condition.abatementDateTime) ??
            text(condition.abatementString) ??
            abatedPeriod ??
            VaxDate.tryFhirEnd(abatedAges?.end);
  final opened = onset == null ? onsetSpan.noEarlierThan : null;
  if (ended != null && abated == null) {
    return (on: null, noLaterThan: null, noEarlierThan: dob);
  }
  if (abated != null) {
    // An onset that starts after the abatement and gives no end contradicts
    // it: the record then has no latest day.
    if (opened != null && opened > abated) {
      return _sinceBirth((
        on: null,
        noLaterThan: null,
        noEarlierThan: opened,
      ), dob);
    }
    final began = onset ?? onsetSpan.on ?? onsetSpan.noLaterThan;
    return _sinceBirth((
      on: null,
      noLaterThan: began != null && began > abated ? began : abated,
      noEarlierThan: null,
    ), dob);
  }
  return _sinceBirth((
    on: onset ?? onsetSpan.on,
    noLaterThan: onsetSpan.noLaterThan,
    noEarlierThan: opened,
  ), dob);
}

TransplantWhen _sinceBirth(TransplantWhen when, VaxDate dob) => (
  on: when.on != null && when.on! >= dob ? when.on : null,
  noLaterThan: when.noLaterThan != null && when.noLaterThan! >= dob
      ? when.noLaterThan
      : null,
  noEarlierThan: when.noEarlierThan != null && when.noEarlierThan! >= dob
      ? when.noEarlierThan
      : null,
);

/// The period a transplant date observation (171) carries for [when]: a
/// start is the transplant's date ([observationEventDate]); an end alone is
/// the latest it can have been ([undatedTransplant]).
///
/// A record with a start and no latest day carries the last date the engine
/// holds ([VaxDate.max]) as its end: no day is late enough, so nothing
/// counts and the forecast is held ([undatedTransplant]).
Period transplantDatePeriod(TransplantWhen when) => when.on != null
    ? Period(start: when.on!.toFhirDateTime())
    : when.noLaterThan != null
    ? Period(end: when.noLaterThan!.toFhirDateTime())
    : when.noEarlierThan != null
    ? Period(end: VaxDate.max().toFhirDateTime())
    : const Period();

/// The period a recipient observation (004) carries for [when]: its start
/// is the latest the transplant can have been ([undatedTransplant]).
Period recipientPeriod(TransplantWhen when) =>
    (when.on ?? when.noLaterThan) == null
    ? const Period()
    : Period(start: (when.on ?? when.noLaterThan)!.toFhirDateTime());

/// The [UndatedTransplant] among [observations], or null when no transplant
/// is recorded or its date is.
UndatedTransplant? undatedTransplant(
  List<VaxObservation>? observations,
  VaxDate dob,
) {
  if (currentForecastMode != ForecastMode.cdc || observations == null) {
    return null;
  }
  final recipient = observations.where(
    (o) => o.observationCode == stemCellTransplantObservation,
  );
  if (recipient.isEmpty ||
      observationEventDate(observations, transplantDateObservation) != null) {
    return null;
  }
  VaxDate? pick(Iterable<VaxDate?> dates, {required bool latest}) => dates
      .whereType<VaxDate>()
      .where((d) => d >= dob)
      .fold<VaxDate?>(
        null,
        (a, b) => a == null || (latest ? b > a : b < a) ? b : a,
      );
  final first =
      pick(
        observations
            .where((o) => o.observationCode == transplantDateObservation)
            .map(
              (o) =>
                  VaxDate.tryFhirEnd(o.period?.start) ??
                  VaxDate.tryFhirEnd(o.period?.end),
            ),
        latest: true,
      ) ??
      pick(
        recipient.map((o) => VaxDate.tryFhirEnd(o.period?.start)),
        latest: false,
      );
  // [VaxDate.max] stands for a record with no latest day
  // ([transplantDatePeriod]).
  final openEnded = first != null && first >= VaxDate.max();
  return (noLaterThan: openEnded ? null : first, openEnded: openEnded);
}

/// The interval from the transplant date (171) in the active supporting
/// data, for a patient no series of it applies to yet (under 6 weeks old).
Interval? get transplantDateInterval => activeAntigenMap.values
    .expand((d) => d.series ?? const <Series>[])
    .map(intervalFromTransplantDate)
    .whereType<Interval>()
    .firstOrNull;

/// The first date on which a dose is shown to be at least [minimumInterval]
/// (the series' minimum interval from the transplant date, "6 months") after
/// [transplant]: that long after the latest day the records allow it. Null
/// when no record has a date, so no dose is shown to be. OpenEvidence
/// 2026-12-29: "At least 6 months after the code was first recorded | Yes";
/// "In between | No".
VaxDate? shownAfterTransplantFrom(
  UndatedTransplant transplant,
  String? minimumInterval,
) => transplant.noLaterThan?.changeNullableOrElse(
  minimumInterval,
  transplant.noLaterThan!,
);

/// The interval of [series] measured from the transplant date (171): dose 1
/// of "Hib risk 3-dose series", the only one in CDSi 4.66.
Interval? intervalFromTransplantDate(Series series) => series.seriesDose
    ?.expand((d) => d.preferableInterval ?? const <Interval>[])
    .where((i) => i.fromRelevantObs?.code == transplantDateObservation)
    .firstOrNull;

/// OpenEvidence 2026-12-29: "Any recent uncounted dose: still keep at least
/// 4 weeks before the next one."
const String afterUncountedTransplantDose = '4 weeks';

/// The note for an [UndatedTransplant], OpenEvidence's suggested text
/// (2026-12-29: "Yes, in every undated case, until a date is entered or three
/// doses are proven valid"; "Show it once per patient"). [uncounted] is the
/// number of doses not counted for want of the date; [shownFrom] is
/// [shownAfterTransplantFrom]; [onHold] while that day has not come;
/// [infant] when the patient is younger than the minimum interval, where the
/// ruling replaces the "dose 1 is due now" sentence. That sentence is given
/// only when it is true ([doseOneDue]): no dose has counted, the vaccine is
/// not contraindicated, and nothing puts dose 1 later than today. With the
/// vaccine [contraindicated] the note names no date a dose falls due.
ClinicalNote undatedTransplantNote({
  required UndatedTransplant transplant,
  required int uncounted,
  required VaxDate? shownFrom,
  required String? minimumInterval,
  required bool onHold,
  required bool doseOneDue,
  required bool contraindicated,
  required bool infant,
  required List<String> references,
}) {
  final span = minimumInterval ?? 'the minimum interval';
  final first = transplant.noLaterThan;
  final missing = transplant.openEnded
      ? 'Transplant date missing: Hib forecast is provisional. A transplant '
            'record gives no latest day for the transplant, so the most '
            'recent transplant has no date.'
      : first == null
      ? 'Transplant date missing: Hib forecast is provisional. This patient '
            'is recorded as a stem cell transplant recipient, but no '
            'transplant date is on file.'
      : 'Transplant date missing: Hib forecast is provisional. This patient '
            'is recorded as a stem cell transplant recipient, but the '
            'records give no single transplant date.';
  final notCounted = switch (uncounted) {
    0 => null,
    1 =>
      '1 Hib dose on record was not counted because it cannot be confirmed '
          'as given at least $span after transplant.',
    _ =>
      '$uncounted Hib doses on record were not counted because they cannot '
          'be confirmed as given at least $span after transplant.',
  };
  const recommended =
      'Three doses are recommended starting 6 to 12 months after transplant, '
      'regardless of earlier vaccination.';
  final recorded = transplant.openEnded
      ? 'Give each transplant record its date, or correct it.'
      : first == null
      ? 'No transplant record gives a transplant date.'
      : contraindicated
      ? 'The records place the transplant no later than $first.'
      : onHold
      ? 'The records place the transplant no later than $first; without a '
            'transplant date, dose 1 falls due no later than $shownFrom.'
      : 'The records place the transplant no later than $first; the '
            'forecast counts from that date.';
  const action =
      'Action: Enter the transplant date (month and year, or best estimate; '
      'use the most recent transplant).';
  final due = contraindicated
      ? null
      : infant
      ? 'No post-transplant Hib dose can be due before 6 months of age. '
            'Confirm timing with the transplant team.'
      : doseOneDue
      ? 'If it was at least $span ago, dose 1 is due now.'
      : null;
  const wrongCode =
      'If the patient has not had a stem cell transplant, correct the '
      'problem list and the routine schedule will apply.';
  return (
    code: 'transplant-date-needed',
    text: [
      missing,
      ?notCounted,
      recommended,
      recorded,
      action,
      ?due,
      wrongCode,
    ].join(' '),
    references: references,
    observations: const [stemCellTransplantObservation],
  );
}

/// Whether antiretroviral therapy is recorded (120) but none of it is known
/// to be under way on [on]: every record has no start, or has ended.
/// OpenEvidence 2026-12-27 (question 2, ART): "Never measure from the end
/// date, and do not forecast MMR from this rule", and "a recorded end date
/// means the 'on ART for at least 6 months' condition is not currently met".
bool artNotUnderWay(List<VaxObservation>? observations, VaxDate on) {
  final art = (observations ?? const <VaxObservation>[]).where(
    (o) => o.observationCode == artBeginObservation,
  );
  if (art.isEmpty) return false;
  return !art.any(
    (o) => VaxDate.tryFhir(o.period?.start) != null && o.isCurrentOn(on),
  );
}

/// Whether [series] measures an interval from antiretroviral therapy's begin
/// date (120): the measles, mumps and rubella ART series.
bool seriesTimedFromArt(Series series) =>
    series.seriesDose?.any(
      (d) =>
          d.preferableInterval?.any(
            (i) => i.fromRelevantObs?.code == artBeginObservation,
          ) ??
          false,
    ) ??
    false;

/// A note when a date the forecast measures from is missing (OpenEvidence
/// 2026-12-27, question 2): antiretroviral therapy not known to be under
/// way. The transplant's is [undatedTransplantNote].
List<ClinicalNote> eventDateNotes(
  List<VaxObservation> observations,
  VaxDate assessedOn,
  Map<String, Set<SupportingResource>> sources,
) {
  List<String> refs(String code) => [
    for (final s in sources[code] ?? const <SupportingResource>{}) ?s.reference,
  ];
  final artStopped = artNotUnderWay(observations, assessedOn);
  return [
    if (artStopped)
      (
        code: 'art-start-date-needed',
        // OpenEvidence 2026-12-27: "Ask for the ART start date, whether the
        // patient is currently on ART, and recent CD4 results."
        text:
            'Antiretroviral therapy is recorded without a start date, as '
            'ended, or as not yet started, so MMR revaccination after ART is '
            'not forecast. Enter the ART start date, whether the patient is '
            'on ART now, and recent CD4 results.',
        references: refs(artBeginObservation),
        observations: const [artBeginObservation],
      ),
  ];
}

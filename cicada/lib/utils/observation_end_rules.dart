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
/// transplant's date, keeps its end for [observationEventDate].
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
      if (observationIgnoresEnd(o.observationCode) && o.period?.end != null)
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
      if (lastingObservations.contains(o.observationCode)) o.observationCode!,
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
/// anywhere, OpenEvidence 2026-12-27 (question 2): "An end date is never
/// substituted for a missing event date. It may be used only as the latest
/// possible date of a one-time event, and any resulting forecast is labelled
/// provisional." So a transplant (171) is timed from its latest end, and
/// nothing else is. Evaluation uses it too: without it, Hib doses given
/// before the transplant satisfied the series after it and the revaccination
/// disappeared, which the ruling forbids ("An end date must not make it
/// inactive, or the revaccination recommendation could disappear"). The cost:
/// a dose given after the real transplant but before the recorded end is not
/// counted, so it is repeated, where the ruling says "Do not invalidate a past
/// dose using the end date alone. Mark it 'cannot evaluate'". Neither CDSi
/// nor the ImmDS response has a "cannot evaluate" status; a repeated Hib dose
/// is the safe side of the two (a lost revaccination is not), and the
/// transplant-date-needed note says those doses were not counted.
VaxDate? observationEventDate(
  List<VaxObservation>? observations,
  String? code,
) {
  if (code == null || observations == null) return null;
  final mine = observations.where((o) => o.codeAsInt == int.tryParse(code));
  VaxDate? latest(Iterable<VaxDate?> dates) => dates
      .whereType<VaxDate>()
      .fold<VaxDate?>(null, (a, b) => a == null || b > a ? b : a);
  final transplant = int.tryParse(code) == int.parse(transplantDateObservation);
  // A transplant date with no day or no month is the last day it can mean:
  // doses count only when shown to follow the transplant (OpenEvidence
  // 2026-12-29, [undatedTransplant]).
  final start = latest(
    mine.map(
      (o) => transplant
          ? VaxDate.tryFhirEnd(o.period?.start)
          : VaxDate.tryFhir(o.period?.start),
    ),
  );
  if (start != null) return start;
  if (!transplant) return null;
  return latest(mine.map((o) => VaxDate.tryFhirEnd(o.period?.end)));
}

/// A hematopoietic stem cell transplant recorded (004) with no transplant
/// date (171, neither a start nor an end): [firstRecorded] is the earliest
/// date on a transplant record, null when none has a date.
///
/// 🛑 DELIBERATE DEVIATION FROM CDSi (CALCDTINT-9 with Table 6-17, which
/// assumes 01/01/1900 for the missing date, so every dose counts).
/// OpenEvidence 2026-12-29 (oe_answers/undated-transplant-hib-2026-12-29.md):
/// "Count none of the doses on record unless one can be shown to fall at
/// least 6 months after the transplant", and "The transplant happened between
/// birth and the date a 'transplant status' code was first recorded", so that
/// date is the latest the transplant can have been. A date without a day or
/// a month is read as the last day it can mean ([VaxDate.tryFhirEnd]), and
/// one before the birth date [dob] as the birth date: "Before age 6 months |
/// Never | Cannot be 6 months after any transplant". CDC mode only: WHO mode
/// numbers its observations its own way.
typedef UndatedTransplant = ({VaxDate? firstRecorded});

/// The two observations whose date says when a stem cell transplant was: the
/// recipient (004) and the transplant date itself (171).
const Set<String> transplantDatedObservations = {
  stemCellTransplantObservation,
  transplantDateObservation,
};

/// The latest day a Condition's onset can mean, in every form R4B
/// Condition.onset[x] takes (dateTime, Age, Period, Range, string;
/// hl7.fhir.r4b.core#4.3.0 StructureDefinition-Condition.json): a date with
/// no day or month is the last day of its month or year
/// ([VaxDate.tryFhirEnd]); a period is its end, else its start; an age, or
/// the upper age of a range, is the last day of that age ([lastDayOfAge]).
/// Doses count only when shown to follow the transplant (OpenEvidence
/// 2026-12-29, [undatedTransplant]), so a transplant record is dated by the
/// latest day it can mean.
VaxDate? latestOnset(Condition condition, VaxDate dob) {
  final range = condition.onsetRange;
  return VaxDate.tryFhirEnd(condition.onsetDateTime) ??
      VaxDate.tryFhirEnd(
        FhirDateTime.tryParse(condition.onsetString?.valueString),
      ) ??
      VaxDate.tryFhirEnd(condition.onsetPeriod?.end) ??
      VaxDate.tryFhirEnd(condition.onsetPeriod?.start) ??
      switch (condition.onsetAge ?? range?.high ?? range?.low) {
        final Quantity age => lastDayOfAge(dob, age),
        _ => null,
      };
}

/// [period] of a transplant record (004 or 171) other than a Condition, as
/// the latest day it can mean: a period with a start is dated by its end,
/// and a date with no day or month by its last day. A period with only an
/// end is left: for 171 that end is already the latest possible transplant
/// date ([observationEventDate]).
Period? latestTransplantPeriod(Period? period) {
  if (period?.start == null) return period;
  final latest =
      VaxDate.tryFhirEnd(period!.end) ?? VaxDate.tryFhirEnd(period.start);
  return latest == null ? period : Period(start: latest.toFhirDateTime());
}

/// [period] with a transplant date (171) before the birth date [dob] taken
/// out: the record then dates nothing and the transplant is undated.
/// OpenEvidence 2026-12-29: "The transplant happened between birth and the
/// date a 'transplant status' code was first recorded"; "Before age 6 months
/// | Never".
Period? transplantDateSinceBirth(String? code, Period? period, VaxDate dob) {
  if (code != transplantDateObservation || period == null) return period;
  bool early(FhirDateTime? d) => (VaxDate.tryFhirEnd(d) ?? dob) < dob;
  if (!early(period.start) && !early(period.end)) return period;
  final start = early(period.start) ? null : period.start;
  final end = early(period.end) ? null : period.end;
  return start == null && end == null
      ? const Period()
      : Period(start: start, end: end);
}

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
  final first = recipient
      .map((o) => VaxDate.tryFhirEnd(o.period?.start))
      .whereType<VaxDate>()
      .fold<VaxDate?>(null, (a, b) => a == null || b < a ? b : a);
  return (firstRecorded: first == null || first >= dob ? first : dob);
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
/// [transplant]: that long after the code was first recorded. Null when no
/// record has a date, so no dose is shown to be. OpenEvidence 2026-12-29:
/// "At least 6 months after the code was first recorded | Yes"; "In between
/// | No".
VaxDate? shownAfterTransplantFrom(
  UndatedTransplant transplant,
  String? minimumInterval,
) => transplant.firstRecorded?.changeNullableOrElse(
  minimumInterval,
  transplant.firstRecorded!,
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
/// [shownAfterTransplantFrom]; [onHold] when no date is forecast; [infant]
/// when the patient is younger than the minimum interval, where the ruling
/// replaces the "dose 1 is due now" sentence.
ClinicalNote undatedTransplantNote({
  required UndatedTransplant transplant,
  required int uncounted,
  required VaxDate? shownFrom,
  required String? minimumInterval,
  required bool onHold,
  required bool infant,
  required List<String> references,
}) {
  final span = minimumInterval ?? 'the minimum interval';
  final first = transplant.firstRecorded;
  const missing =
      'Transplant date missing: Hib forecast is provisional. This patient is '
      'recorded as a stem cell transplant recipient, but no transplant date '
      'is on file.';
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
  final recorded = first == null
      ? 'No transplant record has a date.'
      : onHold
      ? 'The transplant was first recorded on $first; without a transplant '
            'date, dose 1 falls due no later than $shownFrom.'
      : 'The transplant was first recorded on $first; the forecast counts '
            'from that date as the latest the transplant can have been.';
  const action =
      'Action: Enter the transplant date (month and year, or best estimate; '
      'use the most recent transplant).';
  final due = infant
      ? 'No post-transplant Hib dose can be due before 6 months of age. '
            'Confirm timing with the transplant team.'
      : 'If it was at least $span ago, dose 1 is due now.';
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
      due,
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

/// Notes when a date the forecast measures from is missing (OpenEvidence
/// 2026-12-27, question 2): a transplant known only by an end date, and
/// antiretroviral therapy not known to be under way.
List<ClinicalNote> eventDateNotes(
  List<VaxObservation> observations,
  VaxDate assessedOn,
  Map<String, Set<SupportingResource>> sources,
) {
  List<String> refs(String code) => [
    for (final s in sources[code] ?? const <SupportingResource>{}) ?s.reference,
  ];
  final transplant = observations.where(
    (o) => o.observationCode == transplantDateObservation,
  );
  final transplantEnd =
      transplant.isNotEmpty &&
          transplant.every((o) => VaxDate.tryFhir(o.period?.start) == null)
      ? observationEventDate(observations, transplantDateObservation)
      : null;
  final artStopped = artNotUnderWay(observations, assessedOn);
  return [
    if (transplantEnd != null)
      (
        code: 'transplant-date-needed',
        // OpenEvidence 2026-12-27: "show 'transplant date needed'"; "Treat
        // the end date as the latest possible transplant date".
        text:
            'Hematopoietic stem cell transplant date needed: the record gives '
            'only an end date, $transplantEnd, used as the latest possible '
            'transplant date. Hib timing from it is provisional, and Hib '
            'doses given before it were not counted.',
        references: refs(transplantDateObservation),
        observations: const [transplantDateObservation],
      ),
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

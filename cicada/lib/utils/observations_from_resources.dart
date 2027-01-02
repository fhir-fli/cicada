import 'package:cicada/cicada.dart';
import 'package:cicada/generated_files/who/who_observation_codes.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// The system URIs a CDSi observation code may arrive under: the IG's own
/// CodeSystem canonical, and the CDC page URL the condition test cases used
/// before the IG existed. Both name the same codes.
const cdsiObservationSystems = <String>{
  'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes',
  'https://www.cdc.gov/vaccines/programs/iis/cdsi.html',
};

/// SNOMED CT, the one system in the map that is a hierarchy.
const _snomedSystemUri = 'http://snomed.info/sct';

/// Incoming system URIs that name a system the map keys under another URI.
/// CDC's PHIN VS codes arrive under either; the map uses the OID.
///
/// HL7 Terminology's NamingSystem CDCLocal (hl7.terminology.r4 7.2.0, read
/// 2026-12-27) marks two identifiers preferred for this code system: the OID
/// 2.16.840.1.114222.4.5.274 and the URI
/// https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274.
/// HL7 Version 2 to FHIR conversions (cicada_v2's among them) write the URI,
/// so until 2026-12-27 a VXC code converted from a VXU matched nothing.
const Map<String, String> _systemAliases = {
  'http://www.cdc.gov/vaccines/acip': 'urn:oid:2.16.840.1.114222.4.5.274',
  'https://phinvads.cdc.gov/vads/ViewCodeSystem.action?id=2.16.840.1.114222.4.5.274':
      'urn:oid:2.16.840.1.114222.4.5.274',
};

/// [system] under the URI the observation map keys it by ([_systemAliases]).
String canonicalCodeSystem(String system) => _systemAliases[system] ?? system;

/// WHO data's 1073, a current blood cancer or metastatic cancer.
const String _whoCurrentCancer = '1073';

/// WHO data's 1074, an immunodeficiency not known to be mild.
const String _whoImmunodeficiency = '1074';

/// The observations a lifelong condition keeps whatever its record's end date:
/// those that stand for the immunodeficiency itself, not for a cancer, a
/// transplant or a treatment the same code may also name.
const Set<String> _whoLastingObservations = {
  '003', '145', '146', '147', '148', '149', '150', '151', '152', '153', //
  '154', '155', '186', '246', '1072', '1074', '1075', '1076',
};

/// Those of them a record naming the observation itself keeps too. Not 003,
/// 246 and 1074, which hold acquired conditions; not 146, which holds
/// transient hypogammaglobulinemia of infancy.
const Set<String> _whoLastingWhenDirect = {
  '145', '147', '148', '149', '150', '151', '152', '153', //
  '154', '155', '186', '1072', '1076',
};

/// Own codes that state which part of the immune system fails and how badly:
/// 145 to 153 (146 "Less severe antibody deficiencies") and 1076 a mild
/// primary immunodeficiency.
const Set<String> _whoStatesSeverity = {
  '145', '146', '147', '148', '149', '150', '151', '152', '153', //
  '1076',
};

/// Codes for a primary or antibody deficiency so general that a mild one is
/// filed under them too. Beside a code of [_whoStatesSeverity] they add
/// nothing. Beside 155 they add what they stand for: HIV has its own codes, so
/// the record names a second disease.
const Set<String> _whoGeneralPrimary = {
  // Nonfamilial hypogammaglobulinemia; other and unspecified antibody
  // deficiency; other immunodeficiency.
  'D80.1', 'D80.8', 'D80.9', 'D84.8', 'D84.89', //
  '58606001', // Primary immune deficiency disorder
  '36138009', // Congenital immunodeficiency disease
  '363040003', // Congenital immunodeficiency, hematopoietic system
  '267460002', // Congenital hypogammaglobulinemia
  '119250001', // Hypogammaglobulinemia
  '363265005', // Predominant humoral immune deficiency
  '103075007', // Humoral immune defect
  '402791005', // B-lymphocyte immunodeficiency
};

/// Codes that say only "immunodeficient", with no cause or part of the immune
/// system named. They add nothing beside a code of [_whoStatesSeverity] or
/// 155: we read them as that same condition put loosely. That is our choice,
/// not the codes' meaning (ICD-10-CM D80-D89 leaves HIV disease out, and of
/// these only SNOMED CT 234532001 holds AIDS). Immunosuppression (38013005,
/// 370391006) is not here: it may be a treatment, a second reason.
const Set<String> _whoGeneralAny = {
  'D84.9', // Immunodeficiency, unspecified
  '234532001', // Immunodeficiency disorder
  '71922006', // Immune defect
  '370388006', // Patient immunocompromised
};

/// One part of a record's [concept]: codes read by themselves, less the
/// observations [without].
typedef RecordPart = ({CodeableConcept? concept, Set<String> without});

/// [concept] as the parts to read it in.
///
/// In WHO mode a record that carries the engine's own code and a chart code is
/// read as if each had its own record: the own code is met as stated, and the
/// chart code says what it says alone, with the same allergy severity rules,
/// remission rule and end rules. So a record never blocks a vaccine neither
/// code rules out, nor allows one the chart code rules out. Until 2027-01-02
/// the own code hid the chart code.
///
/// The exceptions are where the own code is the more exact: a general code
/// ([_whoGeneralPrimary], [_whoGeneralAny]) is left out, and severe or
/// symptomatic HIV (154, 1072) beside 155, which says the HIV is not severe
/// (CDC's case 2024-UC-0013 sends 155 with SNOMED CT 62479008 AIDS).
///
/// One pregnancy is one pregnancy: 007 beside a code that gives its weeks
/// (Z3A.38) ends when those weeks say ([pregnancyPeriods]).
///
/// CDC mode reads the record whole, where an own code stands alone.
List<RecordPart> recordParts(CodeableConcept? concept) {
  final whole = [(concept: concept, without: const <String>{})];
  if (currentForecastMode != ForecastMode.who || !isDirectCdsiCode(concept)) {
    return whole;
  }
  final codings = concept?.coding ?? const <Coding>[];
  bool isOwn(Coding c) => cdsiObservationSystems.contains(c.system?.toString());
  final own = {
    for (final c in codings)
      if (isOwn(c)) c.code?.toString(),
  };
  final severity = own.any(_whoStatesSeverity.contains);
  bool givesWay(Coding c) {
    final code = c.code?.toString();
    return _whoGeneralPrimary.contains(code) && severity ||
        _whoGeneralAny.contains(code) && (severity || own.contains('155'));
  }

  final chart = [
    for (final c in codings)
      if (!isOwn(c) && !givesWay(c)) c,
  ];
  return [
    (
      concept: CodeableConcept(
        coding: [
          for (final c in codings)
            if (isOwn(c)) c,
        ],
        text: concept?.text,
      ),
      without: const <String>{},
    ),
    if (chart.isNotEmpty)
      (
        concept: CodeableConcept(coding: chart, text: concept?.text),
        without: own.contains('155')
            ? const <String>{'154', '1072'}
            : const <String>{},
      ),
  ];
}

/// SNOMED CT "HIV detected": a test, not a diagnosis.
const String _hivDetected = '165816005';

/// Whether a record dated [period] was over before the patient was 18 months
/// old, when a positive HIV antibody test may show the mother's antibodies.
/// CDC's 2014 HIV surveillance case definition (MMWR 2014;63(RR-03), read
/// 2027-01-02) has separate criteria for "Children Aged <18 Months", and a
/// later negative antibody test undoes the diagnosis there.
///
/// The record's last day decides, read as its latest: a positive status that
/// stood past 18 months is not the mother's, and one that ended before it was
/// found before it, whenever it was entered. With no end, its first day.
bool madeBefore18Months(Period? period, VaxDate birthdate) {
  final on =
      VaxDate.tryFhirEnd(period?.end) ?? VaxDate.tryFhirEnd(period?.start);
  return on != null && on < birthdate.change('18 months');
}

/// Whether [coding] stands for HIV (186), which says nothing about whether a
/// primary immunodeficiency beside it lasts.
bool _isHiv(Coding coding) =>
    _matchCodingsToObservations([coding])
        .any((o) => o.observationCode == '186' || o.observationCode == '1072');

/// Whether [coding] names a lifelong condition (WHO mode).
bool _isLasting(Coding coding) =>
    coding.system != null &&
    (whoLastingCodes[canonicalCodeSystem(coding.system.toString())]?.contains(
          coding.code?.toString(),
        ) ??
        false);

/// Whether, in WHO mode, an end date on a record coded [codings] leaves its
/// observation [observation] standing. HIV and the primary immunodeficiencies
/// do not end, and WHO rules oral polio vaccine out for "Individuals with
/// primary immunodeficiency disorders" (polio position paper, WER
/// 2022;97(25)), so the end is a closed record, not a cure. The list is by
/// chart code (crosswalk/who_observation_codes.json, _lasting), because one
/// observation holds lifelong, transient and acquired conditions.
///
/// Each coding speaks only for what it asserts itself, so a lifelong code
/// beside a drug-induced one does not make the second lifelong. [results] are
/// the coded results an Observation carries ([resultsOfObservation]);
/// [infant] says the record was [madeBefore18Months].
bool _whoEndIgnored(
  List<Coding>? codings,
  String? observation, {
  Set<(String, String)> results = const <(String, String)>{},
  bool infant = false,
}) {
  if (currentForecastMode != ForecastMode.who) return false;
  bool lasts(Coding c) =>
      _isLasting(c) && !(infant && c.code.toString() == _hivDetected);
  final all = codings ?? const <Coding>[];
  return all.any((c) {
    if (c.system == null || c.code == null) return false;
    if (cdsiObservationSystems.contains(c.system.toString())) {
      return c.code.toString() == observation &&
          (_whoLastingWhenDirect.contains(observation) ||
              _whoStatesSeverity.contains(observation) &&
                  all.any((other) => lasts(other) && !_isHiv(other)));
    }
    return _whoLastingObservations.contains(observation) &&
        lasts(c) &&
        _matchCodingsToObservations([
          c,
        ], results: results).any((o) => o.observationCode == observation);
  });
}

/// The observations WHO mode adds for a chart code,
/// beside whatever the reviewed map asserts for it: conditions WHO names as
/// contraindications and no CDSi observation stands for (1072 to 1076), and a
/// few codes the map does not reach
/// (cicada_generator/lib/crosswalk/who_observation_codes.json).
///
/// Both modes read the one reviewed map. WHO data uses CDSi's observation
/// numbers for what CDSi names (007 Pregnant, 091 a severe reaction to a
/// measles vaccine) and its own (1010 on) for the rest, and an observation the
/// WHO schedule data does not list is never asserted. Until 2027-01-01 WHO
/// mode read only its own coded values, so no chart code for a pregnancy, an
/// allergy or an immunodeficiency reached it.
Iterable<String> _whoOnly(List<Coding> codings) => [
  if (currentForecastMode == ForecastMode.who)
    for (final c in codings)
      if (c.system != null && c.code != null)
        ...?whoObservationCodes[canonicalCodeSystem(c.system.toString())]?[c
            .code
            .toString()],
];

/// A CDSi observation a record asserted, with the record's verdict on it
/// (see [AllergyAssertion]); only allergy observations can be other than met.
typedef ObservationVerdict = ({
  VaxObservation observation,
  AllergyAssertion assertion,
  VerifyReason? reason,
});

/// Whether [concept] carries a CDSi observation code directly. A direct code
/// asserts its observation as stated: the allergy severity rules apply to
/// chart codes the map reaches, not to a record that names the CDSi
/// observation itself (some of CDC's test cases send one, for observations
/// CDC lists no code for).
///
/// Only a code the mode's schedule data lists is one: WHO mode's own numbers
/// (1010 on) name nothing in CDC mode, and a record that carries one is read
/// by its chart codes.
bool isDirectCdsiCode(CodeableConcept? concept) =>
    (concept?.coding ?? const <Coding>[]).any(
      (c) =>
          cdsiObservationSystems.contains(c.system?.toString()) &&
          (activeScheduleData.observations?.observation ??
                  const <VaxObservation>[])
              .any((o) => o.observationCode == c.code?.toString()),
    );

/// The observations one Condition asserts, each with its verdict and
/// carrying the Condition's period. A severe-tier allergy observation from a
/// Condition is met only when the code is itself a severe reaction or the
/// severity is severe ([codedRecordAssertion], OpenEvidence 2026-12-13).
///
/// A record with the engine's own code and a chart code is read in parts
/// ([recordParts]).
List<ObservationVerdict> conditionObservationVerdicts(
  Condition condition,
  VaxDate birthdate,
) => [
  for (final part in recordParts(condition.code))
    for (final v in _conditionPartVerdicts(condition, part.concept, birthdate))
      if (!part.without.contains(v.observation.observationCode)) v,
];

/// [conditionObservationVerdicts] for the codes [code] of [condition].
List<ObservationVerdict> _conditionPartVerdicts(
  Condition condition,
  CodeableConcept? code,
  VaxDate birthdate,
) {
  final period = periodOfCondition(condition, birthdate);
  // CDC's VXC23 dates only the illness it stands for, not what another code
  // in the record says.
  bool onItsDate(VaxObservation obs) =>
      obs.observationCode == acuteIllnessObservation &&
      countsOnItsDateOnly(condition.code);
  final illness = countsOnItsDateOnly(condition.code)
      ? illnessPeriod(condition, birthdate)
      : period;
  final direct = isDirectCdsiCode(code);
  // An own code may last because of the chart code beside it.
  final endCodes = direct ? condition.code?.coding : code?.coding;
  final infant = madeBefore18Months(
    period.start == null && period.end == null && condition.recordedDate != null
        ? Period(start: condition.recordedDate)
        : period,
    birthdate,
  );
  final verdicts = <ObservationVerdict>[
    for (final obs in _matchCodingsToObservations(code?.coding))
      if (direct
              ? (assertion: AllergyAssertion.met, reason: null)
              : codedRecordDecision(
                  code,
                  obs.observationCode ?? '',
                  severity: condition.severity,
                )
          case final AllergyDecision d)
        // A Condition stating the illness is over (inactive, resolved,
        // remission) with no end date to bound it meets nothing and asks
        // nothing. With an end date the date decides: con-4 makes every
        // abated Condition inactive, and version 2 writes 30944-3 (an
        // expiry, possibly still to come) as the abatement.
        if (obs.observationCode == _whoCurrentCancer &&
            !direct &&
            conditionStatedOver(condition) &&
            period.end?.valueDateTime == null)
          // A blood or metastatic cancer stated inactive, resolved or in
          // remission is not current, whatever its code says.
          ...<ObservationVerdict>[]
        else if (onItsDate(obs) &&
            conditionStatedOver(condition) &&
            illness.end?.valueDateTime == null)
          ...<ObservationVerdict>[]
        else if (onItsDate(obs) &&
            illness.start?.valueDateTime == null &&
            illness.end?.valueDateTime == null)
          // No date to count from: listed, never met for ever (R3).
          (
            observation: obs.copyWith(period: period),
            assertion: AllergyAssertion.verify,
            reason: VerifyReason.illnessUndated,
          )
        else
          (
            observation: obs.copyWith(
              endIgnored: _whoEndIgnored(
                endCodes,
                obs.observationCode,
                infant: infant,
              ),
              period: onItsDate(obs)
                  ? _onItsDate(illness)
                  : _byEndRule(
                      obs.observationCode,
                      condition,
                      period,
                      birthdate,
                      endIgnored: _whoEndIgnored(
                        endCodes,
                        obs.observationCode,
                        infant: infant,
                      ),
                    ),
            ),
            assertion: d.assertion,
            reason: d.reason,
          ),
  ];
  if (direct) return verdicts;
  final asserted = {for (final v in verdicts) v.observation.observationCode};
  return [
    ...verdicts,
    for (final obs in possibleMatchObservations(code?.coding))
      if (!asserted.contains(obs.observationCode))
        (
          observation: obs.copyWith(period: period),
          assertion: AllergyAssertion.verify,
          reason: VerifyReason.possibleMatch,
        ),
  ];
}

/// [period] as the end rules read it (OpenEvidence 2026-12-27,
/// oe_answers/condition-end-date-2026-12-27.md). A lasting history or a
/// transplant keeps the abatement as written: the end is the record's own
/// date, not the day before. A transplant date (171) is read whole by
/// [transplantWhenOfCondition]. Antiretroviral therapy (120) stated
/// over with no end date ended by its start: "a recorded end date means the
/// 'on ART for at least 6 months' condition is not currently met".
Period _byEndRule(
  String? code,
  Condition condition,
  Period given,
  VaxDate birthdate, {
  bool endIgnored = false,
}) {
  // What a transplant record (004, 171) says about when the transplant was
  // ([TransplantWhen]): OpenEvidence 2026-12-29
  // (oe_answers/undated-transplant-hib-2026-12-29.md). A recipient record
  // with no onset is dated by the day it was recorded: "The transplant
  // happened between birth and the date a 'transplant status' code was first
  // recorded" ([undatedTransplant]).
  final when = transplantWhenOfCondition(
    condition,
    birthdate,
    abatement: code == transplantDateObservation,
  );
  if (code == transplantDateObservation) return transplantDatePeriod(when);
  var period = given;
  if (code == stemCellTransplantObservation) {
    final recorded = VaxDate.tryFhirEnd(condition.recordedDate);
    final stated = recipientPeriod(when).start;
    // An onset that starts and gives no end began no earlier than that
    // start: a recorded date before it cannot be the day by which this
    // transplant had happened.
    final began = when.noEarlierThan;
    period = Period(
      start:
          stated ??
          (recorded != null &&
                  recorded >= birthdate &&
                  (began == null || recorded >= began)
              ? recorded.toFhirDateTime()
              : null),
      end: given.end,
    );
  }
  final end = VaxDate.tryFhir(period.end);
  if ((endIgnored || observationIgnoresEnd(code)) && end != null) {
    return Period(
      start: period.start,
      end: end.change('1 day').toFhirDateTime(),
    );
  }
  if (code == artBeginObservation &&
      end == null &&
      period.start != null &&
      conditionStatedOver(condition)) {
    return Period(start: period.start, end: period.start);
  }
  return period;
}

/// CDSi 030, acute febrile illness.
const String acuteIllnessObservation = '030';

/// CDC's VXC23, current fever with moderate-to-severe illness, meets 030
/// acute febrile illness only on the date it was recorded. OpenEvidence
/// 2026-12-22 (oe_answers/v2-condition-codes-2026-12-22.md), A7: "030: yes,
/// with an expiry (R3)", and R3: temporary-by-definition conditions "need a
/// default expiry or a re-verify flag". No source gives a length, so the
/// record counts on its own date, and after it is listed for the clinician
/// to re-check (patient_for_assessment.dart, VerifyReason.illnessRecheck).
/// Only 030 itself ([acuteIllnessObservation]) is dated so.
bool countsOnItsDateOnly(CodeableConcept? code) =>
    (code?.coding ?? const <Coding>[]).any(
      (c) =>
          c.system != null &&
          canonicalCodeSystem(c.system.toString()) ==
              'urn:oid:2.16.840.1.114222.4.5.274' &&
          c.code?.toString() == 'VXC23',
    );

/// Whether [condition]'s clinicalStatus says it is over: inactive, resolved
/// or remission. R4 condition-clinical, read 2026-12-27 in
/// hl7.fhir.r4.core#4.0.1 CodeSystem-condition-clinical.json, verbatim:
/// inactive "The subject is no longer experiencing the symptoms of the
/// condition or there is no longer evidence of the condition."
bool conditionStatedOver(Condition condition) =>
    (condition.clinicalStatus?.coding ?? const <Coding>[]).any(
      (c) =>
          c.system?.toString() ==
              'http://terminology.hl7.org/CodeSystem/condition-clinical' &&
          const {
            'inactive',
            'resolved',
            'remission',
          }.contains(c.code?.toString().toLowerCase()),
    );

/// The period of a Condition that dates a current state (an acute illness, a
/// rabies exposure): [periodOfCondition], started by the recorded date when
/// it has no onset. Onset is preferred over the recorded date, as
/// OpenEvidence 2026-12-19 ruled for a pregnancy's date (CLAUDE.md, the
/// policy answer); a Condition recorded today with only a recordedDate is
/// today's illness.
Period illnessPeriod(Condition condition, VaxDate birthdate) {
  final period = periodOfCondition(condition, birthdate);
  final recorded = condition.recordedDate;
  if (period.start?.valueDateTime != null || recorded?.valueDateTime == null) {
    return period;
  }
  return Period(start: recorded, end: period.end);
}

/// [period] ended on the day it starts: the whole of its start date (R4
/// Period.end includes its date, so the end is the start date), as a
/// plain FHIR date (VaxDate.toFhirDateTime: a local midnight read back in
/// UTC lands a day early east of UTC, measured 2026-12-27 under
/// TZ=Africa/Kampala). A period that already ends (a Condition's abatement,
/// or the expiration date version 2 sends as 30944-3) keeps its own end; a
/// record with no start keeps [period].
Period _onItsDate(Period period) {
  final start = VaxDate.tryFhir(period.start);
  if (start == null || period.end != null) return period;
  return Period(start: period.start, end: start.toFhirDateTime());
}

/// The verdicts of each of [conditions], in order
/// ([conditionObservationVerdicts]), with every Pregnant observation's period
/// bounded by [pregnancyPeriods] (OpenEvidence 2026-12-19): the records of one
/// pregnancy, and the delivery and loss codes that end it, are read together.
List<List<ObservationVerdict>> conditionsObservationVerdicts(
  List<Condition> conditions,
  VaxDate birthdate, {
  List<DatedRecord> otherRecords = const [],
}) {
  final all = [
    for (final c in conditions) conditionObservationVerdicts(c, birthdate),
  ];
  final slots = <(int, int)>[];
  final records = <PregnancyRecord>[];
  for (var i = 0; i < all.length; i++) {
    for (var j = 0; j < all[i].length; j++) {
      final obs = all[i][j].observation;
      if (obs.observationCode != pregnantObservation) continue;
      slots.add((i, j));
      records.add((
        code: conditions[i].code,
        period: obs.period ?? const Period(),
        recordedDate: conditions[i].recordedDate,
      ));
    }
  }
  if (records.isEmpty) return all;
  final periods = pregnancyPeriods(
    records,
    pregnancyEndDates(conditions, birthdate, others: otherRecords),
  );
  for (var k = 0; k < slots.length; k++) {
    final (i, j) = slots[k];
    final v = all[i][j];
    all[i][j] = (
      observation: v.observation.copyWith(period: periods[k]),
      assertion: v.assertion,
      reason: v.reason,
    );
  }
  return all;
}

/// Extracts the CDSi observations a list of FHIR Conditions meets, each
/// carrying the Condition's period. See [conditionsObservationVerdicts].
List<VaxObservation> observationsFromConditions(
  List<Condition> conditions,
  VaxDate birthdate,
) => [
  for (final verdicts in conditionsObservationVerdicts(conditions, birthdate))
    for (final v in verdicts)
      if (v.assertion == AllergyAssertion.met) v.observation,
];

/// The observations one AllergyIntolerance asserts, each once, with the
/// record's verdict ([allergyRecordAssertion], [aminoglycosideAssertions]).
///
/// Checks both [AllergyIntolerance.code] and each
/// [AllergyIntolerance.reaction.substance]. The allergy's onset, when it
/// gives a dateTime, dates the observation as a Condition's onset does.
List<ObservationVerdict> allergyObservationVerdicts(
  AllergyIntolerance allergy,
) {
  final onset = allergy.onsetX is FhirDateTime
      ? Period(start: allergy.onsetX! as FhirDateTime)
      : null;
  final recordCodes = <CodeableConcept>[
    if (allergy.code != null) allergy.code!,
    for (final reaction
        in allergy.reaction ?? const <AllergyIntoleranceReaction>[])
      if (reaction.substance != null) reaction.substance!,
  ];
  final verdicts = <String, AllergyDecision>{};
  final found = <String, VaxObservation>{};
  void record(VaxObservation obs, AllergyDecision decision) {
    final code = obs.observationCode;
    if (code == null) return;
    found.putIfAbsent(code, () => obs);
    final before = verdicts[code];
    verdicts[code] = before == null
        ? decision
        : strongerDecision(before, decision);
  }

  final parts = [for (final c in recordCodes) ...recordParts(c)];
  for (final (:concept, :without) in parts) {
    final direct = isDirectCdsiCode(concept);
    for (final obs in _matchCodingsToObservations(concept?.coding)) {
      if (without.contains(obs.observationCode)) continue;
      record(
        obs,
        direct
            ? (assertion: AllergyAssertion.met, reason: null)
            : allergyRecordDecision(
                allergy,
                obs.observationCode ?? '',
                recordCodes,
              ),
      );
    }
  }
  // A code the map gives the observation only as a possible match
  // ('inexact').
  for (final (:concept, :without) in parts) {
    if (isDirectCdsiCode(concept)) continue;
    for (final obs in possibleMatchObservations(concept?.coding)) {
      if (without.contains(obs.observationCode)) continue;
      record(obs, (
        assertion: AllergyAssertion.verify,
        reason: VerifyReason.possibleMatch,
      ));
    }
  }
  // CDC's reaction codes that assert an observation of their own
  // (OpenEvidence 2026-12-22, B8 VXC15 -> 028, B9 disorder of brain after a
  // pertussis-containing dose -> 079 as possible, verify).
  final reactionDecisions = reactionObservationDecisions(allergy);
  final extra = {
    ...reactionDecisions,
    ...aminoglycosideDecisions(allergy, recordCodes),
  };
  if (extra.isNotEmpty) {
    for (final obs
        in activeScheduleData.observations?.observation ??
            const <VaxObservation>[]) {
      final decision = extra[obs.observationCode];
      if (decision != null) record(obs, decision);
    }
  }
  return [
    for (final entry in found.entries)
      (
        observation: onset == null
            ? entry.value
            : entry.value.copyWith(period: onset),
        assertion: verdicts[entry.key]!.assertion,
        reason: verdicts[entry.key]!.reason,
      ),
  ];
}

/// Extracts the CDSi observations a list of FHIR AllergyIntolerance resources
/// meets, each returned once, however many allergies assert it. See
/// [allergyObservationVerdicts].
List<VaxObservation> observationsFromAllergies(
  List<AllergyIntolerance> allergies,
) {
  final observations = <VaxObservation>[];
  final seen = <String>{};
  for (final allergy in allergies) {
    for (final v in allergyObservationVerdicts(allergy)) {
      if (v.assertion != AllergyAssertion.met) continue;
      if (seen.add(v.observation.observationCode ?? '')) {
        observations.add(v.observation);
      }
    }
  }
  return observations;
}

/// The race codings on a Patient's US Core race extension
/// (http://hl7.org/fhir/us/core/StructureDefinition/us-core-race), as one
/// CodeableConcept for the map.
///
/// Both the OMB category codings (ombCategory, 0..6) and the detailed CDC
/// race codings (detailed, 0..*) are read: US Core 9.0.0 sets no constraint
/// requiring an OMB category when a detailed code is sent (its one
/// constraint, us-core-23, concerns ASKU and UNK). Read from
/// StructureDefinition-us-core-race.json and Patient-example.json in the
/// US Core 9.0.0 package, 2026-12-13. The map asserts CDSi 245 (American
/// Indian or Alaska Native) for 1002-5 and every code under it; CDC's own
/// code for 245, SNOMED 413490006, is retired with no successor.
CodeableConcept? raceOfPatient(Patient? patient) {
  const raceUrl =
      'http://hl7.org/fhir/us/core/StructureDefinition/us-core-race';
  final codings = <Coding>[
    for (final race in patient?.extension_ ?? const <FhirExtension>[])
      if (race.url.toString() == raceUrl)
        for (final part in race.extension_ ?? const <FhirExtension>[])
          if ((part.url.toString() == 'ombCategory' ||
                  part.url.toString() == 'detailed') &&
              part.valueX is Coding)
            part.valueX! as Coding,
  ];
  return codings.isEmpty ? null : CodeableConcept(coding: codings);
}

/// Extracts CDSi observations from a [CodeableConcept] (used for
/// Observation, Procedure, MedicationStatement, etc.).
///
/// [results] are the (system, code) results the resource carries, for map
/// rows that hold only with a result: a laboratory antibody test is evidence
/// of immunity only when it is positive. See [resultsOfObservation].
///
/// A concept with the engine's own code and a chart code is read in parts
/// ([recordParts]), each observation once.
List<VaxObservation> observationsFromCodeableConcept(
  CodeableConcept? code, {
  Set<(String, String)> results = const <(String, String)>{},
  bool infant = false,
}) {
  final found = <String?, VaxObservation>{};
  for (final part in recordParts(code)) {
    for (final obs in observationsFromPart(
      part,
      whole: code,
      results: results,
      infant: infant,
    )) {
      final before = found[obs.observationCode];
      if (before == null || obs.endIgnored) found[obs.observationCode] = obs;
    }
  }
  return [...found.values];
}

/// The observations one [part] of the concept [whole] asserts.
List<VaxObservation> observationsFromPart(
  RecordPart part, {
  required CodeableConcept? whole,
  Set<(String, String)> results = const <(String, String)>{},
  bool infant = false,
}) {
  final codings = part.concept?.coding;
  // An own code may last because of the chart code beside it.
  final endCodes = isDirectCdsiCode(part.concept) ? whole?.coding : codings;
  return [
    for (final obs in _matchCodingsToObservations(codings, results: results))
      if (!part.without.contains(obs.observationCode))
        if (_whoEndIgnored(
          endCodes,
          obs.observationCode,
          results: results,
          infant: infant,
        ))
          obs.copyWith(endIgnored: true)
        else
          obs,
  ];
}

/// The (system, code) results an [Observation] carries for map rows that
/// depend on one: its interpretation codings and its valueCodeableConcept
/// codings.
///
/// Only a final, amended or corrected Observation has a result to count.
/// Quoted from R4B CodeSystem-observation-status.json, read 2026-10-18:
/// preliminary is "an initial or interim observation: data may be incomplete
/// or unverified"; registered has "no result yet available". Cancelled and
/// entered-in-error are not results.
Set<(String, String)> resultsOfObservation(Observation observation) {
  const reportable = <String>{'final', 'amended', 'corrected'};
  if (!reportable.contains(observation.status.toString())) {
    return const <(String, String)>{};
  }
  return <(String, String)>{
    for (final concept in [
      ...?observation.interpretation,
      if (observation.valueX is CodeableConcept)
        observation.valueX! as CodeableConcept,
    ])
      for (final coding in concept.coding ?? const <Coding>[])
        if (coding.system != null && coding.code != null)
          (coding.system.toString(), coding.code.toString()),
  };
}

/// Whether [observation] answers no.
///
/// An Observation coded as a condition and answered no says the patient does
/// not have it. Until 2027-01-02 the answer was not read, so "HIV infection:
/// negative" counted as HIV in both modes.
///
/// The value is read first. A yes in any part of it (true, a code or word that
/// says yes, or a code that itself names a condition) lets the condition
/// stand, whatever else the record says: where a record contradicts itself,
/// the condition is not dismissed. Otherwise a no in any part of it denies.
/// A value that says neither (none at all, a number, "unknown", words not
/// known here) leaves it to the interpretation, where only a negative result
/// denies.
///
/// CDSi 243 "Lack of laboratory confirmation of a previous Dengue infection"
/// and 074 "Negative serological screening for varicella" are themselves
/// negative findings, so a negative test is their yes and only a plain no
/// denies them.
bool observationSaysNo(Observation observation) =>
    observationAnswer(observation) == false;

/// The answer [observation] gives: yes (true), no (false) or neither. See
/// [observationSaysNo].
bool? observationAnswer(Observation observation) {
  final ofNegative = _matchCodingsToObservations(
    observation.code.coding,
    results: resultsOfObservation(observation),
  ).any((o) => const {'074', '243'}.contains(o.observationCode));

  final value = observation.valueX;
  final said = switch (value) {
    FhirBoolean() => {?value.valueBoolean},
    FhirString() => {?_wordSays(value.valueString, ofNegative: ofNegative)},
    CodeableConcept() => {
      for (final c in value.coding ?? const <Coding>[])
        ?_codingSays(c, ofNegative: ofNegative),
      ?_wordSays(value.text?.valueString, ofNegative: ofNegative),
    },
    _ => const <bool>{},
  };
  final text = switch (value) {
    FhirString() => value.valueString,
    CodeableConcept() => value.text?.valueString,
    _ => null,
  };
  if (said.contains(true)) return true;
  final words = [
    text ?? '',
    if (value is CodeableConcept)
      for (final c in value.coding ?? const <Coding>[])
        c.display?.valueString ?? '',
  ];
  // Words of HIV under treatment ("Viral load undetectable") beside a coded no
  // or a negative flag do not deny it, nor does a coded no whose text says
  // there was no answer ("HIV test not done").
  if (said.isNotEmpty) {
    final noAnswer =
        _noAnswerGiven.hasMatch(_plain(text)) && !_denies(text ?? '');
    return noAnswer || words.any(_isTreated) ? null : false;
  }
  if (ofNegative) return null;
  if (words.any(_isTreated)) return null;
  final negative = (observation.interpretation ?? const <CodeableConcept>[])
      .any(
        (i) =>
            (i.coding ?? const <Coding>[]).any(_isNegativeFlag) ||
            _negativeFlagWords.hasMatch(_plain(i.text?.valueString)),
      );
  return negative ? false : null;
}

/// Whether one coding of an answer says yes (true), no (false) or neither.
bool? _codingSays(Coding c, {required bool ofNegative}) {
  final code = c.code?.toString();
  final system = _answerSystems[c.system?.toString()] ?? c.system?.toString();
  if (_yesAnswers[system]?.contains(code) ?? false) return true;
  if (_noAnswers[system]?.contains(code) ?? false) {
    return !ofNegative || _plainNoCodes.contains(code) ? false : null;
  }
  // The answer names the condition itself, as "Pregnancy" does for LOINC
  // 82810-3 Pregnancy status.
  if (_matchCodingsToObservations([c]).isNotEmpty) return true;
  // Otherwise by its words, then by its code. A bare "N" is read only with no
  // system and no display: "N" displayed "Normal" is not no, and a local
  // system's own "N" may mean that too.
  final display = _plain(c.display?.valueString);
  final said = _wordSays(c.display?.valueString, ofNegative: ofNegative);
  if (said != null) return said;
  if (_noAnswers.containsKey(system) ||
      _plain(code).toUpperCase() == 'N' &&
          (system != null || display.isNotEmpty)) {
    return null;
  }
  final byCode = _wordSays(code, ofNegative: ofNegative);
  // A code of yes stands unless its words deny it ("Yes, no longer
  // pregnant"). A code of no stands only when its words do not say yes or
  // that there is no answer: when in doubt the condition stays.
  final contradicted = switch (byCode) {
    false => display.isNotEmpty && !_denies(c.display?.valueString ?? ''),
    true => _yesButDenied.hasMatch(display),
    null => false,
  };
  return contradicted ? null : byCode;
}

/// Whether [sent], the words beside a code of no, deny the condition too. They
/// do only when they open with a listed denial: "HIV antibody negative, RNA
/// not done". Words that open with anything else are about something else, or
/// an older or another test ("Not tested, partner negative", "Pending. Last
/// test: negative"), and leave the condition standing. So a wording missing
/// here withholds a live vaccine and never offers one. A comment after a bare
/// "No" must be a listed one too ("No - IUD"; [_plainComment]).
bool _denies(String sent) {
  final clauses = _clauses(sent);
  if (clauses.isEmpty || clauses.any(_mayBe.hasMatch) || _isTreated(sent)) {
    return false;
  }
  // "Pregnant: No", "HIV antibody: negative".
  final asked = clauses.length > 1 && _question.hasMatch(clauses[0]);
  final at = asked ? 1 : 0;
  if (_otherVirus.hasMatch(clauses[0])) return false;
  if (_denial.hasMatch(clauses[at]) && !_patientAway.hasMatch(clauses[at])) {
    return true;
  }
  // "HIV test: No" says no test was done.
  if (!_bareNo.hasMatch(clauses[at]) ||
      asked && _testAsked.hasMatch(clauses[0])) {
    return false;
  }
  final comment = [
    for (final c
        in clauses
            .skip(at + 1)
            .join('; ')
            .replaceAll(_datesUnknown, '')
            .split(';'))
      if (c.trim().isNotEmpty) c.trim(),
  ];
  return comment.isEmpty ||
      _plainComment.hasMatch(comment.first) &&
          !comment.any(_noAnswerGiven.hasMatch);
}

/// [sent], its first 1,000 characters, cut at commas, colons and dashes.
List<String> _clauses(String sent) => [
  for (final c in (sent.length > 1000 ? sent.substring(0, 1000) : sent).split(
    RegExp(r'[,;:.()]|\s[-\u2013\u2014]+\s?'),
  ))
    if (_plain(c).isNotEmpty) _plain(c),
];

/// Whether [sent] tells of HIV under treatment, and no HIV antibody test in it
/// is negative.
bool _isTreated(String sent) =>
    _treated.hasMatch(_plain(sent)) && !_clauses(sent).any(_noHiv.hasMatch);

/// Whether [words] report the test asked about as positive. Each clause is
/// read alone: in "Pregnancy test positive, O positive" the blood group does
/// not undo the test.
bool _isPositive(String sent) =>
    (sent.length > 1000 ? sent.substring(0, 1000) : sent)
        .replaceAll(RegExp(r'\s[-\u2013\u2014]+\s'), '; ')
        // "Ab" is an antibody, "AB" a blood group.
        .replaceAll(RegExp(r'\bAb\b'), 'antibody')
        .replaceAll(RegExp(r'\brh ?\(d\)', caseSensitive: false), 'Rh')
        .split(RegExp('[,;.(]|(?<=positive|negative|neg) ?/'))
        .map(_plain)
        .any((c) => _saysPositive.hasMatch(c) && !_otherPositive.hasMatch(c));

/// Whether the whole of [text] says yes (true), no (false) or neither.
bool? _wordSays(String? text, {required bool ofNegative}) {
  final words = _plain(text);
  if (_plainNo.hasMatch(words)) return false;
  if (!ofNegative && _negativeWords.hasMatch(words)) return false;
  return _yesWords.hasMatch(words) ||
          _opensWithYes.hasMatch(words) && !_yesButDenied.hasMatch(words) ||
          _saysPregnant.hasMatch(words) ||
          _isPositive(text ?? '')
      ? true
      : null;
}

/// Whether an interpretation coding says the result is negative. A bare "N"
/// there is Normal (v3-ObservationInterpretation), never no.
bool _isNegativeFlag(Coding c) {
  final code = c.code?.toString();
  final system = _answerSystems[c.system?.toString()] ?? c.system?.toString();
  return (_noAnswers[system]?.contains(code) ?? false) ||
      _negativeFlagWords.hasMatch(_plain(c.display?.valueString)) ||
      system == null &&
          (const {'ND', 'NR'}.contains(code) ||
              _negativeFlagWords.hasMatch(_plain(code)));
}

/// The first 1,000 characters of [text], its spaces and hyphens made single
/// spaces. No answer is longer, and a pattern can take minutes on a text that
/// is.
String _plain(String? text) {
  final words = (text ?? '').trim();
  return (words.length > 1000 ? words.substring(0, 1000) : words).replaceAll(
    RegExp(r'[\s-]+'),
    ' ',
  );
}

/// Whole answers only: "Not detected", never a sentence that holds one.
final _plainNo = RegExp(r'^(no|n|false)\.?$', caseSensitive: false);
final _negativeWords = RegExp(
  '^(neg|negative|absent|none|none detected|undetected|non ?reactive'
  r'|not (detected|present|reactive|pregnant))\.?$',
  caseSensitive: false,
);

/// Words that say there is no answer: "Not obtained", "No HIV test results
/// available", "Pregnancy status unknown".
final _noAnswerGiven = RegExp(
  r'\b(unknown|pending|awaiting|await|refus\w*|unavailable|unwilling'
  r'|declin\w*(?! (contraception|birth control))|prefer\w*|possib\w*|maybe'
  '|(could|might) be|indeterminate|inconclusive|equivocal|invalid'
  '|cancell?ed|missing|untested|unclear|uncertain|undetermined|tbd|opted out'
  '|(patient|pt) left|left (before|without)|unsure|not sure|deferred'
  '|rejected|insufficient|not sufficient|error'
  '|n/a|to follow|sent|denie[sd] (testing|tests?|consent)|not present'
  '|none (available|done|performed|obtained|recorded|on file)'
  '|(could|did) not|(could|did)n.t|can.t(?! (be|become|get) pregnant)'
  '|does not know|waiting|too early'
  '|needs? (a )?test(ing)?|test ordered'
  '|(cannot|can not|unable to)(?! (be pregnant|become|get|conceive|have))'
  '|(not|never)( yet| been| be)* (known(?! to be pregnant)|done|obtained'
  '|performed|tested|asked'
  '|available|recorded|applicable|determined|collected|reported|assessed'
  '|evaluated|received|drawn|ordered|seen|screened|taken|given|provided'
  '|answered|documented|checked|completed|run|resulted|indicated|disclosed'
  '|specified|stated|verified|offered)'
  r'|no ((?!positive|negative)\w+ ){0,4}(results?|information|info|data'
  '|answer|response|reply|sample|specimen|record|records|documentation|labs?'
  '|upt|hcg|history|consent|show|test(s|ing)?|screen(ing)?))'
  r'\b',
  caseSensitive: false,
);

/// A suppressed viral load is how someone living with HIV does on treatment,
/// not a test without HIV.
final _treated = RegExp(
  r'\b(undetectable|suppressed|target not detected|copies'
  '|(viral load|vl)(?! (is )?(pending|not (done|ordered|sent)))'
  '|limit of (quantification|quantitation|detection)'
  r'|(rna|pcr|naat)\b.*\b(not detected|neg|negative|undetected|non ?reactive)'
  r'|(not detected|neg|negative|undetected|non ?reactive)\b.*'
  r'\b(rna|pcr|naat)(?! (is )?(pending|not (done|ordered|sent)))'
  '|(on|taking) (treatment(?! for (?!hiv))|c?art|arvs?|haart'
  r'|antiretroviral\w*))\b',
  caseSensitive: false,
);

/// "HIV-1/2 antibody nonreactive", a test without HIV.
final _noHiv = RegExp(
  r'^(?!hiv 2 )(?=.*\b(hiv|ab|antibody|antibodies)\b)'
  '((hiv|1|2|ag|ab|antigen|antibody|antibodies|test|screen|screening|result'
  r'|combo|rapid|elisa|eia|4th|gen|generation|is|was)\W+)+'
  r'(neg|negative|non ?reactive)$',
  caseSensitive: false,
);

/// HIV-2 alone says nothing of HIV-1.
final _otherVirus = RegExp(r'^hiv 2\b', caseSensitive: false);

/// "Patient absent" and "Pt not present" say nobody was tested.
final _patientAway = RegExp(
  r'\b(patient|pt|she|he)\b.*\b(absent|present)\b',
  caseSensitive: false,
);

final _mayBe = RegExp(
  r'\brna (is |was )?(detected|positive|reactive)\b'
  r'|\b(possibly|probably|likely|maybe|might be) (pregnant|hiv)\b',
  caseSensitive: false,
);

/// A whole clause that denies the condition asked about ([_denies]).
const String _asked =
    '((hiv|aids|1|2|ag|ab|antigen|antibody|antibodies|test|result|results'
    '|screen|screening|pregnancy|preg|hcg|beta|bhcg|upt|urine|serum|blood'
    '|rapid|home|poc|combo|elisa|eia|4th|gen|generation|she|he|the|is|was'
    r'|states|reports|patient|pt)\W+)*';
final _denial = RegExp(
  '^$_asked(currently )?'
  '(neg|negative|non ?reactive|undetected|uninfected|seronegative|absent'
  '|false positive|none (known|reported)|negativ[oae]|nein|non'
  '|not (currently |now )?(pregnant|detected|present|reactive|infected'
  r'|positive|hiv (positive|infected)|immuno\w+)'
  '|never (been )?(pregnant|infected|diagnosed( with hiv)?)|never had hiv'
  '|no longer pregnant|does not have hiv'
  '|not known to (be|have) (pregnant|hiv)'
  r'|denie[sd]( (being )?(pregnan\w*|hiv))?'
  '|no positive tests?'
  '|no (hiv|hcg|hiv antibodies) (detected|found)'
  '|no ((known|prior|past|previous|personal|medical|documented|reported'
  '|current|clinical) )*(?<!(prior|past|previous) (?=pregnan))'
  r'((evidence|history|signs?) of )?(hiv|pregnan\w*|infection|disease'
  r'|immuno\w+)( infection| history)?)'
  // "Negative test", never "No HIV test".
  r'((?<!^(.* )?(no|denie[sd])\b.*) (urine|test|hcg|pregnancy|result|screen))*'
  '( (for (hiv|pregnancy)|at this time|today|per patient))*'
  r'( no further .*)?$',
  caseSensitive: false,
);
final _bareNo = RegExp(r'^(no|n|false|none|never)$', caseSensitive: false);
final _question = RegExp(
  '^((currently|is|patient|pregnant|pregnancy|hcg|upt|urine|serum|status|hiv'
  '|1|2|ag|ab|antigen|antibody|antibodies|test|screen|screening|result|combo'
  r'|rapid|elisa|eia|4th|gen|generation)(\W+|$))+$',
  caseSensitive: false,
);
final _testAsked = RegExp(
  r'\b(test|screen|screening|result|hcg|upt|ag|ab|antigen|antibody'
  r'|antibodies)\b',
  caseSensitive: false,
);

/// A comment after "No" that leaves it a no: why not, who says so, or a test
/// that agrees. Any other comment leaves the condition standing.
final _plainComment = RegExp(
  r'^(iuds?|mirena|nexplanon|implant|depo\w*|hysterectomy|tubal\b.*|btl'
  '|vasectomy|partner had vasectomy|((left|right|bilateral) )?'
  r'(salping|oophor|tubal)\w*|(post ?|peri ?)?menopaus\w*|steril\w*'
  r'|infertil\w*|(on|using|uses) (the )?(ocps?|pill|birth control|depo\w*'
  r'|contracept\w*|prep)|birth control|contracept\w*'
  '|declin(es|ed) (contraception|birth control)|breast ?feeding|lactating'
  '|post ?partum|male|(information )?(per|from) (patient|pt)'
  '|(patient|self) reported|verbal|confirmed( by (test|upt|hcg))?|low risk'
  r'|((pregnancy |hiv )?test|upt|hcg|screen|tested) (done|neg|negative)\b.*'
  '|neg|negative( (test|screen|result|upt|hcg))?'
  '|((patient|pt|she) )?denies( (pregnancy|hiv))?|not sexually active'
  '|(delivered|miscarriage|tested)( [0-9][0-9 ]*)?'
  '|not (currently |known to be )?pregnant'
  '|(cannot|can not|can.t) (be|become|get) pregnant'
  '|unable to (conceive|become pregnant|have children)'
  r'|(lmp|edd|last period)\b.*|[0-9][0-9/ .]*)( in place)?$',
  caseSensitive: false,
);

/// "LMP unknown" is about a date, not the answer.
final _datesUnknown = RegExp(
  r'\b((lmp|edd|edc|ega|ga|gestational age|due date|last period)( date)?'
  '( is|[:;])? (unknown|not known|not recorded|n/a)'
  '|(unknown|unsure of|not sure of|does not know) '
  r'(her |the )?(lmp|edd|edc|last period|due date))\b',
  caseSensitive: false,
);

/// What an interpretation says when it denies. Never a bare "N", Normal there.
final _negativeFlagWords = RegExp(
  '${_negativeWords.pattern}|^(no|false)\\.?\$',
  caseSensitive: false,
);
final _yesWords = RegExp(
  '^(yes|y|true|pos|positive|present|detected|reactive'
  r'|(currently )?pregnant)\.?$',
  caseSensitive: false,
);

/// Text that opens with "yes" is a yes whatever comment follows ("Yes, unknown
/// EDD"), as version 2 sends it when the answer names no coding system. Only a
/// denial that is the whole comment takes it back: "Yes, no longer pregnant".
/// A delivery or a loss does not: "Yes, miscarriage 2019" is a history, and
/// telling it from an ending would be a guess.
final _opensWithYes = RegExp(r'^(pregnant\W+)?yes\b', caseSensitive: false);
final _yesButDenied = RegExp(
  r'^yes\W+(but )?(negative|no|no longer( pregnant)?|not (anymore|any more)'
  '|not (currently |now )?pregnant)'
  r'(\W*([0-9]{4}|[0-9]{1,2}\W[0-9]{1,2}\W[0-9]{2,4})[\W\d]*|\W*)$',
  caseSensitive: false,
);

/// "Positive pregnancy test", "Positive, no complications", "UPT positive".
final _saysPositive = RegExp(
  r'^((?!\b(no|non|not|never|false|neg|negative|without|denie[sd]|if'
  r'|uninfected|seronegative)\b).)*\bpositive\b',
  caseSensitive: false,
);

/// A positive that answers another question: a blood group, another person, or
/// another infection with no word of the test asked about beside it. What is
/// not listed here counts, the cautious reading.
final _otherPositive = RegExp(
  r'^(?!.*\bpatient and\b).*\b(partner|spouse|husband|wife|boyfriend|mother'
  r'|maternal|father|baby|donor|contact)\b.*\bpositive\b'
  r'|^(?!.*\btest and\b).*\bcontrols?( lines?)? (is |are )?positive\b'
  r'|\bpositive control\b'
  r'|^(?!.*\b(hiv|upt|hcg|preg\w*)\b)(((blood )?(group|type)\W+)?'
  r'(a|b|ab|o|rh\w*)\W*(rh\w*\W*)?positive\b'
  r'|.*\b(gbs|strep|covid|sars|flu|influenza|hepatitis|hbsag|hbv|hcv|syphilis'
  r'|rpr|chlamydia|gonorrh?ea)\b.*\bpositive\b'
  r'|.*\bpositive for (gbs|strep|covid|sars|flu|influenza|hepatitis|hbsag|hbv'
  r'|hcv|syphilis|chlamydia|gonorrh?ea|uti)\b)',
  caseSensitive: false,
);

/// A statement of pregnancy with its stage, or with a comment after a comma:
/// "Pregnant - 2nd trimester", "Pregnant, no complications". Anything else
/// after the word is not read, since "Pregnant: No, LMP 2026-04-01" and
/// "Pregnant or breastfeeding: No" only repeat the question.
final _saysPregnant = RegExp(
  '^((the )?(patient|pt|she) (is )?|is )?(currently )?pregnant'
  r'(\.?$|\W*(at |with )?((about|approx\w*) )?'
  '([0-9]{1,2}([.+][0-9]| [0-9]/7)? ?(w(ks?|eeks?)?( ?[0-9] ?d(ays?)?)?'
  r'|months?)\b|(1st|2nd|3rd|first|second|third) tri(mester)?\b'
  r'|(edd|edc|due|twins|triplets)\b(?!\W*(n/?a|no|none|unknown)\b))'
  r'| ?[,;(](?!.*([:?]\W*(no|n|none|false|unknown|n/?a)\b'
  r'|\bnot (at|currently|now|pregnant|any ?more|known|sure|applicable|asked'
  r'|done)\b|\bdenie[sd]( (being )?pregnan\w*)?\W*$))'
  r'(?!\W*(no|none|false|n/?a|(status )?unknown|declined|pending|delivered'
  '|miscarried|post ?partum|previously|formerly|in the past'
  '|negative( test)?|no longer( pregnant)?'
  r'|in (19|20)[0-9]{2}|last year)[\W\d]*$).*$)',
  caseSensitive: false,
);

/// The published codes that answer yes, each display read 2027-01-02 on
/// tx.fhir.org (SNOMED CT, LOINC).
const Map<String, Set<String>> _yesAnswers = {
  'http://snomed.info/sct': {
    '10828004', // Positive
    '260373001', // Detected
    '11214006', // Reactive
    '52101004', // Present
    '410515003', // Known present
    '410605003', // Confirmed present
    '410592001', // Probably present
    '373066001', // Yes
  },
  'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation': {
    'POS', 'DET', 'RR', //
  },
  'http://terminology.hl7.org/CodeSystem/v2-0078': {'POS', 'DET', 'RR'},
  'http://loinc.org': {
    'LA33-6', // Yes
    'LA6576-8', // Positive
    'LA11882-0', // Detected
    'LA9633-4', // Present
    'LA15255-5', // Reactive
    'LA15173-0', // Pregnant
  },
  'http://terminology.hl7.org/CodeSystem/v2-0136': {'Y'},
  'http://terminology.hl7.org/CodeSystem/v2-0532': {'Y'},
};

/// The codes of [_noAnswers] that say no and not "negative".
const Set<String> _plainNoCodes = {'373067005', 'LA32-8', 'N'};

/// OIDs an answer's system may arrive under, as the address [_noAnswers] uses.
const Map<String, String> _answerSystems = {
  'urn:oid:2.16.840.1.113883.5.83':
      'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation',
  'urn:oid:2.16.840.1.113883.12.78':
      'http://terminology.hl7.org/CodeSystem/v2-0078',
  'urn:oid:2.16.840.1.113883.12.136':
      'http://terminology.hl7.org/CodeSystem/v2-0136',
  'urn:oid:2.16.840.1.113883.12.532':
      'http://terminology.hl7.org/CodeSystem/v2-0532',
};

/// The published codes that answer no, each display read 2027-01-02: SNOMED CT
/// and LOINC on tx.fhir.org, the HL7 ones in hl7.terminology.r5 7.1.0
/// (v3-ObservationInterpretation, v2-0532; v2-0136 is the same N).
const Map<String, Set<String>> _noAnswers = {
  'http://snomed.info/sct': {
    '260385009', // Negative
    '260415000', // Not detected
    '131194007', // Non-Reactive
    '2667000', // Absent
    '260413007', // None
    '410516002', // Known absent
    '410594000', // Definitely not present
    '373067005', // No
    '60001007', // Not pregnant
    '165815009', // HIV not detected
  },
  'http://loinc.org': {
    'LA32-8', // No
    'LA6577-6', // Negative
    'LA11883-8', // Not detected
    'LA9634-2', // Absent
    'LA137-2', // None
    'LA15256-3', // Nonreactive
    'LA26683-5', // Not pregnant
  },
  'http://terminology.hl7.org/CodeSystem/v3-ObservationInterpretation': {
    'NEG', 'ND', 'NR', //
  },
  'http://terminology.hl7.org/CodeSystem/v2-0078': {'NEG', 'ND', 'NR'},
  'http://terminology.hl7.org/CodeSystem/v2-0136': {'N'},
  'http://terminology.hl7.org/CodeSystem/v2-0532': {'N', 'NP'},
};

/// Every CDSi observation the map gives one of [codings] only as a possible
/// match (R4 ConceptMap equivalence 'inexact'; OpenEvidence's "possible,
/// verify", 2026-12-22), less those it asserts: the exact (system, code),
/// then the SNOMED CT concepts the code falls under, as
/// [_matchCodingsToObservations] passes 2 and 3. Only a Condition or an
/// allergy record carries one, as a verify verdict; Observations, Procedures
/// and medication records read asserting rows only.
List<VaxObservation> possibleMatchObservations(List<Coding>? codings) {
  if (codings == null || codings.isEmpty) return const <VaxObservation>[];
  final allObservations =
      activeScheduleData.observations?.observation ?? const <VaxObservation>[];
  final asserted = {
    for (final o in _matchCodingsToObservations(codings)) o.observationCode,
  };
  Iterable<String> possible(String system, String code) =>
      (observationConceptMap[system]?[code] ?? const <ObservationMapTarget>[])
          .where((t) => t.equivalence == 'inexact')
          .map((t) => t.observationCode);
  final found = <String>{
    for (final coding in codings)
      if (coding.system != null && coding.code != null) ...[
        ...possible(
          canonicalCodeSystem(coding.system.toString()),
          coding.code.toString(),
        ),
        if (coding.system.toString() == _snomedSystemUri)
          for (final ancestor
              in snomedClosure[coding.code.toString()] ?? const <String>[])
            ...possible(_snomedSystemUri, ancestor),
      ],
  }..removeAll(asserted);
  return [
    for (final obs in allObservations)
      if (found.contains(obs.observationCode)) obs,
  ];
}

/// Core matching: every CDSi observation the map asserts for one of
/// [codings], each returned once, in supporting-data order.
///
/// Every observation, not the first: the patient history holds a SET of
/// patient observations (logic spec 4.6 Table A-2, DEFPATIENT-008), and one
/// code can stand for several (SNOMED 13645005 COPD is both 017 chronic lung
/// disease and 214 COPD). Stopping at the first match kept only the
/// lowest-numbered one: measured 2026-10-18 with
/// tool/probe_crosswalk_keying.dart, ICD-10 B20 reached only 026.
///
/// A map row asserts only when its grade does (ObservationMapTarget.asserts)
/// and, for rows that depend on a result, when [results] holds one of them.
///
/// Three passes, each used only when the one before asserted nothing:
/// 1. a direct CDSi observation code (the IG's CodeSystem or CDC's page URL);
/// 2. the map's row for the exact (system, code);
/// 3. the map's rows for the SNOMED concepts this code falls under.
List<VaxObservation> _matchCodingsToObservations(
  List<Coding>? codings, {
  Set<(String, String)> results = const <(String, String)>{},
}) {
  if (codings == null || codings.isEmpty) return const <VaxObservation>[];
  final allObservations = activeScheduleData.observations?.observation;
  if (allObservations == null || allObservations.isEmpty) {
    return const <VaxObservation>[];
  }

  // The observations whose codes are in [codes], in supporting-data order.
  List<VaxObservation> inOrder(Set<String> codes) => [
    for (final obs in allObservations)
      if (codes.contains(obs.observationCode)) obs,
  ];

  // The observation codes the map asserts for (system, code).
  Iterable<String> asserted(String system, String code) =>
      (observationConceptMap[system]?[code] ?? const <ObservationMapTarget>[])
          .where((t) => t.assertsWith(results))
          .map((t) => t.observationCode);

  // Pass 1: a direct CDSi observation code bypasses the map.
  final direct = <String>{
    for (final coding in codings)
      if (cdsiObservationSystems.contains(coding.system?.toString()) &&
          coding.code != null)
        coding.code.toString(),
  };
  // CDSi 003 Immunocompromised sent as itself says no more than that, so WHO
  // mode reads it as an immunodeficiency not known to be mild (1074). Chart
  // codes that reach 003 are split instead, because asymptomatic HIV is one.
  if (currentForecastMode == ForecastMode.who && direct.contains('003')) {
    direct.add(_whoImmunodeficiency);
  }
  if (direct.isNotEmpty) {
    final found = inOrder(direct);
    if (found.isNotEmpty) return found;
  }

  // Pass 2: the exact (system, code).
  final exact = <String>{
    for (final coding in codings)
      if (coding.system != null && coding.code != null)
        ...asserted(
          canonicalCodeSystem(coding.system.toString()),
          coding.code.toString(),
        ),
  };
  final whoOnly = _whoOnly(codings);
  if (exact.isNotEmpty) return inOrder({...exact, ...whoOnly});

  // Pass 3: nothing asserted exactly. SNOMED is a hierarchy and clinicians
  // record specific concepts, so try the listed concepts this code falls under.
  //
  // Without this a patient recorded as, say, sickle cell disease does not match
  // CDSi's `Disorder of hematopoietic structure`, the observation is silently
  // absent, and the forecast reads as though they carried no risk condition.
  // Measured 2026-09-03: 7,975 concepts sit under the 132 listed SNOMED codes
  // that have descendants.
  //
  // Only SNOMED. The other systems the map carries are enumerations, not
  // hierarchies, and ICD-10-CM's dotted codes are not a subsumption axis.
  final viaAncestors = <String>{
    for (final coding in codings)
      if (coding.system?.toString() == _snomedSystemUri && coding.code != null)
        for (final ancestor
            in snomedClosure[coding.code.toString()] ?? const <String>[])
          ...asserted(_snomedSystemUri, ancestor),
  };
  return inOrder({...viaAncestors, ...whoOnly});
}

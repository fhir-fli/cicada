/// CDC's patient-level observations in a VXU, turned into the FHIR records the
/// forecaster reads.
///
/// HL7's maps turn every OBX into an Observation whose code is the OBX-3
/// question (30945-0 "Vaccination contraindication/precaution") and whose value
/// is the answer. The forecaster reads chart records by their own code (a
/// Condition coded with the contraindication), so the CDC questions that carry
/// a patient's conditions are rewritten here, and every other OBX stays the
/// Observation HL7's maps made, but for a transplant date's value the maps
/// dropped (a LOINC question with a coded answer, such as
/// 72166-2 tobacco smoking status, is already what the forecaster reads).
///
/// The questions are CDC-defined table NIP003 (HL7 Version 2.5.1
/// Implementation Guide for Immunization Messaging, release 1.5), and what each
/// answer means for the forecast is OpenEvidence's ruling of 2026-12-22
/// (cicada_generator/lib/crosswalk/oe_answers/v2-condition-codes-2026-12-22.md):
/// - 30945-0 contraindication/precaution: a Condition coded with the answer.
/// - 31044-1 reaction, under a dose's RXA: an AllergyIntolerance to that
///   vaccine (its CVX) with the answer as the reaction. "A combination CVX
///   gives the 'after previous dose' observation for every component antigen"
///   (R2): the forecaster's map already files each CVX under every antigen it
///   carries. Under a placeholder RXA (CVX 998) there is no vaccine to name,
///   and the answer becomes a Condition ("A placeholder dose (CVX 998) still
///   carries vaccine-independent observations (B8 -> 028)"). VXC15
///   (intussusception within 30 days of a dose) is a Condition under any RXA:
///   "B8 VXC15 -> 028, whatever the attached vaccine".
/// - 59784-9 disease with presumed immunity: a Condition coded with the
///   disease (a history of varicella is a condition of the patient).
/// - 75505-8 serological evidence of immunity: an Observation coded with the
///   answer ("Hepatitis A immune"), final.
/// - 59785-6 special indication: a Condition coded with the answer.
/// - 30946-8 and 30944-3, the effective and expiration dates of a
///   contraindication, date the condition sharing their OBX-4 sub-ID in the
///   same order group (R1). Otherwise the start is OBX-14, "else message
///   date" (R3).
///
/// One local rule beyond the ruling: a 31044-1 reaction under a placeholder
/// RXA that shares its OBX-4 sub-ID with one 30945-0 contraindication is the
/// reaction of that allergy, and the two become one AllergyIntolerance (the
/// contraindication's code, the reaction as its manifestation). This is R1's
/// pairing by sub-ID applied to a reaction instead of a date. Without it a
/// version 2 sender has no way to say "anaphylaxis to gelatin", which decides
/// whether a severe-allergy contraindication is met.
///
/// This file only decides which record each answer becomes. What a record
/// means for the forecast is the forecaster's: its observation map (VXC15,
/// VXC19, VXC20, VXC23, VXC26, 402306009, 66071002 and 40468003, some as
/// "possible, verify"), its allergy rules (CDC's reaction codes, 81308009,
/// and R2's 117 after a diphtheria-containing dose) and its notes for the
/// clinician (A7-A9, A22, A23, B6, E1), all built 2026-12-27 (V2-PLAN.md,
/// step 3b), so a FHIR caller sending CDC's codes gets the same.
library;

import 'package:cicada/cicada.dart' show cdsiObservationSystems;
import 'package:cicada_v2/src/interpreter/primitives.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';

/// The NIP003 questions this file rewrites.
const String contraindicationLoinc = '30945-0';
const String reactionLoinc = '31044-1';
const String presumedImmunityLoinc = '59784-9';
const String serologyLoinc = '75505-8';
const String specialIndicationLoinc = '59785-6';
const String effectiveDateLoinc = '30946-8';
const String expirationDateLoinc = '30944-3';

const Set<String> _conditionQuestions = {
  contraindicationLoinc,
  reactionLoinc,
  presumedImmunityLoinc,
  specialIndicationLoinc,
};

/// 31044-1 answers that are a condition of the patient whatever vaccine the
/// RXA names (ruling B8).
const Set<String> _vaccineIndependentReactions = {'VXC15'};

const Set<String> _rewritten = {
  ..._conditionQuestions,
  serologyLoinc,
  effectiveDateLoinc,
  expirationDateLoinc,
};

/// What [cdcRecords] found.
class CdcRecords {
  const new(
    this.resources,
    this.replaced,
    this.notes,
    this.orderGroups,
    this.undated,
  );

  /// The new records, as FHIR R4 JSON.
  final List<Map<String, Object?>> resources;

  /// For each of [resources], the order group it came from: the index of its
  /// RXA among the message's RXA segments (0 for the first).
  final List<int> orderGroups;

  /// The ids of [resources] dated only by the message (MSH-7, R3's "else
  /// message date"): a resend of the same record carries a new date that
  /// says nothing new about the patient.
  final Set<String> undated;

  /// The fullUrls of the Observations they replace.
  final Set<String> replaced;

  /// What could not be rewritten, one line each.
  final List<String> notes;
}

typedef _Obx = (V2Segment, Map<String, Object?>);

/// The records CDC's patient-level OBX in [message] stand for, given the
/// [bundle] HL7's maps made from it.
CdcRecords cdcRecords(V2Message message, Map<String, Object?> bundle) {
  final entries = [
    for (final e in bundle['entry'] as List? ?? const [])
      (e as Map).cast<String, Object?>(),
  ];
  final observations = [
    for (final e in entries)
      if (_resource(e)['resourceType'] == 'Observation') e,
  ];
  final patient = entries.firstWhere(
    (e) => _resource(e)['resourceType'] == 'Patient',
    orElse: () => const {},
  )['fullUrl'];
  final notes = <String>[];
  final resources = <Map<String, Object?>>[];
  final orderGroups = <int>[];
  final undated = <String>{};
  final replaced = <String>{};
  final msh7 = _date(message.segments.first.field(7).first.text);

  // Each order group (ORC, RXA, its OBX), each OBX with the Observation HL7's
  // maps made from it. The maps make one Observation per OBX, in message
  // order; the code is checked so a mismatch is reported, never silently
  // paired.
  final groups = <_Group>[];
  var next = 0;
  var rxaCount = 0;
  for (final s in message.segments) {
    if (s.name == 'ORC') groups.add(_Group());
    if (s.name == 'RXA') {
      if (groups.isEmpty || groups.last.rxa != null) groups.add(_Group());
      groups.last
        ..rxa = s
        ..rxaIndex = rxaCount++;
    }
    if (s.name != 'OBX') continue;
    if (next >= observations.length) {
      notes.add('OBX-${_text(s, 1)}: no Observation was made from it');
      continue;
    }
    final entry = observations[next++];
    final obsCode = _firstCode(_resource(entry)['code']);
    final obxCode = _question(s);
    if (obsCode != obxCode) {
      notes.add(
        'OBX-${_text(s, 1)}: its Observation is coded "$obsCode", not '
        '"$obxCode"; not rewritten',
      );
      continue;
    }
    // HL7's map (third_party/hl7-v2-to-fhir, OBX[Observation]) makes no
    // value[x] from some OBX-5: it has no row for value types ID and TS, and
    // none for a repeated value. For a transplant date (CDSi 171), whose
    // value is read before its OBX-14, what was sent is kept, whatever
    // OBX-11 says, since the Observation passes through either way: one TS
    // that is a calendar date as that date, anything else as the string it
    // is, when any repetition has text (a "N", or two dates, must not leave
    // the record dated by OBX-14).
    //
    // For any other code a single answer is kept as its text: an ID "N" was
    // lost, and the condition it denies counted (2027-01-02).
    final converted = _resource(entry);
    if (!_isTransplantDate(converted['code']) &&
        !converted.keys.any((k) => k.startsWith('value')) &&
        s.field(5).toList().length == 1 &&
        (_text(s, 5) ?? '').isNotEmpty) {
      converted['valueString'] = _text(s, 5);
    }
    if (_isTransplantDate(converted['code']) &&
        !converted.keys.any((k) => k.startsWith('value'))) {
      final repeats = s.field(5).toList();
      final sent = repeats.map((r) => r.text ?? '').join('~');
      final stamp = repeats.length == 1 && _text(s, 2) == 'TS'
          ? _stamp(sent.trim())
          : null;
      if (repeats.any((r) => (r.text ?? '').isNotEmpty)) {
        converted[stamp == null ? 'valueString' : 'valueDateTime'] =
            stamp ?? sent;
      }
    }
    // IZ-22: "The value of OBX-11 (Observation Result Status) SHALL be
    // "F"" (CDC's guide, read 2026-12-27, verbatim). A withdrawn (W),
    // deleted (D) or any other non-final result is not rewritten below (its
    // Observation stays as the map converted it); an empty status breaks
    // IZ-22 but withdraws nothing, so it is read, with a note.
    final status = _text(s, 11);
    if (status != null && status != 'F') {
      notes.add(
        'OBX-${_text(s, 1)}: OBX-11 is "$status", not F (IZ-22); not rewritten',
      );
      continue;
    }
    if (status == null && _rewritten.contains(obxCode)) {
      notes.add('OBX-${_text(s, 1)}: OBX-11 is empty (IZ-22 requires F)');
    }
    if (groups.isEmpty) groups.add(_Group());
    groups.last.obx.add((s, entry));
  }

  for (final g in groups) {
    final cvx = g.rxa?.field(5).first;
    final cvxCode = cvx?.component(1).text;
    final placeholder = cvxCode == null || cvxCode == '998';
    final bySub = <String, List<_Obx>>{};
    for (final o in g.obx) {
      bySub.putIfAbsent(_text(o.$1, 4) ?? '', () => []).add(o);
    }
    for (final sub in bySub.values) {
      String? dateOf(String loinc) {
        for (final (s, _) in sub) {
          if (_question(s) == loinc) return _date(s.field(5).first.text);
        }
        return null;
      }

      final effective = dateOf(effectiveDateLoinc);
      final expires = dateOf(expirationDateLoinc);
      final contraindications = [
        for (final o in sub)
          if (_question(o.$1) == contraindicationLoinc) o,
      ];
      final reactions = [
        for (final o in sub)
          if (_question(o.$1) == reactionLoinc) o,
      ];
      final paired =
          placeholder && contraindications.length == 1 && reactions.length == 1;
      final hasCondition = sub.any(
        (o) => _conditionQuestions.contains(_question(o.$1)),
      );

      for (final (s, entry) in sub) {
        final question = _question(s);
        if (!_rewritten.contains(question)) continue;
        final obs = _resource(entry);
        final value = obs['valueCodeableConcept'];
        // A transplant date (CDSi observation 171) is itself a date: with
        // none of its own it has none, and the message date is not it
        // (OpenEvidence 2026-12-29: "Code recorded less than 6 months ago,
        // or its date is unknown: give no firm due date").
        final start =
            effective ??
            _date(_text(s, 14)) ??
            (_isTransplantDate(value) ? null : msh7);
        final id = 'cdc-${obs['id']}';
        final Map<String, Object?>? made;
        if (question == effectiveDateLoinc || question == expirationDateLoinc) {
          // Read with the condition it dates; nothing of its own.
          if (!hasCondition) {
            notes.add(
              'OBX-${_text(s, 1)}: a $question date with no condition in its '
              'sub-ID; not read',
            );
            continue;
          }
          made = null;
        } else if (value == null) {
          notes.add('OBX-${_text(s, 1)}: $question has no coded answer');
          continue;
        } else if (question == reactionLoinc && paired) {
          made = null;
        } else if (question == contraindicationLoinc && paired) {
          made = _allergy(
            id,
            patient,
            code: value,
            reaction: _resource(reactions.single.$2)['valueCodeableConcept'],
            onset: start,
            reactionOnset: _date(_text(reactions.single.$1, 14)),
          );
        } else if (question == reactionLoinc &&
            !placeholder &&
            !_vaccineIndependentReactions.contains(_firstCode(value))) {
          made = _allergy(
            id,
            patient,
            code: {
              'coding': [
                {
                  'system': 'http://hl7.org/fhir/sid/cvx',
                  'code': cvxCode,
                  if (cvx!.component(2).text != null)
                    'display': cvx.component(2).text,
                },
              ],
            },
            reaction: value,
            onset: start,
            reactionOnset: _date(_text(s, 14)),
          );
        } else if (question == serologyLoinc) {
          made = {
            'resourceType': 'Observation',
            'id': id,
            'status': 'final',
            'code': value,
            'subject': {'reference': patient},
            'effectiveDateTime': ?start,
          };
        } else {
          made = _condition(id, patient, value, start, expires);
        }
        replaced.add(entry['fullUrl']! as String);
        if (made != null) {
          resources.add(made);
          orderGroups.add(g.rxaIndex);
          if (effective == null && _date(_text(s, 14)) == null) {
            undated.add(made['id']! as String);
          }
        }
      }
    }
  }
  return CdcRecords(resources, replaced, notes, orderGroups, undated);
}

class _Group {
  V2Segment? rxa;

  /// The index of [rxa] among the message's RXA segments; -1 before any.
  int rxaIndex = -1;
  final obx = <_Obx>[];
}

Map<String, Object?> _resource(Map<String, Object?> entry) =>
    (entry['resource']! as Map).cast<String, Object?>();

String? _question(V2Segment obx) => obx.field(3).first.component(1).text;

String? _text(V2Segment s, int field) => s.field(field).first.text;

String? _firstCode(Object? concept) {
  final coding = (concept as Map?)?['coding'] as List?;
  if (coding == null || coding.isEmpty) return null;
  return (coding.first as Map)['code'] as String?;
}

/// A version 2 timestamp as a FHIR date, to the precision sent (year, year
/// and month, or day); null when the whole text is not a timestamp or its
/// date or time cannot be. The form is the one primitives.dart cites (HL7
/// v2.5.1 Chapter 2A: YYYY[MM[DD[HH[MM[SS[.S[S[S[S]]]]]]]]][+/-ZZZZ]),
/// nested as written there: [toFhirPrimitive] converts the date and
/// checks neither the nesting of a fraction nor any range. The ranges here
/// are those of the FHIR dateTime the value becomes (R4B dateTime's regex,
/// read 2026-12-30 in hl7.fhir.r4b.core#4.3.0 StructureDefinition-
/// dateTime.json: hour "([01][0-9]|2[0-3])", minute "[0-5][0-9]", zone
/// "((0[0-9]|1[0-3]):[0-5][0-9]|14:00)"); a second of 60, which that regex
/// takes, is not taken here.
String? _stamp(String v2) {
  final m = RegExp(
    r'^(\d{4})(?:(\d{2})(?:(\d{2})(?:(\d{2})(?:(\d{2})'
    r'(?:(\d{2})(?:\.\d{1,4})?)?)?)?)?)?(?:[+-](\d{2})(\d{2}))?$',
  ).firstMatch(v2);
  if (m == null) return null;
  int? n(int group) => m[group] == null ? null : int.parse(m[group]!);
  final (year, month, day) = (n(1)!, n(2), n(3));
  if (year < 1 || (month != null && (month < 1 || month > 12))) return null;
  if (day != null && DateTime(year, month!, day).day != day) return null;
  if ((n(4) ?? 0) > 23 || (n(5) ?? 0) > 59 || (n(6) ?? 0) > 59) return null;
  final (zoneHour, zoneMinute) = (n(7) ?? 0, n(8) ?? 0);
  if (zoneMinute > 59 || zoneHour * 60 + zoneMinute > 14 * 60) return null;
  final date = toFhirPrimitive(v2, 'date').value;
  return date is String ? date : null;
}

/// Whether [concept] is CDSi observation 171, "Date of hematopoietic stem
/// cell transplant" (schedule supporting data 4.66).
bool _isTransplantDate(Object? concept) =>
    (((concept as Map?)?['coding'] as List?) ?? const <Object?>[]).any(
      (c) =>
          c is Map &&
          c['code'] == '171' &&
          cdsiObservationSystems.contains(c['system']),
    );

/// A version 2 date or timestamp (YYYYMMDD...) as a FHIR date. A year alone
/// or a year and month is not taken, so such a record is dated by its
/// message: tried and undone 2026-12-29, because a partial date then ended a
/// pregnancy in January, met "within 7 days" for a reaction dated only by
/// its month, and took VXC23 off its own date.
String? _date(String? v2) {
  if (v2 == null) return null;
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})').firstMatch(v2);
  if (m == null) return null;
  return '${m[1]}-${m[2]}-${m[3]}';
}

/// A Condition. With an expiration date it carries abatementDateTime, and
/// Condition's invariant con-4 makes it inactive: "If condition is abated,
/// then clinicalStatus must be either inactive, resolved, or remission" (read
/// 2026-12-27 in StructureDefinition-Condition.json, hl7.fhir.r4b.core
/// 4.3.0, verbatim). The forecaster reads the abatement date as the end
/// whenever the status is not active (cicada/lib/utils/period_of_condition.dart).
Map<String, Object?> _condition(
  String id,
  Object? patient,
  Object? code,
  String? onset,
  String? abatement,
) => {
  'resourceType': 'Condition',
  'id': id,
  'clinicalStatus': {
    'coding': [
      {
        'system': 'http://terminology.hl7.org/CodeSystem/condition-clinical',
        'code': abatement == null ? 'active' : 'inactive',
      },
    ],
  },
  'code': code,
  'subject': {'reference': patient},
  'onsetDateTime': ?onset,
  'abatementDateTime': ?abatement,
};

/// An AllergyIntolerance, active. [reactionOnset] is the reaction OBX's own
/// OBX-14 (Date/Time of the Observation), never the message date. R4
/// AllergyIntolerance.reaction.onset, read 2026-12-27 in
/// hl7.fhir.r4.core#4.0.1 StructureDefinition-AllergyIntolerance.json,
/// verbatim: "Record of the date and/or time of the onset of the Reaction."
/// OpenEvidence 2026-12-22, B9, rules a dated and an undated reaction apart
/// ("with no reaction date, 079 as possible, verify").
Map<String, Object?> _allergy(
  String id,
  Object? patient, {
  required Object? code,
  required Object? reaction,
  required String? onset,
  String? reactionOnset,
}) => {
  'resourceType': 'AllergyIntolerance',
  'id': id,
  'clinicalStatus': {
    'coding': [
      {
        'system':
            'http://terminology.hl7.org/CodeSystem/allergyintolerance-clinical',
        'code': 'active',
      },
    ],
  },
  'code': code,
  'patient': {'reference': patient},
  'onsetDateTime': ?onset,
  'reaction': [
    {
      'manifestation': [reaction],
      'onset': ?reactionOnset,
    },
  ],
};

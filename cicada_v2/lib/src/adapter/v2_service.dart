/// The version 2 service: a VXU is converted and kept in memory, a QBP Z44 is
/// answered with the forecaster's evaluated history and forecast.
///
/// V2-PLAN.md, "cicada_v2 adapter":
/// - VXU Z22: converted with HL7's maps ([V2ToFhir]), CDC's patient-level OBX
///   rewritten ([cdcRecords]), held in memory keyed by the patient identifier
///   (ID, assigning authority, type), answered with ACK Z23.
/// - QBP Z44: looked up by QPD-3. An exact match is the same identifier (our
///   local rule). The assessment date is the date in the query's MSH-7 (our
///   local rule, since Z44 carries none). A hit is answered with RSP Z42
///   from the forecaster's FHIR reply; a miss with RSP Z33.
/// - Anything else: ACK AR, "Message Is Rejected Due to Unrecognized Message
///   Type" (Appendix B).
///
/// Nothing is written to disk: cicada stores no patient data (Grey,
/// 2026-10-18), and the store lives only as long as the process.
library;

import 'dart:convert';

import 'package:cicada/cicada.dart';
import 'package:cicada_v2/src/adapter/cdc_records.dart';
import 'package:cicada_v2/src/interpreter/interpreter.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:cicada_v2/src/outbound/ack.dart';
import 'package:cicada_v2/src/outbound/rsp.dart';
import 'package:cicada_v2/src/outbound/v2_text.dart';
import 'package:fhir_r4/fhir_r4.dart';

/// A patient identifier: CX.1 ID, CX.4 assigning authority (its first
/// component, the namespace ID), CX.5 identifier type.
typedef PatientKey = ({String id, String authority, String type});

/// One stored dose: its order group as received and the resources it made.
class StoredDose {
  new(this.orderKey, this.match, this.history, this.resources);

  /// ORC-3 (filler order number, EI.1 and EI.2), the identifier CDC's
  /// guide uses to find a dose again ("the filler ID in ORC-3 should be the
  /// same between messages as this ID may be crucial to identifying the
  /// correct administration to remove", Appendix B, Deletions); null when
  /// ORC-3 is empty or 9999 (IZ-45's placeholder for a dose not given).
  final String? orderKey;

  /// CVX, RXA-3 date, RXA-20 and RXA-6: what identifies a dose sent without
  /// an ORC-3 (our local rule; the guide leaves add-or-update criteria to
  /// each IIS).
  final String match;

  /// Its ORC, RXA and RXR as received, with its Immunization's id.
  final HistoryDose history;

  /// Its Immunization, the Organization that made it, and the records of
  /// its order group (OBX under its RXA).
  final List<Map<String, Object?>> resources;
}

/// What one patient's VXU messages left in the store.
class StoredPatient {
  new(this.pid);

  /// The latest PID segment as received, echoed in RSP Z42.
  String pid;

  /// The Patient resource from the latest VXU.
  Map<String, Object?>? patient;

  /// Every identifier this patient was sent under.
  final Set<PatientKey> keys = {};

  /// The doses, in the order first received.
  final List<StoredDose> doses = [];

  /// Records not tied to a dose (OBX under a CVX 998 placeholder), each
  /// kept once however often it is resent.
  final List<Map<String, Object?>> otherRecords = [];

  /// Every record the forecaster reads.
  List<Map<String, Object?>> get records => [
    for (final d in doses) ...d.resources,
    ...otherRecords,
  ];

  /// Each dose's ORC, RXA and RXR as received, in order.
  List<HistoryDose> get history => [for (final d in doses) d.history];

  /// The [otherRecords] dated only by the message that brought them.
  final Set<Map<String, Object?>> _undated = Set.identity();

  /// Adds [record] unless the same record (ignoring its id and the
  /// per-message references to the Patient and the placeholder) is held.
  ///
  /// An [undated] record, dated only by its message (R3's "else message
  /// date"), replaces a held undated record that differs only in that date:
  /// resending it each visit keeps one, dated by the latest message. The
  /// latest date, not the first, because some records count only for a time
  /// after their date (a pregnancy ends 42 weeks 6 days after it), and a
  /// resend is the sender saying the record holds as of this message. A
  /// record with its own date (OBX-14, 30946-8) is never merged with
  /// another date.
  void addOther(Map<String, Object?> record, {bool undated = false}) {
    if (undated) {
      final key = _contentKey(record, undated: true);
      for (var i = 0; i < otherRecords.length; i++) {
        final held = otherRecords[i];
        if (_undated.contains(held) &&
            _contentKey(held, undated: true) == key) {
          if (_later(record, held)) {
            _undated.remove(held);
            otherRecords[i] = record;
            _undated.add(record);
          }
          return;
        }
      }
    }
    final key = _contentKey(record);
    if (otherRecords.every((r) => _contentKey(r) != key)) {
      otherRecords.add(record);
      if (undated) _undated.add(record);
    }
  }
}

/// Whether [a]'s start date is after [b]'s (ISO dates compare as text).
bool _later(Map<String, Object?> a, Map<String, Object?> b) {
  String date(Map<String, Object?> r) =>
      (r['onsetDateTime'] ?? r['effectiveDateTime'] ?? '') as String;
  return date(a).compareTo(date(b)) > 0;
}

String _contentKey(Map<String, Object?> record, {bool undated = false}) =>
    jsonEncode({
      for (final e in record.entries)
        if (!const {'id', 'subject', 'patient', 'partOf'}.contains(e.key) &&
            !(undated && _dateKeys.contains(e.key)))
          e.key: e.value,
    });

/// The start dates [cdcRecords] writes (Condition, AllergyIntolerance,
/// Observation).
const _dateKeys = {'onsetDateTime', 'effectiveDateTime'};

/// The version 2 service.
class V2Service {
  new({
    V2ToFhir? converter,
    DateTime Function()? clock,
    this.sender = const ReplySender(),
  }) : converter = converter ?? V2ToFhir(),
       _clock = clock ?? DateTime.now;

  final V2ToFhir converter;
  final DateTime Function() _clock;
  final ReplySender sender;
  var _controlIds = 0;

  final Map<PatientKey, StoredPatient> _store = {};

  /// The stored patient for [key], or null.
  StoredPatient? patient(PatientKey key) => _store[key];

  /// Forgets every patient.
  void clear() => _store.clear();

  String _nextControlId() =>
      'CICADA${_clock().toUtc().millisecondsSinceEpoch}-${++_controlIds}';

  /// The reply to [text], one HL7 message.
  String handle(String text) {
    // Throws FormatException when there is no MSH to answer (a reply needs
    // MSH-10 for MSA-2); the SOAP layer answers that with a fault.
    final inbound = V2Inbound.parse(text);
    final type = inbound.msh(9).split('^');
    final messageType = type.first;
    final trigger = type.length > 1 ? type[1] : '';
    final processing = processingIdProblem(inbound);
    if (processing != null && processing.severity == ErrSeverity.error) {
      return _ack(inbound, AckCode.ar, [processing]);
    }
    if (messageType == 'VXU' && trigger == 'V04') {
      return _vxu(text, inbound, processing);
    }
    if (messageType == 'QBP' && trigger == 'Q11') {
      return _qbp(text, inbound, processing);
    }
    return _ack(inbound, AckCode.ar, [
      V2Error(
        hl7Code: 200,
        severity: ErrSeverity.error,
        location: const ['MSH', '1', '9'],
        userMessage:
            'Only VXU^V04 and QBP^Q11 (Z44) are accepted; '
            'received ${inbound.msh(9)}.',
      ),
    ]);
  }

  String _ack(V2Inbound inbound, AckCode code, List<V2Error> errors) =>
      buildAck(
        inbound,
        code: code,
        errors: errors,
        sender: sender,
        now: _clock(),
        controlId: _nextControlId(),
      );

  /// The stored patient for a VXU whose PID-3 lists [keys], made or merged
  /// as needed, with [pid] as its latest PID. When the identifiers were held
  /// by separate patients, the VXU says they are one person: the others'
  /// doses and records move to the first, without duplicating any.
  StoredPatient _patientFor(List<PatientKey> keys, String pid) {
    final held = <StoredPatient>[];
    for (final k in keys) {
      final p = _store[k];
      if (p != null && !held.contains(p)) held.add(p);
    }
    final stored = held.isEmpty ? StoredPatient(pid) : held.first;
    for (final other in held.skip(1)) {
      for (final d in other.doses) {
        final same = stored.doses.any(
          (s) => s.orderKey != null && d.orderKey != null
              ? s.orderKey == d.orderKey
              : s.match == d.match,
        );
        if (!same) stored.doses.add(d);
      }
      for (final r in other.otherRecords) {
        stored.addOther(r, undated: other._undated.contains(r));
      }
      stored.keys.addAll(other.keys);
    }
    stored
      ..keys.addAll(keys)
      ..pid = pid;
    for (final k in stored.keys) {
      _store[k] = stored;
    }
    return stored;
  }

  String _vxu(String text, V2Inbound inbound, V2Error? processing) {
    final message = V2Message.parse(text);
    final keys = _keys(_segment(message, 'PID')?.field(3));
    if (keys.isEmpty) {
      return _ack(inbound, AckCode.ae, [
        ?processing,
        const V2Error(
          hl7Code: 101,
          severity: ErrSeverity.error,
          location: ['PID', '1', '3'],
          userMessage: 'PID-3 (patient identifier) is missing.',
        ),
      ]);
    }
    // RXA-3, Date/Time Start of Administration, is R [1..1] in the CDC guide's
    // RXA table (release 1.5, chapter 5; read 2026-12-27 in its text). A dose
    // without it cannot be evaluated, so the message is refused before
    // anything is stored.
    final rxas = message.segments.where((s) => s.name == 'RXA').toList();
    for (var i = 0; i < rxas.length; i++) {
      if (rxas[i].field(3).firstOrNull?.text?.isEmpty ?? true) {
        return _ack(inbound, AckCode.ae, [
          ?processing,
          V2Error(
            hl7Code: 101,
            severity: ErrSeverity.error,
            location: ['RXA', '${i + 1}', '3'],
            userMessage: 'RXA-3 (date given) is missing.',
          ),
        ]);
      }
    }
    final converted = converter.convert(text);
    final errors = [
      for (final i in converted.issues)
        if (i.error)
          V2Error(hl7Code: 207, severity: ErrSeverity.error, userMessage: '$i'),
    ];
    if (errors.isNotEmpty) {
      return _ack(inbound, AckCode.ae, [?processing, ...errors]);
    }
    final cdc = cdcRecords(message, converted.bundle);
    final stored = _patientFor(keys, inbound.segment('PID')!);

    // The Bundle's entries point at each other by fullUrl (urn:uuid:...).
    // The forecaster's Parameters carry no Bundle, so each such reference
    // is written as a relative one (Type/id), which the forecaster resolves
    // against the resources sent with it: a dose's manufacturer is the MVX
    // on the Organization RXA-17 became (cicada/lib/utils/
    // codes_from_immunization.dart, rule 3).
    final entries = [
      for (final e in converted.bundle['entry'] as List? ?? const [])
        (e as Map).cast<String, Object?>(),
    ];
    final relative = {
      for (final e in entries)
        e['fullUrl']! as String:
            '${(e['resource']! as Map)['resourceType']}/'
            '${(e['resource']! as Map)['id']}',
    };
    final resources = [
      for (final e in entries)
        if (!cdc.replaced.contains(e['fullUrl']))
          _relink((e['resource']! as Map).cast<String, Object?>(), relative),
    ];
    final byRelative = {
      for (final r in resources) '${r['resourceType']}/${r['id']}': r,
    };
    // HL7's maps make one Immunization per RXA, in message order.
    final immunizations = [
      for (final r in resources)
        if (r['resourceType'] == 'Immunization') r,
    ];
    final orders = _orderGroups(inbound);
    final parsed = _parsedOrderGroups(message);
    final groupOfImmunization = <String, int>{
      for (var i = 0; i < immunizations.length; i++)
        'Immunization/${immunizations[i]['id']}': i,
    };
    // Each order group's records: the Observations HL7's maps made from its
    // OBX (partOf its Immunization) and CDC's records made from them.
    final groupRecords = <int, List<Map<String, Object?>>>{};
    for (final r in resources) {
      if (r['resourceType'] != 'Observation') continue;
      final part = ((r['partOf'] as List?)?.firstOrNull as Map?)?['reference'];
      groupRecords
          .putIfAbsent(groupOfImmunization[part] ?? -1, () => [])
          .add(r);
    }
    for (var i = 0; i < cdc.resources.length; i++) {
      groupRecords
          .putIfAbsent(cdc.orderGroups[i], () => [])
          .add(_relink(cdc.resources[i], relative));
    }

    final notes = [...cdc.notes];
    final before = [...stored.doses];
    for (var i = 0; i < immunizations.length; i++) {
      final imm = immunizations[i];
      final records = groupRecords[i] ?? const [];
      if (_isPlaceholder(imm) || i >= orders.length || i >= parsed.length) {
        for (final r in records) {
          stored.addOther(r, undated: cdc.undated.contains(r['id']));
        }
        continue;
      }
      final order = orders[i];
      final (:orc, :rxa) = parsed[i];
      final dose = StoredDose(
        _orderKey(orc),
        [
          rxa.field(5).first.component(1).text ?? '',
          (rxa.field(3).first.text ?? '').padRight(8).substring(0, 8),
          rxa.field(20).first.text ?? '',
          rxa.field(6).first.text ?? '',
        ].join('|'),
        HistoryDose(
          immunizationId: imm['id']! as String,
          orc: order.orc ?? 'ORC|RE',
          rxa: order.rxa,
          rxr: order.rxr,
        ),
        [
          imm,
          ?byRelative[(imm['manufacturer'] as Map?)?['reference']],
          ...records,
        ],
      );
      // A dose matches one stored before this message: by ORC-3 when both
      // have one, else by CVX, date, completion status and amount.
      final match = before
          .where(
            (d) => d.orderKey != null && dose.orderKey != null
                ? d.orderKey == dose.orderKey
                : d.match == dose.match,
          )
          .firstOrNull;
      // RXA-21 (table 0323): D deletes the matched dose; A, U or empty adds
      // it, replacing a match, since resending a dose with action A "is
      // common practice" (CDC's guide, RXA-21, read 2026-12-27, verbatim).
      final action = rxa.field(21).first.text?.toUpperCase();
      if (action == 'D') {
        if (match == null) {
          notes.add(
            'RXA ${i + 1}: action D, but no stored dose has this ORC-3 or '
            'this vaccine and date; nothing deleted',
          );
        } else {
          stored.doses.remove(match);
        }
        continue;
      }
      if (match == null) {
        stored.doses.add(dose);
      } else {
        stored.doses[stored.doses.indexOf(match)] = dose;
        before.remove(match);
      }
    }
    for (final r in resources) {
      switch (r['resourceType']) {
        case 'Patient':
          stored.patient = r;
        // Should HL7's maps make one from another segment of the VXU.
        case 'Condition' || 'AllergyIntolerance':
          stored.addOther(r);
      }
    }
    return _ack(inbound, AckCode.aa, [
      ?processing,
      for (final n in notes)
        V2Error(hl7Code: 0, severity: ErrSeverity.information, userMessage: n),
    ]);
  }

  String _qbp(String text, V2Inbound inbound, V2Error? processing) {
    final message = V2Message.parse(text);
    final qpd = _segment(message, 'QPD');
    String z33(V2Error error) => buildRspZ33(
      inbound,
      error: error,
      sender: sender,
      now: _clock(),
      controlId: _nextControlId(),
    );
    final profile = qpd?.field(1).first.component(1).text;
    if (profile != 'Z44') {
      return z33(
        V2Error(
          hl7Code: 103,
          severity: ErrSeverity.error,
          location: const ['QPD', '1', '1'],
          userMessage:
              'Only Z44 (Request Evaluated History and Forecast) is '
              'answered; QPD-1 is "${profile ?? ''}".',
        ),
      );
    }
    final keys = _keys(qpd!.field(3));
    if (keys.isEmpty) {
      return z33(
        const V2Error(
          hl7Code: 101,
          severity: ErrSeverity.error,
          location: ['QPD', '1', '3'],
          userMessage: 'QPD-3 (patient identifier list) is missing.',
        ),
      );
    }
    final assessment = _date(message.segments.first.field(7).first.text);
    if (assessment == null) {
      return z33(
        const V2Error(
          hl7Code: 101,
          severity: ErrSeverity.error,
          location: ['MSH', '1', '7'],
          userMessage:
              'MSH-7 is not a date; it is the assessment date of a Z44 '
              'query.',
        ),
      );
    }
    StoredPatient? found;
    for (final k in keys) {
      found ??= _store[k];
    }
    if (found == null || found.patient == null) {
      return buildRspZ33(
        inbound,
        error: processing,
        sender: sender,
        now: _clock(),
        controlId: _nextControlId(),
      );
    }
    final response = forecastFromParameters(parametersFor(found, assessment));
    return buildRspZ42(
      inbound,
      pid: found.pid,
      history: found.history,
      response: response,
      assessmentDate: assessment,
      sender: sender,
      now: _clock(),
      controlId: _nextControlId(),
      warning: processing,
    );
  }
}

/// The forecaster's input for [stored] on [assessment]: the same Parameters
/// cicada takes over FHIR, one parameter per record, named for its resource
/// type.
Parameters parametersFor(StoredPatient stored, DateTime assessment) =>
    Parameters.fromJson({
      'resourceType': 'Parameters',
      'parameter': [
        {
          'name': 'assessmentDate',
          'valueDate': assessment.toIso8601String().substring(0, 10),
        },
        {'name': 'patient', 'resource': stored.patient},
        for (final r in stored.records)
          {'name': _lowerFirst(r['resourceType']! as String), 'resource': r},
      ],
    });

/// [resource] with every reference to a Bundle entry written as [relative]
/// gives it.
Map<String, Object?> _relink(
  Map<String, Object?> resource,
  Map<String, String> relative,
) {
  Object? walk(Object? v) {
    if (v is Map) {
      return {
        for (final e in v.entries)
          e.key as String: e.key == 'reference' && relative[e.value] != null
              ? relative[e.value]
              : walk(e.value),
      };
    }
    if (v is List) return [for (final x in v) walk(x)];
    return v;
  }

  return (walk(resource)! as Map).cast<String, Object?>();
}

/// Each RXA of [message] with the ORC before it (since the last RXA), in
/// order: the same order groups as [_orderGroups], parsed.
List<({V2Segment? orc, V2Segment rxa})> _parsedOrderGroups(V2Message message) {
  final out = <({V2Segment? orc, V2Segment rxa})>[];
  V2Segment? orc;
  for (final s in message.segments) {
    if (s.name == 'ORC') orc = s;
    if (s.name == 'RXA') {
      out.add((orc: orc, rxa: s));
      orc = null;
    }
  }
  return out;
}

/// ORC-3 as "EI.1^EI.2", or null when empty or 9999 (IZ-45).
String? _orderKey(V2Segment? orc) {
  final ei = orc?.field(3).first;
  final id = ei?.component(1).text;
  if (id == null || id == '9999') return null;
  return '$id^${ei!.component(2).text ?? ''}';
}

String _lowerFirst(String s) => s[0].toLowerCase() + s.substring(1);

/// CVX 998 "No vaccine administered" is the RXA a VXU sends when it carries
/// observations and no dose (CDC guide, CVX 998); it is not a dose.
bool _isPlaceholder(Map<String, Object?> immunization) {
  final coding =
      ((immunization['vaccineCode'] as Map?)?['coding'] as List?) ?? const [];
  return coding.any(
    (c) =>
        (c as Map)['system'] == 'http://hl7.org/fhir/sid/cvx' &&
        c['code'] == '998',
  );
}

V2Segment? _segment(V2Message message, String name) {
  for (final s in message.segments) {
    if (s.name == name) return s;
  }
  return null;
}

/// Every identifier in a CX field (PID-3, QPD-3) that has an ID.
List<PatientKey> _keys(List<V2Value>? field) => [
  for (final cx in field ?? const <V2Value>[])
    if (cx.component(1).text != null)
      (
        id: cx.component(1).text!,
        authority: cx.component(4).component(1).text ?? '',
        type: cx.component(5).text ?? '',
      ),
];

/// A version 2 date or timestamp's date, as a UTC midnight.
DateTime? _date(String? v2) {
  if (v2 == null) return null;
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})').firstMatch(v2);
  if (m == null) return null;
  final d = DateTime.utc(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
  return d.month == int.parse(m[2]!) && d.day == int.parse(m[3]!) ? d : null;
}

/// The ORC, RXA and RXR of each order group, as received.
List<({String? orc, String rxa, String? rxr})> _orderGroups(V2Inbound inbound) {
  final out = <({String? orc, String rxa, String? rxr})>[];
  String? orc;
  for (final s in inbound.segments) {
    final name = s.split('|').first;
    if (name == 'ORC') orc = s;
    if (name == 'RXA') {
      out.add((orc: orc, rxa: s, rxr: null));
      orc = null;
    }
    if (name == 'RXR' && out.isNotEmpty && out.last.rxr == null) {
      out[out.length - 1] = (orc: out.last.orc, rxa: out.last.rxa, rxr: s);
    }
  }
  return out;
}

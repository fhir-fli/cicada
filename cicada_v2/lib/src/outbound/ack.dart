import 'package:cicada_v2/src/outbound/v2_text.dart';

/// HL7 Table 0357, message error condition codes, as CDC's guide prints them
/// (Appendix A, "HL7-defined Table 0357 - Message error status codes"; read
/// 2026-12-25).
const table0357 = <int, String>{
  0: 'Message accepted',
  100: 'Segment sequence error',
  101: 'Required field missing',
  102: 'Data type error',
  103: 'Table value not found',
  200: 'Unsupported message type',
  201: 'Unsupported event code',
  202: 'Unsupported processing ID',
  203: 'Unsupported version ID',
  204: 'Unknown key identifier',
  205: 'Duplicate key identifier',
  206: 'Application record locked',
  207: 'Application internal error',
};

/// User-defined Table 0533, application error codes "agreed to by the
/// Immunization Information System Community" (Appendix A; read 2026-12-25).
const table0533 = <int, String>{
  1: 'Illogical Date error',
  2: 'Invalid Date',
  3: 'Illogical Value error',
  4: 'Invalid value',
  5: 'Table value not found',
  6: 'Required observation missing',
};

/// HL7 Table 0516, error severity (Appendix A).
enum ErrSeverity {
  /// "Transaction successful, but includes returned information."
  information('I'),

  /// "Transaction successful, but there may be issues."
  warning('W'),

  /// "Transaction was not successful."
  error('E');

  const ErrSeverity(this.code);
  final String code;
}

/// One ERR segment (Table 6-2). "Each error will have an ERR, so no repeats
/// are allowed" in ERR-2.
class V2Error {
  const V2Error({
    required this.hl7Code,
    required this.severity,
    this.location,
    this.applicationCode,
    this.userMessage,
  });

  /// ERR-3, Table 0357. "If ERR-3 has a value of "0", ERR-4 will have a value
  /// of "I"."
  final int hl7Code;

  /// ERR-4.
  final ErrSeverity severity;

  /// ERR-2 as components (segment, sequence, field, ...), for example
  /// ['PID', '1', '3']. Empty "if location is not meaningful".
  final List<String>? location;

  /// ERR-5, Table 0533.
  final int? applicationCode;

  /// ERR-8, "the text message to be displayed to the application user".
  final String? userMessage;

  String toSegment() {
    if (hl7Code == 0 && severity != ErrSeverity.information) {
      throw ArgumentError('ERR-3 0 takes ERR-4 I (Table 6-2, ERR-4).');
    }
    return v2Segment('ERR', [
      '',
      v2Components(location ?? const []),
      v2Components([hl7Code.toString(), table0357[hl7Code], 'HL70357']),
      severity.code,
      if (applicationCode == null)
        ''
      else
        v2Components([
          applicationCode.toString(),
          table0533[applicationCode],
          'HL70533',
        ]),
      '',
      '',
      v2Escape(userMessage),
    ]);
  }
}

/// Who the reply is from: MSH-3, MSH-4 and MSH-22.
class ReplySender {
  const ReplySender({
    this.application = 'CICADA',
    this.facility,
    this.organization,
  });

  final String application;
  final String? facility;
  final String? organization;
}

/// MSH for a reply to [inbound].
///
/// - MSH-3/4 are ours; MSH-5/6 are the sender's MSH-3/4, as the guide's
///   examples do (Appendix B, "Acknowledging Query That Returns No
///   Clients/Patients").
/// - MSH-11 echoes the received processing ID when it is one of Table 0103's
///   (D, P, T). Missing or not in the table, the reply says 'P' and the
///   problem is reported ([processingIdProblem]; OpenEvidence 2026-12-25,
///   v2-reply-2026-12-25.md, 12).
/// - MSH-12 '2.5.1' (IZ-15); MSH-15 and MSH-16 'NE' (IZ-52, IZ-53).
/// - MSH-22 is "The initiator of this message" (us) and MSH-23 "The final
///   recipient of this message", which is the sender's MSH-22 (Table 6-4).
String replyMsh(
  V2Inbound inbound, {
  required ReplySender sender,
  required DateTime now,
  required String controlId,
  required String messageType,
  required String profile,
}) {
  final processing =
      processingIdProblem(inbound) == null ? inbound.msh(11) : 'P';
  return [
    'MSH',
    r'^~\&',
    v2Escape(sender.application),
    v2Escape(sender.facility),
    inbound.msh(3),
    inbound.msh(4),
    v2TimestampZ(now),
    '',
    messageType,
    v2Escape(controlId),
    processing,
    '2.5.1',
    '',
    '',
    'NE',
    'NE',
    '',
    '',
    '',
    '',
    profile,
    v2Escape(sender.organization),
    inbound.msh(22),
  ].join('|').replaceFirst(RegExp(r'\|+$'), '');
}

/// HL7 Table 0103, processing ID (Appendix A, "HL7-defined Table 0103 -
/// Processing ID"; read 2026-12-25).
const table0103 = <String, String>{
  'D': 'Debugging',
  'P': 'Production',
  'T': 'Training',
};

/// What is wrong with the received MSH-11, if anything. OpenEvidence
/// 2026-12-25 (v2-reply-2026-12-25.md, 12): "Missing MSH-11: Replying with P
/// is reasonable, but also report ERR-3 101 (required field missing) at
/// MSH-11. Do not default silently. Invalid MSH-11: Do not copy it. Reply
/// with P and error 202." A missing one is a warning (the message is still
/// handled); one not in Table 0103 is an error: 202 "Unsupported processing
/// ID" is a reason Table 0008 gives for AR.
V2Error? processingIdProblem(V2Inbound inbound) {
  final id = inbound.msh(11);
  if (id.isEmpty) {
    return const V2Error(
      hl7Code: 101,
      severity: ErrSeverity.warning,
      location: ['MSH', '1', '11'],
      userMessage: 'MSH-11 (processing ID) is missing; the reply uses P.',
    );
  }
  if (!table0103.containsKey(id.split('^').first)) {
    return const V2Error(
      hl7Code: 202,
      severity: ErrSeverity.error,
      location: ['MSH', '1', '11'],
      userMessage: 'MSH-11 (processing ID) is not D, P or T.',
    );
  }
  return null;
}

/// The acknowledgement codes of HL7 Table 0008.
enum AckCode {
  /// "Message was accepted without error."
  aa,

  /// "Message was processed and errors are being reported."
  ae,

  /// "Message was rejected": unsupported message type, event code, processing
  /// ID, or "Unable to process for reasons unrelated to format or content".
  ar;

  String get code => name.toUpperCase();
}

/// ACK, Profile Z23 (chapter 6).
///
/// MSH-9 is ACK^V04^ACK for a VXU and ACK^Q11^ACK otherwise. IZ-51 allows only
/// those two ("ACK^VO4^ACK" there, with the letter O; the event code is V04),
/// and the guide acknowledges a message of an unrecognised type with
/// ACK^Q11^ACK (Appendix B, "Message Is Rejected Due to Unrecognized Message
/// Type").
/// MSH-21 is "Z23^CDCPHINVS" (IZ-54). MSA-3 and MSA-6 are not supported
/// (Table 6-3), so the reason travels only in ERR, one per error.
String buildAck(
  V2Inbound inbound, {
  required AckCode code,
  List<V2Error> errors = const [],
  required ReplySender sender,
  required DateTime now,
  required String controlId,
}) {
  if (code == AckCode.aa &&
      errors.any((e) => e.severity == ErrSeverity.error)) {
    throw ArgumentError('AA "accepted without error" with an error ERR.');
  }
  final trigger = inbound.triggerEvent == 'V04' ? 'V04' : 'Q11';
  return [
    replyMsh(
      inbound,
      sender: sender,
      now: now,
      controlId: controlId,
      messageType: 'ACK^$trigger^ACK',
      profile: 'Z23^CDCPHINVS',
    ),
    v2Segment('MSA', [code.code, inbound.controlId]),
    for (final e in errors) e.toSegment(),
  ].join('\r');
}

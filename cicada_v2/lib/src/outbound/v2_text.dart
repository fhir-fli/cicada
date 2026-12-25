import 'package:hl7v2_parser/hl7v2_parser.dart';

/// Writing ER7 text for the replies (ACK, RSP Z33, RSP Z42).
///
/// CDC's guide fixes the separators: IZ-12 "The MSH.1 (Field Separator) SHALL
/// be valued '|'" and IZ-13 "The MSH.2 (Encoding Characters) SHALL be valued
/// '^~\&'" (HL7 Version 2.5.1 Implementation Guide for Immunization
/// Messaging, Release 1.5, 2018 update, Table 6-4 conformance statements;
/// read 2026-12-25).
/// Every reply uses them, and values are escaped with HL7's sequences
/// (\F\ \S\ \R\ \E\ \T\).
const Separators v2Separators = Separators.standard;

/// One value escaped for ER7 text; null is empty. A line break would end the
/// segment, and ST and its kin allow only printable characters, so line
/// breaks and other control characters become spaces.
String v2Escape(String? value) =>
    value == null
        ? ''
        : Hl7Escape.escape(
          value.replaceAll(RegExp(r'[\x00-\x1F\x7F]+'), ' '),
          v2Separators,
        );

/// Components joined by '^', each escaped, trailing empty components dropped.
String v2Components(List<String?> parts) {
  final escaped = parts.map(v2Escape).toList();
  while (escaped.isNotEmpty && escaped.last.isEmpty) {
    escaped.removeLast();
  }
  return escaped.join(v2Separators.component);
}

/// A segment from already-encoded fields (field 1 first), trailing empty
/// fields dropped.
String v2Segment(String name, List<String> fields) {
  final f = [...fields];
  while (f.isNotEmpty && f.last.isEmpty) {
    f.removeLast();
  }
  return [name, ...f].join(v2Separators.field);
}

/// TS_Z, as MSH-7 asks: "The degree of precision must be at least to the
/// second, (format YYYYMMDDHHMMSS+/-ZZZZ)" (Table 10-5).
String v2TimestampZ(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final offset = t.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '+';
  final minutes = offset.inMinutes.abs();
  return '${t.year.toString().padLeft(4, '0')}${two(t.month)}${two(t.day)}'
      '${two(t.hour)}${two(t.minute)}${two(t.second)}'
      '$sign${two(minutes ~/ 60)}${two(minutes % 60)}';
}

/// A FHIR date or dateTime ('2026-09-01', '2026-09-01T00:00:00Z') as an HL7
/// DT ('20260901').
String v2Date(String fhirDate) =>
    fhirDate.length < 10
        ? fhirDate.replaceAll('-', '')
        : fhirDate.substring(0, 10).replaceAll('-', '');

/// A received message kept as text, for the parts a reply echoes.
///
/// The replies copy segments back unchanged (QPD into QAK and QPD; PID, ORC,
/// RXA and RXR into RSP Z42), so the received text is kept rather than a
/// parsed and re-encoded copy. That is only sound with the guide's separators,
/// so any other separators are refused.
class V2Inbound {
  V2Inbound._(this.segments);

  /// Splits [text] into segments. Breaks may be CR, LF or CRLF.
  factory V2Inbound.parse(String text) {
    final lines =
        text
            .replaceAll('\r\n', '\r')
            .replaceAll('\n', '\r')
            .split('\r')
            .where((l) => l.trim().isNotEmpty)
            .toList();
    if (lines.isEmpty || !lines.first.startsWith(r'MSH|^~\&')) {
      throw const FormatException(
        r'The message does not start MSH|^~\& (IZ-12, IZ-13).',
      );
    }
    return V2Inbound._(lines);
  }

  /// The segments as received.
  final List<String> segments;

  /// The first segment named [name], as received, or null.
  String? segment(String name) {
    for (final s in segments) {
      if (s.startsWith('$name|') || s == name) return s;
    }
    return null;
  }

  /// MSH-[n] as received (encoded). MSH-1 is the field separator itself, so
  /// the n-th '|' piece is MSH-(n+1).
  String msh(int n) {
    if (n == 1) return '|';
    final parts = segments.first.split('|');
    return n - 1 < parts.length ? parts[n - 1] : '';
  }

  /// Field [n] of the first segment named [name], as received.
  String field(String name, int n) {
    final s = segment(name);
    if (s == null) return '';
    final parts = s.split('|');
    return n < parts.length ? parts[n] : '';
  }

  /// MSH-10, which the reply's MSA-2 echoes.
  String get controlId => msh(10);

  /// MSH-9.2, the trigger event (V04, Q11).
  String get triggerEvent {
    final parts = msh(9).split('^');
    return parts.length > 1 ? parts[1] : '';
  }
}

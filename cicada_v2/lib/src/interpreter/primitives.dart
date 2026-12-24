/// Version 2 text to FHIR primitive values.
///
/// Dates and times: the guide leaves the conversion to ISO 8601 (Mapping
/// Guidelines, read 2026-12-24 from mapping_guidelines.md at commit
/// 873b331b: "One must use ISO 8601 ... to understand the variances"). The
/// version 2 form is HL7 v2.5.1 Chapter 2A, DTM: YYYY[MM[DD[HH[MM[SS[.S[S[S[S]]]]]]]]][+/-ZZZZ].
/// The FHIR forms are R4 datatypes.html: date YYYY, YYYY-MM or YYYY-MM-DD;
/// dateTime the same or a full time, and "If hours and minutes are
/// specified, a time zone SHALL be populated"; instant a full time to the
/// second with a zone; time hh:mm:ss.
library;

/// The result of a conversion: the value, or why there is none.
class Converted {
  const Converted(this.value, [this.note]);
  const Converted.none(String why) : value = null, note = why;

  /// A String, num or bool, or null.
  final Object? value;

  /// A loss or a refusal, for the conversion's list of issues.
  final String? note;
}

final _dtm = RegExp(
  r'^(\d{4})(\d{2})?(\d{2})?(\d{2})?(\d{2})?(\d{2})?(\.\d{1,4})?([+-]\d{4})?$',
);

/// [text] as a FHIR value of [type]. Text for a type with no conversion here
/// is returned unchanged.
Converted toFhirPrimitive(String text, String type) {
  switch (type) {
    case 'date':
      return _date(text);
    case 'dateTime':
      return _dateTime(text);
    case 'instant':
      return _instant(text);
    case 'time':
      return _time(text);
    case 'decimal':
      // FHIR R4 decimal's pattern (read 2026-12-24 from
      // StructureDefinition-decimal.json, 4.0.1): no NaN, no Infinity, which
      // num.tryParse would accept and JSON cannot carry.
      final t = text.trim();
      final n = _decimal.hasMatch(t) ? num.tryParse(t) : null;
      if (n == null) return Converted.none('"$text" is not a number');
      // A JSON number cannot keep trailing zeros ("0.50" is written 0.5).
      return Converted(
        n,
        t.contains('.') && t.endsWith('0')
            ? 'the trailing zeros of "$text" are not kept'
            : null,
      );
    case 'integer':
    case 'positiveInt':
    case 'unsignedInt':
      final n = int.tryParse(text.trim());
      if (n == null) return Converted.none('"$text" is not a whole number');
      if (type == 'positiveInt' && n < 1) {
        return Converted.none('$n is not positive');
      }
      if (type == 'unsignedInt' && n < 0) {
        return Converted.none('$n is negative');
      }
      return Converted(n);
    case 'boolean':
      final t = text.trim().toLowerCase();
      if (t == 'true') return const Converted(true);
      if (t == 'false') return const Converted(false);
      return Converted.none('"$text" is not true or false');
    default:
      return Converted(text);
  }
}

Converted _date(String text) {
  final m = _dtm.firstMatch(text.trim());
  if (m == null) return Converted.none('"$text" is not a version 2 date');
  final parts = [m[1], m[2], m[3]].whereType<String>().toList();
  final lost =
      m[4] != null ? 'the time of "$text" is dropped (FHIR date)' : null;
  return Converted(parts.join('-'), lost);
}

Converted _dateTime(String text) {
  final m = _dtm.firstMatch(text.trim());
  if (m == null) return Converted.none('"$text" is not a version 2 date/time');
  final date = [m[1], m[2], m[3]].whereType<String>().join('-');
  if (m[4] == null) return Converted(date);
  if (m[3] == null) return Converted.none('"$text" has an hour but no day');
  if (m[5] == null || m[8] == null) {
    // FHIR needs minutes and a zone once a time is given; the time is
    // dropped rather than a zone invented.
    return Converted(
      date,
      'the time of "$text" is dropped: FHIR dateTime needs '
      '${m[5] == null ? 'minutes' : 'a time zone'} with a time',
    );
  }
  return Converted('${date}T${_clock(m)}${_zone(m[8]!)}');
}

Converted _instant(String text) {
  final m = _dtm.firstMatch(text.trim());
  if (m == null || m[6] == null || m[8] == null) {
    return Converted.none(
      '"$text" is not a FHIR instant (it needs seconds and a time zone)',
    );
  }
  final date = '${m[1]}-${m[2]}-${m[3]}';
  return Converted('${date}T${_clock(m)}${_zone(m[8]!)}');
}

Converted _time(String text) {
  final t = RegExp(
    r'^(\d{2})(\d{2})?(\d{2})?(\.\d{1,4})?([+-]\d{4})?$',
  ).firstMatch(text.trim());
  if (t == null) return Converted.none('"$text" is not a version 2 time');
  return Converted(
    '${t[1]}:${t[2] ?? '00'}:${t[3] ?? '00'}${t[4] ?? ''}',
    t[5] != null ? 'the zone of "$text" is dropped (FHIR time has none)' : null,
  );
}

final RegExp _decimal = RegExp(
  r'^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$',
);

/// Seconds a version 2 time leaves out are zero-filled. FHIR R4 dateTime
/// (read 2026-12-24 from StructureDefinition-dateTime.json, 4.0.1):
/// "Seconds must be provided due to schema type constraints but may be
/// zero-filled and may be ignored." instant ("known at least to the
/// second", StructureDefinition-instant.json) has no such sentence, so
/// [_instant] refuses a time without seconds instead.
String _clock(RegExpMatch m) => '${m[4]}:${m[5]}:${m[6] ?? '00'}${m[7] ?? ''}';

String _zone(String z) =>
    z == '+0000' || z == '-0000'
        ? 'Z'
        : '${z.substring(0, 3)}:${z.substring(3)}';

/// A version 2 message as the interpreter reads it: segments, field
/// repetitions, components and subcomponents, each leaf unescaped.
///
/// The text is split by hl7v2_parser; this layer gives every element a
/// uniform tree, so a data type map can walk into a component the way a
/// segment map walks into a field (HL7 Version 2 to FHIR 1.0.0, Mapping
/// Guidelines: "CX.4" in a data type map is component 4 of the value being
/// mapped, and an HD inside a CX is read from its subcomponents).
library;

import 'package:hl7v2_parser/hl7v2_parser.dart';

/// One value: a field repetition, a component or a subcomponent.
class V2Value {
  new _(this.parts, this.depth);

  /// A value with no content.
  static final V2Value empty = V2Value._(const [''], 3);

  /// The value's own parts: components of a repetition, subcomponents of a
  /// component, or the single text of a subcomponent.
  final List<String> parts;

  /// 1 for a repetition, 2 for a component, 3 for a subcomponent.
  final int depth;

  /// Component (or subcomponent) [n], 1-based; empty when not sent.
  V2Value component(int n) {
    if (depth >= 3) return n == 1 ? this : empty;
    if (n < 1 || n > parts.length) return empty;
    return _children[n - 1];
  }

  // A repetition's parts are its components, each holding its
  // subcomponents joined by U+0002; a component's parts are its
  // subcomponents. The text is already unescaped per leaf.
  late final List<V2Value> _children = [
    for (final p in parts)
      if (depth == 1) V2Value._(p.split(_subSep), 2) else V2Value._([p], 3),
  ];

  static const String _subSep = '\u0002';

  /// Every leaf in order (subcomponents where a component has them).
  List<String> get leaves {
    if (depth >= 3) return [parts.single];
    return [for (final c in _children) ...c.leaves];
  }

  /// The first leaf's text, or null when it is empty or the null value.
  String? get text {
    final t = leaves.first;
    return t.isEmpty || t == '""' ? null : t;
  }

  /// Whether some leaf has text and the value is not the null value (HL7
  /// v2.5.1 Chapter 2, sections 2.5.3 and 2.9.3.2, read 2026-12-23).
  bool get isValued {
    final l = leaves;
    if (l.length == 1 && l.single == '""') return false;
    return l.any((s) => s.isNotEmpty && s != '""');
  }
}

/// One segment: its name and each field's repetitions.
class V2Segment {
  new(this.name, this.fields);

  final String name;

  /// Field n (1-based) is `fields[n - 1]`, a list of repetitions.
  final List<List<V2Value>> fields;

  /// The repetitions of field [n]; one empty repetition when not sent.
  List<V2Value> field(int n) {
    if (n < 1 || n > fields.length) return [V2Value.empty];
    final f = fields[n - 1];
    return f.isEmpty ? [V2Value.empty] : f;
  }
}

/// A parsed message.
class V2Message {
  new(this.text, this.segments);

  /// Parses ER7 text. Segment breaks may be CR, LF or CRLF.
  factory parse(String text) {
    final clean = text.startsWith('﻿') ? text.substring(1) : text;
    final normalised = clean
        .replaceAll('\r\n', '\r')
        .replaceAll('\n', '\r')
        .split('\r')
        .where((l) => l.trim().isNotEmpty)
        // A segment of its name alone ("RXA") is a segment with no fields;
        // hl7v2_parser 0.1.1 throws a RangeError on it, so it gets its field
        // separator first.
        .map((l) => l.length == 3 && !l.startsWith('MSH') ? '$l|' : l)
        .join('\r');
    final Message m;
    try {
      m = Message.parse(normalised);
    } on FormatException {
      rethrow;
    } on Hl7ParseException catch (e) {
      throw FormatException('The HL7 text could not be read: $e');
      // The parser signals some malformed text with Errors (RangeError on a
      // bare segment name); they are the text's fault, so they are caught.
      // ignore: avoid_catching_errors
    } on Error catch (e) {
      // Any other failure inside the parser is malformed text, the sender's
      // fault, not ours.
      throw FormatException('The HL7 text could not be read: $e');
    }
    final sep = m.separators;
    String leaf(String raw) => Hl7Escape.unescape(raw, sep);
    final segments = <V2Segment>[];
    for (final s in m.segments) {
      final fields = <List<V2Value>>[];
      for (var i = 0; i < s.fields.length; i++) {
        final f = s.fields[i];
        // MSH-1 and MSH-2 are the separators themselves and are not split.
        if (s.isMsh && i < 2) {
          fields.add([
            V2Value._([f.rawValue], 1),
          ]);
          continue;
        }
        fields.add([
          for (final r in f.rawValue.split(sep.repetition))
            V2Value._([
              for (final c in r.split(sep.component))
                c.split(sep.subComponent).map(leaf).join(V2Value._subSep),
            ], 1),
        ]);
      }
      segments.add(V2Segment(s.name, fields));
    }
    return V2Message(clean, segments);
  }

  /// The message text as received.
  final String text;
  final List<V2Segment> segments;
}

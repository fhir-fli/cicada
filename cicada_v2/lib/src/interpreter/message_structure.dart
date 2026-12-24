/// A message map's structure (its segments and groups) and the segments of a
/// message matched against it.
///
/// The structure is read from the message map itself: the Identifier column
/// gives the group path (`VXU_V04.ORDER.TIMING.TQ1`), the Syntax column the
/// segment and its brackets, and the rows whose Name says "begin" and "end"
/// (identifier starting with `/`) open and close a group (Message Spreadsheet
/// columns, read 2026-12-24 from inc_message_mapping.md at commit 873b331b).
library;

import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';

/// A segment or group of the message structure.
class StructNode {
  StructNode(this.name, {required this.isGroup, this.min = 0, this.max = 1});

  final String name;
  final bool isGroup;
  int min;

  /// -1 for unbounded.
  int max;

  /// The message map rows for this segment.
  final List<MessageMapRow> rows = [];
  final List<StructNode> children = [];

  bool get repeats => max != 1;

  /// The first segment a group can start with.
  String get firstSegment => isGroup ? children.first.firstSegment : name;

  /// Every segment name in this group, nested groups included.
  Iterable<String> get segmentNames sync* {
    if (!isGroup) {
      yield name;
      return;
    }
    for (final c in children) {
      yield* c.segmentNames;
    }
  }
}

/// Builds the structure of [map].
StructNode structureOf(MessageMap map) {
  final root = StructNode(map.name, isGroup: true, min: 1);
  final stack = [root];
  StructNode? last;
  String? lastId;
  for (final r in map.rows) {
    final name = r.name ?? '';
    if (r.identifier.startsWith('/')) {
      stack.removeLast();
      last = null;
      lastId = null;
      continue;
    }
    if (name.contains('begin')) {
      final g = StructNode(
        r.identifier.split('.').last,
        isGroup: true,
        min: int.tryParse(r.min ?? '') ?? 0,
        max: int.tryParse(r.max ?? '') ?? 1,
      );
      stack.last.children.add(g);
      stack.add(g);
      last = null;
      lastId = null;
      continue;
    }
    final segment = (r.syntax ?? '').replaceAll(RegExp(r'[\[\]{}\s]'), '');
    // Several rows map one segment to several targets; they share the
    // identifier and syntax.
    if (last != null && lastId == r.identifier && last.name == segment) {
      last.rows.add(r);
      continue;
    }
    final s = StructNode(
      segment,
      isGroup: false,
      min: int.tryParse(r.min ?? '') ?? 0,
      max: int.tryParse(r.max ?? '') ?? 1,
    )..rows.add(r);
    stack.last.children.add(s);
    last = s;
    lastId = r.identifier;
  }
  return root;
}

/// A segment or group occurrence in a message.
class Occurrence {
  Occurrence(this.node, this.parent, {this.segment});

  final StructNode node;
  final Occurrence? parent;

  /// Set for a segment occurrence.
  final V2Segment? segment;
  final List<Occurrence> children = [];

  /// Position in the message, for messages to the sender.
  int position = 0;
}

/// The outcome of matching a message against a structure.
class MatchResult {
  MatchResult(this.root, this.unmatched);

  final Occurrence root;

  /// Segments that fit nowhere in the structure, with their position.
  final List<(int, V2Segment)> unmatched;
}

/// Matches [segments] against [structure], in order, each segment taking
/// the first place the structure allows (the usual reading of an HL7 v2
/// abstract message syntax: optional and repeating parts are consumed
/// greedily, and a group starts at its first segment).
MatchResult matchStructure(StructNode structure, List<V2Segment> input) {
  var segments = input;
  final root = Occurrence(structure, null);
  final unmatched = <(int, V2Segment)>[];
  var pos = 0;

  bool fits(StructNode n, String seg) =>
      n.isGroup ? n.firstSegment == seg : n.name == seg;

  void fill(Occurrence occ) {
    for (final child in occ.node.children) {
      var count = 0;
      while (pos < segments.length &&
          (child.max < 0 || count < child.max) &&
          fits(child, segments[pos].name)) {
        if (child.isGroup) {
          final g = Occurrence(child, occ)..position = pos;
          occ.children.add(g);
          fill(g);
        } else {
          occ.children.add(
            Occurrence(child, occ, segment: segments[pos])..position = pos,
          );
          pos++;
        }
        count++;
      }
    }
  }

  // A segment the structure never names (a Z segment, or one this message
  // type does not carry) is set aside first, so it cannot end a group early.
  final known = structure.segmentNames.toSet();
  final kept = <V2Segment>[];
  final keptAt = <int>[];
  for (var i = 0; i < segments.length; i++) {
    if (known.contains(segments[i].name)) {
      kept.add(segments[i]);
      keptAt.add(i);
    } else {
      unmatched.add((i, segments[i]));
    }
  }
  segments = kept;
  fill(root);
  for (; pos < segments.length; pos++) {
    unmatched.add((keptAt[pos], segments[pos]));
  }
  unmatched.sort((a, b) => a.$1.compareTo(b.$1));
  return MatchResult(root, unmatched);
}

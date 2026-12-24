/// The FHIR content the interpreter builds, before it is written as JSON.
///
/// Element instances are kept apart by key, which is how the guide's [n]
/// notation reads (Mapping Guidelines, [n] Notation, read 2026-12-24 from
/// mapping_guidelines.md at commit 873b331b): writes with the same key reach
/// the same instance, writes with different keys reach different ones, and an
/// element with maximum cardinality 1 has only one instance whatever the key.
library;

import 'package:cicada_v2/src/interpreter/fhir_elements.dart';
import 'package:meta/meta.dart';

/// An object: a resource, a data type value or a backbone element.
class FNode {
  FNode(this.scope);

  /// Where this node's element names are looked up.
  final FhirScope scope;

  /// JSON property name to its instances, in the order first written.
  final Map<String, List<FEntry>> children = {};

  /// Whether anything at all was written under this node.
  bool get isEmpty => children.values.every((l) => l.every((e) => e.isEmpty));
}

/// One instance of an element.
class FEntry {
  FEntry(this.key);

  final Object key;

  /// An [FNode], a primitive (String, num, bool) or a [ResourceRef].
  Object? value;

  bool get isEmpty {
    final v = value;
    if (v == null) return true;
    if (v is FNode) return v.isEmpty;
    if (v is ResourceRef) return v.target.resolved.node.isEmpty;
    return false;
  }
}

/// A reference to a resource built in the same conversion, written as the
/// resource's fullUrl once ids are known.
@immutable
class ResourceRef {
  const ResourceRef(this.target);
  final FResource target;

  @override
  bool operator ==(Object other) =>
      other is ResourceRef && identical(other.target, target);

  @override
  int get hashCode => identityHashCode(target);

  /// The resource, as an issue names it.
  @override
  String toString() => '${target.type}/${target.id}';
}

/// A resource being built.
class FResource {
  FResource(this.type, this.id) : node = FNode(FhirScope.root(type));

  final String type;
  final String id;
  final FNode node;

  /// Set when this resource is left empty and references to it go to
  /// another instead (a PL[Location] level the message leaves out).
  FResource? standIn;

  /// This resource, or the one standing in for it.
  FResource get resolved {
    var r = this;
    for (var i = 0; i < 16 && r.standIn != null; i++) {
      r = r.standIn!;
    }
    return r;
  }

  String get fullUrl => 'urn:uuid:$id';
}

/// Finds or makes the instance of [name] under [parent] with [key]. An
/// element that does not repeat has one instance, so [key] is ignored.
FEntry entryFor(
  FNode parent,
  String name,
  Object key, {
  required bool repeats,
}) {
  final list = parent.children.putIfAbsent(name, () => []);
  if (!repeats) {
    if (list.isEmpty) list.add(FEntry(key));
    return list.first;
  }
  for (final e in list) {
    if (e.key == key) return e;
  }
  final e = FEntry(key);
  list.add(e);
  return e;
}

/// The JSON of [node], leaving out everything empty. [primitive] says, for a
/// leaf, whether its FHIR type is written as a JSON number or boolean (the
/// value already has the right Dart type).
Map<String, Object?> nodeToJson(FNode node) {
  final out = <String, Object?>{};
  for (final MapEntry(key: name, value: list) in node.children.entries) {
    final values = [
      for (final e in list)
        if (!e.isEmpty) _valueToJson(e.value),
    ];
    if (values.isEmpty) continue;
    final def = resolveElement(node.scope, name);
    out[name] = (def?.def.repeats ?? false) ? values : values.first;
  }
  return out;
}

Object? _valueToJson(Object? v) => switch (v) {
  final FNode n => nodeToJson(n),
  final ResourceRef r => r.target.resolved.fullUrl,
  _ => v,
};

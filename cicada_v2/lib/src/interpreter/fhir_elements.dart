/// What the interpreter needs to know about a FHIR R4 (4.0.1) element.
library;

import 'package:cicada_v2/src/generated/fhir_r4_elements.dart';

/// One element of a FHIR R4 StructureDefinition snapshot.
class FhirElementDef {
  const FhirElementDef(
    this.max,
    this.types, [
    this.contentReference,
  ]) : min = 0;

  /// A required element (min 1 or more).
  const FhirElementDef.required(
    this.max,
    this.types, [
    this.contentReference,
  ]) : min = 1;

  /// Minimum cardinality, 0 or 1 (no R4 element requires more than one).
  final int min;

  /// Maximum cardinality; -1 for `*`.
  final int max;

  /// The element's type codes (several for a choice element `value[x]`).
  final List<String> types;

  /// The element whose definition this one reuses (`Questionnaire.item`).
  final String? contentReference;

  bool get repeats => max != 1;
}

/// Where a path is being read: the FHIR type that owns the element names, and
/// the path prefix its elements are listed under (a backbone element's
/// children are listed under the resource's path, `Patient.contact.name`).
class FhirScope {
  const FhirScope(this.type, this.prefix);

  /// The scope at the root of a resource or data type.
  factory FhirScope.root(String type) => FhirScope(type, type);

  final String type;
  final String prefix;
}

/// The definition of [name] in [scope], and the element name to write in
/// JSON. A choice element is named by its type (`valueString` for
/// `value[x]` of type string), so [name] may carry the type as a suffix.
class ResolvedElement {
  const ResolvedElement(this.def, this.path, this.jsonName, this.type);

  final FhirElementDef def;

  /// The element's path in the definitions (`Observation.value[x]`).
  final String path;

  /// The JSON property name (`valueString`).
  final String jsonName;

  /// The single type this use of the element has, when it is known.
  final String? type;

  /// The scope its children are read in.
  FhirScope get childScope {
    final t = type;
    if (def.contentReference != null) {
      final ref = def.contentReference!;
      return FhirScope(ref.split('.').first, ref);
    }
    if (t == null || t == 'BackboneElement' || t == 'Element') {
      return FhirScope(path.split('.').first, path);
    }
    return FhirScope.root(t);
  }
}

/// Looks [name] up in [scope]. Returns null when 4.0.1 has no such element.
ResolvedElement? resolveElement(FhirScope scope, String name) {
  final direct = fhirR4Elements['${scope.prefix}.$name'];
  if (direct != null) {
    // An element defined by reference to another (contentReference, such as
    // Observation.component.referenceRange) is a BackboneElement.
    final type =
        direct.types.length == 1
            ? direct.types.single
            : direct.types.isEmpty && direct.contentReference != null
            ? 'BackboneElement'
            : null;
    return ResolvedElement(direct, '${scope.prefix}.$name', name, type);
  }
  // A choice element written with its type: valueString, onsetDateTime.
  for (var i = name.length - 1; i > 0; i--) {
    final c = name.codeUnitAt(i);
    if (c < 65 || c > 90) continue; // not an upper-case letter
    final base = name.substring(0, i);
    final def = fhirR4Elements['${scope.prefix}.$base[x]'];
    if (def == null) continue;
    final suffix = name.substring(i);
    for (final t in def.types) {
      if (t.toLowerCase() == suffix.toLowerCase()) {
        return ResolvedElement(def, '${scope.prefix}.$base[x]', name, t);
      }
    }
  }
  return null;
}

/// Whether [type] is a FHIR primitive type.
bool isPrimitive(String type) => fhirR4Primitives.contains(type);

/// Whether [type] is a FHIR resource type.
bool isResource(String type) => fhirR4Resources.contains(type);

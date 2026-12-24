/// The FHIR Attribute and Primary Target cells of HL7 Version 2 to FHIR
/// 1.0.0, parsed.
///
/// The notation is the guide's (read 2026-12-24 from the 1.0.0 page sources
/// mapping_guidelines.md, inc_segment_mapping.md and inc_datatype_mapping.md
/// at commit 873b331b): the Mapping Guidelines section headed [n] Notation
/// and the FHIR Attribute column of the segment and data type spreadsheets.
/// - `telecom[1]`, `line[1-3]`, `component[each]`: which instance;
/// - `[1].given`: a leading index names an instance of the attribute the data
///   type is used in;
/// - `performer.actor(Practitioner)`: the element references a resource of
///   that type, built by the row's data type map;
///   `location[1](Location.address)`: inside the referenced resource;
///   `partOf.reference(Location[2])`: a reference to that instance;
/// - `identifier[1].type.coding.code="PLAC"`: the value is assigned here;
/// - `$this`: the target itself; `$value`: the primitive value of the target.
/// Every cell in the VXU chain parses (test/fhir_path_test.dart reads all of
/// them); cells HL7 wrote with a typing slip are corrected in `cellErrata`.
library;

/// Which instance of a repeating element.
sealed class Index {
  const Index();
}

/// `[n]`: the instance named n.
class NumberedIndex extends Index {
  const NumberedIndex(this.n);
  final int n;
  @override
  String toString() => '[$n]';
}

/// `[n-m]`: each of the instances n through m.
class RangeIndex extends Index {
  const RangeIndex(this.from, this.to);
  final int from;
  final int to;
  @override
  String toString() => '[$from-$to]';
}

/// `[each]`: one instance for each repetition of the value being mapped.
class EachIndex extends Index {
  const EachIndex();
  @override
  String toString() => '[each]';
}

/// What a step references: `(Organization)`, `(Organization|Device)`,
/// `(Location[2])`, `(Location.address)`.
class RefTarget {
  const RefTarget(this.types, this.index, this.inner);

  /// The resource type, or the alternatives HL7 lists.
  final List<String> types;

  /// The instance of that resource, when named.
  final Index? index;

  /// The path inside the referenced resource; empty for the resource itself.
  final List<Step> inner;

  @override
  String toString() =>
      '(${types.join('|')}${index ?? ''}'
      '${inner.isEmpty ? '' : '.${inner.join('.')}'})';
}

/// One step of a path.
class Step {
  const Step(this.name, {this.slice, this.index, this.ref});

  /// Element name, or `$this` / `$value`.
  final String name;

  /// `extension[1]:group`: the slice named after a colon.
  final String? slice;
  final Index? index;
  final RefTarget? ref;

  @override
  String toString() =>
      '$name${slice == null ? '' : ':$slice'}${index ?? ''}${ref ?? ''}';
}

/// A parsed attribute cell.
class FhirPath {
  const FhirPath(this.prefix, this.steps, this.assigned);

  /// The leading `[n]` of a data type map row.
  final Index? prefix;
  final List<Step> steps;

  /// The value after `=`, unquoted.
  final String? assigned;

  @override
  String toString() =>
      '${prefix ?? ''}${prefix == null ? '' : '.'}${steps.join('.')}'
      '${assigned == null ? '' : '="$assigned"'}';
}

class FhirPathSyntaxError implements Exception {
  const FhirPathSyntaxError(this.text, this.message);
  final String text;
  final String message;
  @override
  String toString() => 'FhirPathSyntaxError: $message in "$text"';
}

/// Parses an attribute or primary target cell.
FhirPath parseFhirPath(String text) => _P(text.trim()).parse();

class _P {
  _P(this.s);
  final String s;
  int i = 0;

  Never _fail(String m) => throw FhirPathSyntaxError(s, '$m at $i');

  bool _at(String c) => i < s.length && s.startsWith(c, i);

  void _expect(String c) {
    if (!_at(c)) _fail('expected "$c"');
    i += c.length;
  }

  FhirPath parse() {
    Index? prefix;
    if (_at('[')) {
      prefix = _index();
      _expect('.');
    }
    final steps = _steps();
    String? assigned;
    if (_at('=')) {
      i++;
      _expect('"');
      final end = s.indexOf('"', i);
      if (end < 0) _fail('unterminated value');
      assigned = s.substring(i, end);
      i = end + 1;
    }
    if (i != s.length) _fail('unexpected text');
    return FhirPath(prefix, steps, assigned);
  }

  List<Step> _steps() {
    final steps = [_step()];
    while (_at('.')) {
      i++;
      steps.add(_step());
    }
    return steps;
  }

  static final _name = RegExp(r'[A-Za-z$][A-Za-z0-9_\-?]*');

  String _ident() {
    final m = _name.matchAsPrefix(s, i);
    if (m == null) _fail('expected a name');
    i = m.end;
    return m.group(0)!;
  }

  Step _step() {
    final name = _ident();
    String? slice;
    if (_at(':')) {
      i++;
      slice = _ident();
    }
    Index? index;
    if (_at('[')) index = _index();
    // `extension[1]:group` writes the slice after the index.
    if (slice == null && _at(':')) {
      i++;
      slice = _ident();
    }
    RefTarget? ref;
    if (_at('(')) {
      i++;
      final types = [_ident()];
      while (_at('|')) {
        i++;
        types.add(_ident());
      }
      Index? refIndex;
      if (_at('[')) refIndex = _index();
      var inner = const <Step>[];
      if (_at('.')) {
        i++;
        inner = _steps();
      }
      _expect(')');
      ref = RefTarget(types, refIndex, inner);
    }
    return Step(name, slice: slice, index: index, ref: ref);
  }

  Index _index() {
    _expect('[');
    final close = s.indexOf(']', i);
    if (close < 0) _fail('unterminated index');
    final body = s.substring(i, close).trim();
    i = close + 1;
    if (body == 'each') return const EachIndex();
    final range = RegExp(r'^(\d+)-(\d+)$').firstMatch(body);
    if (range != null) {
      return RangeIndex(int.parse(range[1]!), int.parse(range[2]!));
    }
    final n = int.tryParse(body);
    if (n == null) _fail('bad index "$body"');
    return NumberedIndex(n);
  }
}

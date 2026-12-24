/// The "Computable ANTLR" conditions of HL7 Version 2 to FHIR 1.0.0.
///
/// The grammar is the guide's (ANTLR Condition Syntax page) and the operator
/// list its Mapping Guidelines page gives (VALUED, NOT VALUED, EQUALS, IN,
/// LST.COUNT and LENGTH with GREATER THAN / LESS THAN / OR EQUALS, AND, OR,
/// NOT, parentheses). HL7's own maps also write a looser dialect. Each form
/// the parser accepts beyond the grammar is one of [dialectRules], named and
/// tested, and the forms no rule covers are corrected cell by cell in
/// `conditionErrata`. Nothing is guessed silently.
library;

import 'package:cicada_v2/src/maps/errata.dart';
import 'package:meta/meta.dart';

/// A reference to a version 2 element: `PID-3`, `PID-3.1`, `CX.4`, `HD-3`,
/// `ORC.1`, or (with [name] null) the element the map row itself maps from.
@immutable
class V2Ref {
  const V2Ref(this.name, this.path);

  /// Segment or data type name; null for the row's own element.
  final String? name;

  /// Field, component and subcomponent positions, 1-based.
  final List<int> path;

  @override
  bool operator ==(Object other) =>
      other is V2Ref &&
      other.name == name &&
      other.path.length == path.length &&
      Iterable<int>.generate(
        path.length,
      ).every((i) => other.path[i] == path[i]);

  @override
  int get hashCode => Object.hash(name, Object.hashAll(path));

  @override
  String toString() =>
      name == null
          ? '(self)${path.isEmpty ? '' : '.${path.join('.')}'}'
          : '$name${path.isEmpty ? '' : '-${path.join('.')}'}';
}

/// What a condition reads from a message.
abstract interface class ConditionContext {
  /// Each repetition of [ref], in order, as the text of its leaves
  /// (components, or subcomponents where a component has them) in order. A
  /// repetition sent empty is `['']`; one sent as the null value is `['""']`.
  List<List<String>> repetitions(V2Ref ref);

  /// Whether [value] is in the externally defined set at [url].
  bool inExternalSet(String url, String value);
}

/// A parsed condition. Evaluation reads:
/// - VALUED: some repetition is valued, meaning some leaf has text and the
///   repetition is not the null value. Source: HL7 v2.5.1 Chapter 2, read
///   2026-12-23 in hl7.eu's copy (www.hl7.eu/HL7v2x/v251/std251/ch02.html):
///   section 2.9.3.2 writes "not valued (not present or null)", and section
///   2.5.3 says the null value "is transmitted as two double quote marks".
///   So a composite whose first component is empty but a later one is sent
///   (`^2.16.840.1.113883.19^ISO`) is valued.
/// - EQUALS, IN, LENGTH: the first leaf of the first repetition, which for a
///   coded field is its code. Codes compare exactly. (Our reading: the guide's
///   cells compare codes, and none compares a composite as a whole.)
/// - LST.COUNT: the number of valued repetitions.
@immutable
sealed class Condition {
  const Condition();
  bool evaluate(ConditionContext c);
}

class And extends Condition {
  const And(this.parts);
  final List<Condition> parts;
  @override
  bool evaluate(ConditionContext c) => parts.every((p) => p.evaluate(c));
  @override
  bool operator ==(Object other) => other is And && _listEq(other.parts, parts);
  @override
  int get hashCode => Object.hash('and', Object.hashAll(parts));
  @override
  String toString() => '(${parts.join(' AND ')})';
}

class Or extends Condition {
  const Or(this.parts);
  final List<Condition> parts;
  @override
  bool evaluate(ConditionContext c) => parts.any((p) => p.evaluate(c));
  @override
  bool operator ==(Object other) => other is Or && _listEq(other.parts, parts);
  @override
  int get hashCode => Object.hash('or', Object.hashAll(parts));
  @override
  String toString() => '(${parts.join(' OR ')})';
}

class Not extends Condition {
  const Not(this.inner);
  final Condition inner;
  @override
  bool evaluate(ConditionContext c) => !inner.evaluate(c);
  @override
  bool operator ==(Object other) => other is Not && other.inner == inner;
  @override
  int get hashCode => Object.hash('not', inner);
  @override
  String toString() => 'NOT $inner';
}

class Valued extends Condition {
  const Valued(this.ref);
  final V2Ref ref;
  @override
  bool evaluate(ConditionContext c) => c.repetitions(ref).any(_valued);
  @override
  bool operator ==(Object other) => other is Valued && other.ref == ref;
  @override
  int get hashCode => Object.hash('valued', ref);
  @override
  String toString() => '$ref VALUED';
}

/// The right side of a comparison: a string constant or another element.
@immutable
sealed class Operand {
  const Operand();
  String? text(ConditionContext c);
}

class Constant extends Operand {
  const Constant(this.value);
  final String value;
  @override
  String text(ConditionContext c) => value;
  @override
  bool operator ==(Object other) => other is Constant && other.value == value;
  @override
  int get hashCode => value.hashCode;
  @override
  String toString() => '"$value"';
}

class RefOperand extends Operand {
  const RefOperand(this.ref);
  final V2Ref ref;
  @override
  String? text(ConditionContext c) => _first(c, ref);
  @override
  bool operator ==(Object other) => other is RefOperand && other.ref == ref;
  @override
  int get hashCode => ref.hashCode;
  @override
  String toString() => '$ref';
}

class Equals extends Condition {
  const Equals(this.ref, this.right);
  final V2Ref ref;
  final Operand right;
  @override
  bool evaluate(ConditionContext c) {
    final l = _first(c, ref);
    final r = right.text(c);
    return l != null && r != null && l == r;
  }

  @override
  bool operator ==(Object other) =>
      other is Equals && other.ref == ref && other.right == right;
  @override
  int get hashCode => Object.hash('eq', ref, right);
  @override
  String toString() => '$ref EQUALS $right';
}

class InList extends Condition {
  const InList(this.ref, this.values);
  final V2Ref ref;
  final List<String> values;
  @override
  bool evaluate(ConditionContext c) {
    final l = _first(c, ref);
    return l != null && values.contains(l);
  }

  @override
  bool operator ==(Object other) =>
      other is InList && other.ref == ref && _listEq(other.values, values);
  @override
  int get hashCode => Object.hash('in', ref, Object.hashAll(values));
  @override
  String toString() => '$ref IN (${values.map((v) => '"$v"').join(', ')})';
}

class InExternal extends Condition {
  const InExternal(this.ref, this.url);
  final V2Ref ref;
  final String url;
  @override
  bool evaluate(ConditionContext c) {
    final l = _first(c, ref);
    return l != null && c.inExternalSet(url, l);
  }

  @override
  bool operator ==(Object other) =>
      other is InExternal && other.ref == ref && other.url == url;
  @override
  int get hashCode => Object.hash('inx', ref, url);
  @override
  String toString() => '$ref IN $url';
}

enum Relation { eq, ne, gt, ge, lt, le }

enum Measure { count, length }

class Compare extends Condition {
  const Compare(this.measure, this.ref, this.relation, this.number);
  final Measure measure;
  final V2Ref ref;
  final Relation relation;
  final int number;
  @override
  bool evaluate(ConditionContext c) {
    final int v;
    switch (measure) {
      case Measure.count:
        v = c.repetitions(ref).where(_valued).length;
      case Measure.length:
        final t = _first(c, ref);
        if (t == null) return false;
        v = t.length;
    }
    return switch (relation) {
      Relation.eq => v == number,
      Relation.ne => v != number,
      Relation.gt => v > number,
      Relation.ge => v >= number,
      Relation.lt => v < number,
      Relation.le => v <= number,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is Compare &&
      other.measure == measure &&
      other.ref == ref &&
      other.relation == relation &&
      other.number == number;
  @override
  int get hashCode => Object.hash(measure, ref, relation, number);
  @override
  String toString() => '$ref ${measure.name} ${relation.name} $number';
}

bool _hasText(String s) => s.isNotEmpty && s != '""';

bool _valued(List<String> leaves) =>
    !(leaves.length == 1 && leaves.single == '""') && leaves.any(_hasText);

String? _first(ConditionContext c, V2Ref ref) {
  final reps = c.repetitions(ref);
  if (reps.isEmpty || reps.first.isEmpty) return null;
  final leaf = reps.first.first;
  return _hasText(leaf) ? leaf : null;
}

bool _listEq<T>(List<T> a, List<T> b) =>
    a.length == b.length &&
    Iterable<int>.generate(a.length).every((i) => a[i] == b[i]);

/// Forms the parser accepts beyond the guide's grammar, each seen in HL7's own
/// maps. Key: rule name; value: what it reads. [parseCondition] records which
/// rules a condition needed.
const Map<String, String> dialectRules = {
  'case': 'Keywords in any case (If, is valued).',
  'repeated-if': 'IF repeated after AND or OR is ignored ("X AND IF Y").',
  'is-equals':
      'IS, = and EQUAL TO mean EQUALS; IS NOT, != and NOT EQUAL TO mean '
      'NOT EQUALS.',
  'is-valued':
      'IS VALUED and EXISTS mean VALUED; IS NOT VALUED and DOES NOT '
      'EXIST mean NOT VALUED.',
  'is-in': 'IS IN and IS NOT IN mean IN and NOT IN.',
  'shared-test':
      'A bare element joined by AND or OR to an element followed by '
      'VALUED or NOT VALUED takes the same test ("PID-33 AND PID-34 VALUED").',
  'implicit-self':
      'A test with no element ("IF NOT VALUED") applies to the '
      "row's own element.",
  'count': 'COUNT means LST.COUNT; >, <, >=, <= and = are relations.',
  'dot-field': 'A segment field written with a dot ("ORC.1") is the field.',
  'external-set':
      'IN followed by a URL tests membership of that published set.',
};

/// The result of parsing one condition cell.
class ParsedCondition {
  const ParsedCondition(this.condition, this.dialect);
  final Condition condition;

  /// Names from [dialectRules] the cell needed.
  final Set<String> dialect;
}

class ConditionSyntaxError implements Exception {
  const ConditionSyntaxError(this.text, this.message);
  final String text;
  final String message;
  @override
  String toString() => 'ConditionSyntaxError: $message in "$text"';
}

/// Parses a Computable ANTLR cell exactly as written.
ParsedCondition parseCondition(String text) {
  final p = _Parser(text);
  final c = p.parse();
  return ParsedCondition(c, p.dialect);
}

enum _T { word, string, number, ref, lparen, rparen, comma, op, url, end }

class _Tok {
  const _Tok(this.kind, this.text, [this.ref]);
  final _T kind;
  final String text;
  final V2Ref? ref;
  @override
  String toString() => '$kind:$text';
}

final _refPattern = RegExp(
  r'^([A-Z][A-Z0-9]{1,2})(?:([-.])(\d+)((?:\.\d+)*))?(?![A-Za-z0-9])',
);
const _keywords = {
  'IF', 'AND', 'OR', 'NOT', 'VALUED', 'IS', 'IN', 'EQUALS', 'EQUAL', 'TO', //
  'GREATER', 'LESS', 'THAN', 'LENGTH', 'DOES', 'EXIST', 'EXISTS', 'COUNT',
  'LST.COUNT',
};

class _Parser {
  _Parser(this.text) : _toks = _lex(text);
  final String text;
  final List<_Tok> _toks;
  int _i = 0;
  final Set<String> dialect = {};

  static List<_Tok> _lex(String s) {
    final out = <_Tok>[];
    var i = 0;
    while (i < s.length) {
      final ch = s[i];
      if (ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r') {
        i++;
        continue;
      }
      if (ch == '"') {
        final end = s.indexOf('"', i + 1);
        if (end < 0) throw ConditionSyntaxError(s, 'unclosed string');
        out.add(_Tok(_T.string, s.substring(i + 1, end)));
        i = end + 1;
        continue;
      }
      if (ch == '(') {
        out.add(const _Tok(_T.lparen, '('));
        i++;
        continue;
      }
      if (ch == ')') {
        out.add(const _Tok(_T.rparen, ')'));
        i++;
        continue;
      }
      if (ch == ',') {
        out.add(const _Tok(_T.comma, ','));
        i++;
        continue;
      }
      final op = RegExp('^(>=|<=|!=|=|>|<)').firstMatch(s.substring(i));
      if (op != null) {
        out.add(_Tok(_T.op, op.group(0)!));
        i += op.group(0)!.length;
        continue;
      }
      final rest = s.substring(i);
      final url = RegExp(r'^https?://\S+').firstMatch(rest);
      if (url != null) {
        out.add(_Tok(_T.url, url.group(0)!));
        i += url.group(0)!.length;
        continue;
      }
      final num = RegExp(r'^\d+').firstMatch(rest);
      if (num != null) {
        out.add(_Tok(_T.number, num.group(0)!));
        i += num.group(0)!.length;
        continue;
      }
      final word = RegExp('^[A-Za-z][A-Za-z0-9.]*').firstMatch(rest);
      if (word != null) {
        final w = word.group(0)!;
        final upper = w.toUpperCase();
        if (_keywords.contains(upper)) {
          out.add(_Tok(_T.word, upper));
          i += w.length;
          continue;
        }
        final m = _refPattern.firstMatch(rest);
        if (m != null) {
          final path = <int>[
            if (m.group(3) != null) int.parse(m.group(3)!),
            ...?m
                .group(4)
                ?.split('.')
                .where((x) => x.isNotEmpty)
                .map(int.parse),
          ];
          out.add(_Tok(_T.ref, m.group(0)!, V2Ref(m.group(1), path)));
          i += m.group(0)!.length;
          continue;
        }
        throw ConditionSyntaxError(s, 'unknown word "$w"');
      }
      throw ConditionSyntaxError(s, 'unexpected "$ch"');
    }
    out.add(const _Tok(_T.end, ''));
    return out;
  }

  _Tok get _peek => _toks[_i];
  _Tok _ahead(int n) => _toks[(_i + n).clamp(0, _toks.length - 1)];
  bool _isWord(String w, [int n = 0]) =>
      _ahead(n).kind == _T.word && _ahead(n).text == w;

  void _expectWord(String w) {
    if (!_isWord(w)) _fail('expected $w');
    _i++;
  }

  Never _fail(String m) =>
      throw ConditionSyntaxError(text, '$m at token ${_i + 1} ($_peek)');

  Condition parse() {
    _noteCase();
    if (_isWord('IF')) _i++;
    final c = _chain();
    if (_peek.kind != _T.end) _fail('unexpected trailing input');
    return c;
  }

  void _noteCase() {
    final words = RegExp('[A-Za-z]+').allMatches(text).map((m) => m.group(0)!);
    if (words.any(
      (w) => _keywords.contains(w.toUpperCase()) && w != w.toUpperCase(),
    )) {
      dialect.add('case');
    }
  }

  void _skipRepeatedIf() {
    if (_isWord('IF')) {
      dialect.add('repeated-if');
      _i++;
    }
  }

  /// A chain of tests joined by AND and OR. The guide's grammar (ANTLR
  /// Condition Syntax page, tag 1.0.0, read 2026-12-23) puts both in one
  /// alternative, `expression BINARY_OPERATOR_2 expression` with
  /// BINARY_OPERATOR_2 'AND' | 'OR', so they bind equally, left to right:
  /// `A OR B AND C` is `(A OR B) AND C`. None of the 139 cells mixes them
  /// without brackets.
  Condition _chain() {
    final parts = <Condition?>[];
    final bare = <V2Ref?>[];
    final ops = <String>[];
    _joinPart(parts, bare, _unary);
    while (_isWord('AND') || _isWord('OR')) {
      ops.add(_peek.text.toUpperCase());
      _i++;
      _skipRepeatedIf();
      _joinPart(parts, bare, _unary);
    }
    final list = _shareTest(parts, bare);
    var acc = list.first;
    for (var k = 0; k < ops.length; k++) {
      final next = list[k + 1];
      if (ops[k] == 'AND') {
        acc = acc is And ? And([...acc.parts, next]) : And([acc, next]);
      } else {
        acc = acc is Or ? Or([...acc.parts, next]) : Or([acc, next]);
      }
    }
    return acc;
  }

  /// A bare element (no test after it) is held until the join ends, then given
  /// the test of the last part ('shared-test').
  void _joinPart(
    List<Condition?> parts,
    List<V2Ref?> bare,
    Condition Function() next,
  ) {
    if (_peek.kind == _T.ref && _endsOperand(1)) {
      bare.add(_peek.ref);
      parts.add(null);
      _i++;
      return;
    }
    bare.add(null);
    parts.add(next());
  }

  bool _endsOperand(int n) {
    final t = _ahead(n);
    return t.kind == _T.end ||
        t.kind == _T.rparen ||
        (t.kind == _T.word && (t.text == 'AND' || t.text == 'OR'));
  }

  List<Condition> _shareTest(List<Condition?> parts, List<V2Ref?> bare) {
    if (bare.any((b) => b != null)) {
      final last = parts.last;
      Condition Function(V2Ref)? share;
      if (last is Valued) share = Valued.new;
      if (last is Not && last.inner is Valued) {
        share = (r) => Not(Valued(r));
      }
      if (share == null) _fail('element with no test');
      dialect.add('shared-test');
      for (var k = 0; k < parts.length; k++) {
        if (bare[k] != null) parts[k] = share(bare[k]!);
      }
    }
    return parts.cast<Condition>();
  }

  Condition _unary() {
    if (_isWord('NOT')) {
      // NOT followed by a test word has no element: 'implicit-self'.
      if (_isWord('VALUED', 1) ||
          _isWord('IN', 1) ||
          _isWord('EQUAL', 1) ||
          _isWord('EQUALS', 1)) {
        dialect.add('implicit-self');
        return _test(const V2Ref(null, []));
      }
      // NOT is the grammar's `NOT expression` alternative, listed after
      // the AND/OR one, so it covers the whole chain that follows:
      // `NOT A AND B` is `NOT (A AND B)`.
      _i++;
      return Not(_chain());
    }
    if (_peek.kind == _T.lparen) {
      _i++;
      final c = _chain();
      if (_peek.kind != _T.rparen) _fail('expected )');
      _i++;
      return c;
    }
    if (_peek.kind == _T.ref) {
      final ref = _peek.ref!;
      if (ref.name != null &&
          ref.path.isNotEmpty &&
          _peek.text.contains('.') &&
          !_peek.text.contains('-') &&
          ref.name!.length == 3 &&
          _segmentNames.contains(ref.name)) {
        dialect.add('dot-field');
      }
      _i++;
      return _test(ref);
    }
    if (_isWord('VALUED') || _isWord('IN') || _isWord('IS')) {
      dialect.add('implicit-self');
      return _test(const V2Ref(null, []));
    }
    _fail('expected an element');
  }

  /// The test after an element.
  Condition _test(V2Ref ref) {
    // VALUED, IS VALUED, EXISTS
    if (_isWord('VALUED')) {
      _i++;
      return Valued(ref);
    }
    if (_isWord('EXISTS')) {
      dialect.add('is-valued');
      _i++;
      return Valued(ref);
    }
    if (_isWord('DOES') && _isWord('NOT', 1) && _isWord('EXIST', 2)) {
      dialect.add('is-valued');
      _i += 3;
      return Not(Valued(ref));
    }
    var negate = false;
    var sawIs = false;
    if (_isWord('IS')) {
      sawIs = true;
      _i++;
    }
    if (_isWord('NOT')) {
      negate = true;
      _i++;
    }
    if (_isWord('VALUED')) {
      if (sawIs) dialect.add('is-valued');
      _i++;
      return negate ? Not(Valued(ref)) : Valued(ref);
    }
    if (_isWord('IN')) {
      if (sawIs) dialect.add('is-in');
      _i++;
      final c = _inTarget(ref);
      return negate ? Not(c) : c;
    }
    // EQUAL is the grammar's operator (BINARY_OPERATOR_1) and EQUALS the
    // Mapping Guidelines page's; both are spec.
    if (_isWord('EQUALS') || _isWord('EQUAL')) {
      _i++;
      if (_isWord('TO')) {
        dialect.add('is-equals');
        _i++;
      }
      final c = Equals(ref, _operand());
      return negate ? Not(c) : c;
    }
    if (_peek.kind == _T.op && (_peek.text == '=' || _peek.text == '!=')) {
      dialect.add('is-equals');
      final ne = _peek.text == '!=';
      _i++;
      final c = Equals(ref, _operand());
      return (negate ^ ne) ? Not(c) : c;
    }
    if (sawIs) {
      // IS "X" / IS NOT "X"
      dialect.add('is-equals');
      final c = Equals(ref, _operand());
      return negate ? Not(c) : c;
    }
    if (negate) _fail('NOT with no test');
    if (_isWord('LST.COUNT') || _isWord('COUNT')) {
      if (_isWord('COUNT')) dialect.add('count');
      _i++;
      return Compare(Measure.count, ref, _relation(), _number());
    }
    if (_isWord('LENGTH')) {
      _i++;
      return Compare(Measure.length, ref, _relation(), _number());
    }
    _fail('expected a test after $ref');
  }

  Condition _inTarget(V2Ref ref) {
    if (_peek.kind == _T.url) {
      dialect.add('external-set');
      final u = _peek.text;
      _i++;
      return InExternal(ref, u);
    }
    if (_peek.kind != _T.lparen) _fail('expected ( after IN');
    _i++;
    final values = <String>[];
    while (true) {
      if (_peek.kind == _T.string || _peek.kind == _T.number) {
        values.add(_peek.text);
        _i++;
      } else {
        _fail('expected a value in the list');
      }
      if (_peek.kind == _T.comma) {
        _i++;
        continue;
      }
      if (_peek.kind == _T.rparen) {
        _i++;
        break;
      }
      _fail('expected , or )');
    }
    return InList(ref, values);
  }

  Operand _operand() {
    final t = _peek;
    if (t.kind == _T.string || t.kind == _T.number) {
      _i++;
      return Constant(t.text);
    }
    if (t.kind == _T.ref) {
      _i++;
      return RefOperand(t.ref!);
    }
    _fail('expected a value');
  }

  Relation _relation() {
    if (_peek.kind == _T.op) {
      dialect.add('count');
      final o = _peek.text;
      _i++;
      return switch (o) {
        '=' => Relation.eq,
        '!=' => Relation.ne,
        '>' => Relation.gt,
        '>=' => Relation.ge,
        '<' => Relation.lt,
        _ => Relation.le,
      };
    }
    if (_isWord('EQUALS')) {
      _i++;
      return Relation.eq;
    }
    if (_isWord('NOT') && _isWord('EQUALS', 1)) {
      _i += 2;
      return Relation.ne;
    }
    final greater = _isWord('GREATER');
    if (greater || _isWord('LESS')) {
      _i++;
      _expectWord('THAN');
      if (_isWord('OR') && _isWord('EQUALS', 1)) {
        _i += 2;
        return greater ? Relation.ge : Relation.le;
      }
      return greater ? Relation.gt : Relation.lt;
    }
    _fail('expected a relation');
  }

  int _number() {
    if (_peek.kind != _T.number) _fail('expected a number');
    return int.parse(_toks[_i++].text);
  }
}

/// Segment names, to tell a dotted segment field ("ORC.1") from a data type
/// component ("CWE.1"). Only names used in HL7's maps need to be here.
const _segmentNames = {
  'MSH', 'SFT', 'PID', 'PD1', 'NK1', 'PV1', 'PV2', 'OBX', 'PRT', 'NTE', //
  'ORC', 'RXA', 'RXR', 'OBR', 'TQ1', 'SPM', 'AL1', 'DG1', 'IN1', 'EVN',
};

/// Parses a cell from HL7's maps, applying `conditionErrata` first.
ParsedCondition parseMapCondition(String cell) =>
    parseCondition(conditionErrata[cell] ?? cell);

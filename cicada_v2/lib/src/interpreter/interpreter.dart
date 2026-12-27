/// Applies HL7 Version 2 to FHIR 1.0.0's maps to a version 2 message and
/// builds a FHIR R4 Bundle.
///
/// The maps are data (lib/src/generated/hl7_maps.dart); this file reads them
/// the way the guide describes (read 2026-12-24 from the 1.0.0 page sources
/// at commit 873b331b: mapping_guidelines.md, inc_message_mapping.md,
/// inc_segment_mapping.md, inc_datatype_mapping.md, inc_table_mapping.md and
/// implementation_considerations.md):
/// - Message map: each segment row names a Primary Target resource instance
///   and the Segment Map that fills it; References link instances. A repeat
///   of a segment or group yields a new instance of the resource it maps to.
/// - Segment and data type maps: every row is applied on its own when its
///   element is valued and its condition holds (no condition: always); sort
///   order 0 rows have no element and always apply.
/// - [n]: the same index reaches the same instance, a different index a
///   different one; each repetition of a field a new instance.
/// - Vocabulary: Translator Logic, per CWE triplet: the code and code system
///   pick the vocabulary rows, each matching row gives a coding.
/// Where the guide leaves a choice to the implementer, the choice is named:
/// the narrative conditions in narrative_options.dart, the /instructions/
/// in [instructionHandlers], and the issues this conversion reports.
library;

import 'dart:convert';
import 'dart:math';

import 'package:cicada_v2/src/cdc_observation_codes.dart';
import 'package:cicada_v2/src/conditions/condition.dart';
import 'package:cicada_v2/src/generated/fhir_r4_elements.dart';
import 'package:cicada_v2/src/generated/hl7_maps.dart';
import 'package:cicada_v2/src/interpreter/fhir_elements.dart';
import 'package:cicada_v2/src/interpreter/fhir_path.dart';
import 'package:cicada_v2/src/interpreter/fhir_tree.dart';
import 'package:cicada_v2/src/interpreter/message_structure.dart';
import 'package:cicada_v2/src/interpreter/narrative_options.dart';
import 'package:cicada_v2/src/interpreter/primitives.dart';
import 'package:cicada_v2/src/interpreter/v2_message.dart';
import 'package:cicada_v2/src/maps/hl7_map_model.dart';
import 'package:cicada_v2/src/table_0396.dart';

/// Something the conversion could not do as the maps say, or a choice it
/// made that loses information.
class ConversionIssue {
  const new(this.where, this.message, {this.error = false});

  /// The map and row, or the segment.
  final String where;
  final String message;

  /// The guide says to stop (NOT VALUED ERROR) or the message is unusable.
  final bool error;

  @override
  String toString() => '${error ? 'error' : 'note'}: $where: $message';
}

/// A converted message.
class ConversionResult {
  const new(this.bundle, this.issues);

  /// The FHIR R4 Bundle, as JSON.
  final Map<String, Object?> bundle;
  final List<ConversionIssue> issues;
}

/// The /instructions/ assignments the maps use and what cicada does for
/// each. An instruction not listed is reported and nothing is written.
const Map<String, String> instructionHandlers = {
  '/must convert v2 date time format to FHIR date time format before '
          'populating according to FHIR date/time format '
          'https://build.fhir.org/datatypes.html#dateTime /':
      'convert: the value, converted to the FHIR type (primitives.dart)',
  '/time of transformation/': 'now: the time of the conversion',
  '/uri of the policy governing transformation of the v2 to FHIR/':
      'skip: cicada has no policy document for its conversion; not written',
  '/timestamp of tranformation/': 'now: the time of the conversion',
  '/v2.txt or v2.xml into base 64/': 'message: the message text, base64',
  '/to be determined by the implementer/':
      'skip: MSH[Bundle] Bundle.identifier.system for MSH-10; cicada has no '
      'namespace for message control IDs, so only the value is written',
  '/concatenate according to XPN.11/':
      'name: the name parts in the order XPN.11 names (HL7 table 0444); G '
      'when XPN.11 is empty, a local default',
  '/the organization owning or device performing the transformation by the '
          'mapping tool/':
      'device: a Device named cicada_v2, the converter',
  '/a relationship type that represents "mother" should be populated with '
          '"MTH" as default if no further context is known, or either of '
          '"AOPTM", "GESTM", "NMTH", "NMTHF", "STPMTH" if the context is '
          'known.':
      'MTH: the default the text names',
  // PV1[Encounter] PV1-37, on `hospitalization.destination(Location)` with
  // DLD[Location-Discharge]: the text describes the reference the path
  // already makes to the Location the data type map builds.
  '/Encounter.hospitalization.destination.reference=Location[n].id/':
      'map: the row is applied as if it had no assignment; the reference '
      'is the one its path makes',
};

/// Fields never converted. OpenEvidence 2026-12-24 (N15, N39): the Social
/// Security number (PID-19, NK1-37) may be left out; a forecaster needs
/// none, and cicada keeps no more personal data than the forecast uses.
const Set<String> _notConverted = {'PID-19', 'NK1-37'};

/// Where cicada's own code systems for local version 2 codes live: one per
/// sending facility and local system ([_Run._localSystem]).
const String localCodeSystemBase =
    'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/v2-local';

/// HL7 table 0189 Ethnic Group codes, which the CDC guide used before
/// release 1.5 (its change log: "Removed reference to HL70189 code table
/// and associated ethnicity codes (H,N,U)", read 2026-12-24 in the guide's
/// text), and the CDC race and ethnicity code each names. OpenEvidence
/// 2026-12-24 (A3): yes, with the extension's required text for H and N;
/// U (unknown) has no code US Core 3.0.0's ethnicity binding allows and
/// stays text only.
const Map<String, (String, String)> hl70189ToCdcrec = {
  'H': ('2135-2', 'Hispanic or Latino'),
  'N': ('2186-5', 'Not Hispanic or Latino'),
};

/// For a choice element a row names without its type, the FHIR types a
/// version 2 data type can become, in order of preference. A local rule:
/// each is the type the guide's own data type maps convert that data type to
/// (DTM[dateTime], NM[Quantity], CWE[CodeableConcept], XAD[Address], ...).
const Map<String, List<String>> choiceTypeFor = {
  'DTM': ['dateTime', 'instant', 'date'],
  'TS': ['dateTime', 'instant', 'date'],
  'DT': ['date', 'dateTime'],
  'TM': ['time'],
  'NM': ['decimal', 'integer', 'Quantity'],
  'SN': ['Quantity', 'Range', 'Ratio', 'string'],
  'ST': ['string'],
  'TX': ['string'],
  'FT': ['string'],
  'ID': ['code', 'string'],
  'IS': ['code', 'string'],
  'CWE': ['CodeableConcept', 'Coding'],
  'CNE': ['CodeableConcept', 'Coding'],
  'CE': ['CodeableConcept', 'Coding'],
  'XAD': ['Address'],
  'XPN': ['HumanName'],
  'XTN': ['ContactPoint'],
  'CX': ['Identifier'],
  'EI': ['Identifier'],
  'DR': ['Period'],
  'ED': ['Attachment'],
  'RP': ['Attachment'],
};

/// Converts version 2 messages with HL7's maps.
class V2ToFhir {
  new({
    DateTime Function()? clock,
    String Function()? newId,
    this.sftIsOriginalSource = true,
    this.assigningAuthoritySystems = const {},
    this.localCodingSystems = const {},
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? _uuid;

  final DateTime Function() _clock;
  final String Function() _newId;

  /// Whether the message's SFT names the software of the system the record
  /// came from (true), or of a registry or interface engine passing it on
  /// (false). OpenEvidence 2026-12-24 (N2, N3): true as the default, "but
  /// make it a per-sender setting. When a registry or interface engine
  /// sends the message, SFT may name that software and not the original
  /// record system."
  final bool sftIsOriginalSource;

  /// Assigning authority names (HD.1 namespace IDs) this sender uses for an
  /// identifier system, with that system's URI: {'NPI':
  /// 'http://hl7.org/fhir/sid/us-npi'}. OpenEvidence 2026-12-24 (N55, N56):
  /// "The common US identifier URIs (SSN, NPI) are few enough to list in
  /// configuration"; N69-N73 apply when "the authority is known, such as
  /// NPI". CDC's guide leaves table 0363 to each registry, so no name is
  /// known by default beyond table 0396's.
  final Map<String, String> assigningAuthoritySystems;

  /// Local coding-system names (HL7 Table 0396 "99zzz") this sender uses for
  /// a code system that has a known FHIR system, with that system's URI:
  /// {'99CDSI': 'http://fhirfli.dev/fhir/ig/cicada/CodeSystem/cdsi-observation-codes'}.
  /// The same per-sender configuration as [assigningAuthoritySystems]
  /// (OpenEvidence 2026-12-24, N55: "few enough to list in configuration").
  /// A local name not listed keeps a system scoped to the sender (A2).
  final Map<String, String> localCodingSystems;

  /// Converts [text], whose message structure must have a message map
  /// (VXU_V04 today).
  ConversionResult convert(String text) =>
      _Run(this, V2Message.parse(text)).run();
}

final Random _random = Random.secure();

String _uuid() {
  final b = List<int>.generate(16, (_) => _random.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int from, int to) =>
      [for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0')]
          .join();
  return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
}

/// Where a write lands: an object, or one instance of an element.
sealed class _Target;

class _NodeTarget extends _Target {
  new(this.node, {this.resource});
  final FNode node;

  /// Set when the node is a resource's root.
  final FResource? resource;

  /// Instances of this resource that a data type map numbers with a leading
  /// [n] (PL[Location] builds up to six Locations); 1 is [resource].
  Map<int, FResource>? family;
}

class _SlotTarget extends _Target {
  new(this.parent, this.element, this.entry);
  final FNode parent;
  final ResolvedElement element;
  final FEntry entry;
}

/// Which instance an unindexed or indexed step reaches.
class _Keys {
  const new(this.app, this.rep, [this.each, this.occurrence = 1]);

  /// One application of one map.
  final int app;

  /// The field repetition being mapped (1-based).
  final int rep;

  /// The `[each]` instance, when the row has one.
  final int? each;

  /// How many rows of this application wrote the same path before this
  /// one, plus 1. See [_Run._bumpStep].
  final int occurrence;

  /// An unindexed step reaches instance 1: HL7 writes `extension.url` and
  /// `extension[1].valueCode` for one extension (ORC[ServiceRequest] ORC-1),
  /// `identifier[1].value` and `identifier.extension[1].url` for one
  /// identifier (XCN[PractitionerRole]).
  Object key(Index? index, {bool bumped = false}) {
    final base = switch (index) {
      NumberedIndex(:final n) => (app, 'n', n, rep),
      // One instance per [each] position, shared by every row and every
      // repetition (OBX-3's one code and OBX-5's second value meet in
      // component 2).
      EachIndex() => (app, 'each', each ?? rep),
      _ => (app, 'n', 1, rep),
    };
    return bumped && occurrence > 1 ? (base, occurrence) : base;
  }
}

class _Run {
  new(this.owner, this.message);

  final V2ToFhir owner;
  final V2Message message;
  final List<ConversionIssue> issues = [];
  final List<FResource> resources = [];

  /// ContactPoints whose XTN.3 was CP, given use mobile at the end unless
  /// XTN.2 set a use (_cellularPhone).
  final List<FNode> _cellular = [];

  /// ContactPoints whose use came from the message's own XTN.2.
  final Set<FNode> _explicitUse = Set.identity();
  late final FResource bundle = FResource('Bundle', owner._newId());

  /// Resource instances named by the message map, per occurrence scope.
  final Map<Occurrence, Map<String, FResource>> _instances = {};

  /// Resources made by a reference step, so a second row reaches the same.
  final Map<Object, FResource> _referenced = {};

  int _apps = 0;

  /// The segment being mapped; set before any row of it is applied.
  late V2Segment _segment;

  /// The version 2 data type of the row being applied.
  String? _rowV2Type;

  /// The segment map row's identifier (OBX-3) while it is applied.
  String? _field;

  /// The instances a data type map with leading [n] is building, while it
  /// is applied.
  Map<int, FResource>? _family;

  /// The resource a map building another resource was applied to.
  FResource? _outer;
  FResource? _converter;

  void note(String where, String message, {bool error = false}) =>
      issues.add(ConversionIssue(where, message, error: error));

  ConversionResult run() {
    final msh = message.segments.isEmpty ? null : message.segments.first;
    if (msh == null || msh.name != 'MSH') {
      note('message', 'the message does not start with MSH', error: true);
      return ConversionResult(const {}, issues);
    }
    final type = msh.field(9).first;
    var structure = type.component(3).text;
    if (structure == null) {
      // Implementation Considerations, Message Structures in Older Versions:
      // derive it from the message code and trigger event.
      final code = type.component(1).text;
      final event = type.component(2).text;
      if (code != null && event != null) structure = '${code}_$event';
    }
    final map = hl7MessageMaps[structure];
    if (map == null) {
      note('MSH-9', 'no message map for "$structure"', error: true);
      return ConversionResult(const {}, issues);
    }
    final matched = matchStructure(structureOf(map), message.segments);
    for (final (pos, seg) in matched.unmatched) {
      note(
        'segment ${pos + 1} (${seg.name})',
        'not in the $structure structure at this place; not mapped',
      );
    }
    _walk(matched.root, map.name);
    return ConversionResult(_bundleJson(), issues);
  }

  void _walk(Occurrence occ, String mapName) {
    if (occ.segment != null) _applyMessageRows(occ, mapName);
    for (final c in occ.children) {
      _walk(c, mapName);
    }
  }

  // ---------------------------------------------------------------- message

  void _applyMessageRows(Occurrence occ, String mapName) {
    final seg = occ.segment!;
    _segment = seg;
    final app = ++_apps;
    for (final row in occ.node.rows) {
      if (row.primaryTarget == null) continue;
      final where = '$mapName ${row.identifier} -> ${row.primaryTarget}';
      // PRT-2 delete or unlink. OpenEvidence 2026-12-24 (N42, N46, N48):
      // "When PRT-2 means delete or unlink, the relationship must be
      // suppressed." PRT-2 is HL7 table 0287 (v2.8 chapter 7, 7.4.4.2:
      // "Refer to HL7 Table 0287 - Problem/goal action code", read
      // 2026-12-24 at hl7.eu): DE DELETE, UN UNLINK (CodeSystem v2-0287,
      // hl7.terminology 7.5.0). HL7's PRT maps test table 0206's D Delete.
      final prt2 = seg.name == 'PRT'
          ? seg.field(2).first.component(1).text
          : null;
      if (const {'D', 'DE', 'UN'}.contains(prt2)) {
        note(where, 'PRT-2 $prt2: the participation is withdrawn; not written');
        continue;
      }
      final ctx = _Ctx(this, seg, null, null, occurrence: occ);
      _rowV2Type = null;
      if (!_holds(row.condition, ctx, where, (
        'message',
        mapName,
        row.identifier,
        row.primaryTarget!,
      ))) {
        continue;
      }
      final FhirPath target;
      try {
        target = parseFhirPath(row.primaryTarget!);
      } on FhirPathSyntaxError catch (e) {
        note(where, '$e');
        continue;
      }
      final first = target.steps.first;
      final res = _instance(occ, first.name, first.index, create: true)!;
      final rest = target.steps.sublist(1);
      final keys = _Keys(app, 1);
      _Target place = _NodeTarget(res.node, resource: res);
      if (rest.isNotEmpty) {
        final t = _navigate(place, rest, keys, where);
        if (t == null) continue;
        place = t;
        if (target.assigned != null) {
          _writeText(place, target.assigned!, where);
        }
      }
      final segMap = row.segmentMap;
      if (segMap != null) {
        final m = _fieldMap(hl7SegmentMaps, segMap);
        if (m == null) {
          note(where, 'no segment map $segMap');
        } else {
          _applySegmentMap(m, place, seg);
          if (m.name == 'RXA[Immunization]' && place is _NodeTarget) {
            _cdcRxa(occ, seg, place.node, where);
          }
        }
      }
      if (row.references != null) {
        final built = place is _NodeTarget ? place.resource : null;
        _applyReferences(occ, row, [res, ?built], keys, where);
      }
    }
  }

  /// The resource named `Type[n]` in [occ]'s scope, looked up from the
  /// innermost occurrence outward; made in the innermost scope when absent.
  FResource? _instance(
    Occurrence occ,
    String type,
    Index? index, {
    required bool create,
  }) {
    if (type == 'Bundle') return bundle;
    final n = index is NumberedIndex ? index.n : 1;
    final name = '$type[$n]';
    for (Occurrence? o = occ; o != null; o = o.parent) {
      final found = _instances[o]?[name];
      if (found != null) return found;
    }
    if (!create) return null;
    // A repeating segment yields a new instance per repeat; otherwise the
    // instance belongs to the group occurrence holding the segment.
    final scope = occ.segment != null && !occ.node.repeats ? occ.parent! : occ;
    final r = FResource(type, owner._newId());
    resources.add(r);
    (_instances[scope] ??= {})[name] = r;
    return r;
  }

  void _applyReferences(
    Occurrence occ,
    MessageMapRow row,
    List<FResource> own,
    _Keys keys,
    String where,
  ) {
    final parts = row.references!
        .split(RegExp(r'[;\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty);
    final written = <String, int>{};
    _rowV2Type = null;
    for (final part in parts) {
      final eq = part.indexOf('=');
      if (eq < 0) {
        note(where, 'References item "$part" has no "="');
        continue;
      }
      final FhirPath lhs;
      try {
        lhs = parseFhirPath(part.substring(0, eq));
      } on FhirPathSyntaxError catch (e) {
        note(where, 'References item "$part": $e');
        continue;
      }
      final from = _namedOrOwn(occ, lhs.steps.first, own);
      if (from == null) {
        note(where, 'References item "$part": no ${lhs.steps.first}');
        continue;
      }
      final rhs = part.substring(eq + 1).trim();
      final seen = written.update(
        part.substring(0, eq).trim(),
        (n) => n + 1,
        ifAbsent: () => 1,
      );
      final place = _navigate(
        _NodeTarget(from.node, resource: from),
        lhs.steps.sublist(1),
        _Keys(keys.app, keys.rep, null, seen),
        where,
      );
      if (place == null) continue;
      if (rhs.startsWith('"')) {
        _writeText(place, rhs.substring(1, rhs.length - 1), where);
        continue;
      }
      final m = RegExp(r'^([A-Za-z]+)(\[(\d+)\])?\.id$').firstMatch(rhs);
      if (m == null) {
        note(where, 'References item "$part": target not understood');
        continue;
      }
      final to = _namedOrOwn(
        occ,
        Step(
          m[1]!,
          index: m[3] == null ? null : NumberedIndex(int.parse(m[3]!)),
        ),
        own,
      );
      if (to == null) {
        note(where, 'References item "$part": no ${m[1]}${m[2] ?? ''} here');
        continue;
      }
      _put(place, ResourceRef(to), where);
    }
  }

  /// The CDC guide's rules for one RXA, applied after RXA[Immunization]:
  /// [_cdcUnknownAmount], [_cdcInformationSource], [_cdcPartialDose],
  /// [_cdcVaccineCodeSystem] and [_orderStatus].
  void _cdcRxa(Occurrence occ, V2Segment seg, FNode imm, String where) {
    _cdcUnknownAmount(seg, imm);
    _cdcInformationSource(seg, imm, where);
    _cdcPartialDose(seg, imm);
    _cdcVaccineCodeSystem(seg, where);
    _orderStatus(occ, seg, where);
  }

  /// RXA-9, which HL7's map leaves to implementation guides ("In the US,
  /// the CDC Immunization Implementation Guide would map this to
  /// Immunizaiton.reportOrigin", the RXA[Immunization] comment, read
  /// 2026-12-24 at commit 873b331b). The CDC guide (release 1.5, RXA-9 and
  /// table NIP001, read 2026-12-24) puts the information source in the
  /// first repetition: 00 a dose the reporting organization gave, 01 to 08
  /// historical records. OpenEvidence 2026-12-24 (A1, oe_answers/
  /// v2-mapping-2026-12-24.md): 00 gives primarySource true; 01 to 08 give
  /// primarySource false and the code as reportOrigin, coded in NIP001's
  /// PHIN VADS system (table_0396.dart); an empty RXA-9 leaves primarySource
  /// absent. R4 Immunization.reportOrigin "Should not be populated if
  /// primarySource = True" (its comment, 4.0.1 package, read 2026-12-24).
  void _cdcInformationSource(V2Segment seg, FNode imm, String where) {
    final first = seg.field(9).firstOrNull;
    final code = first?.component(1).text;
    final system = first?.component(3).text;
    if (code == null || (system != null && system != 'NIP001')) return;
    final n = int.tryParse(code);
    if (n == null || n < 0 || n > 8 || code.length != 2) {
      note(where, 'RXA-9 "$code" is not an NIP001 information source');
      return;
    }
    entryFor(imm, 'primarySource', 0, repeats: false).value = n == 0;
    if (n == 0) return;
    final origin = FNode(FhirScope.root('CodeableConcept'));
    entryFor(imm, 'reportOrigin', 0, repeats: false).value = origin;
    final coding = FNode(FhirScope.root('Coding'));
    entryFor(origin, 'coding', 0, repeats: true).value = coding;
    entryFor(coding, 'system', 0, repeats: false).value = systemForCodingSystem(
      'NIP001',
    );
    entryFor(coding, 'code', 0, repeats: false).value = code;
    final display = first?.component(2).text;
    if (display != null) {
      entryFor(coding, 'display', 0, repeats: false).value = display;
    }
  }

  /// RXA-6 999: the CDC guide (release 1.5, RXA-6, read 2026-12-24): "When
  /// the administered amount is unknown, this field should record the
  /// value 999". OpenEvidence 2026-12-24 (A2): no doseQuantity, its RXA-7
  /// unit included, since 999 is not an amount.
  void _cdcUnknownAmount(V2Segment seg, FNode imm) {
    if (seg.field(6).firstOrNull?.text != '999') return;
    imm.children.remove('doseQuantity');
  }

  /// RXA-20 PA, partially administered. HL7's CompletionStatus map gives
  /// "completed" and nothing more. OpenEvidence 2026-12-24 (A2): "The true
  /// partial-dose signal is RXA-20 PA: status completed with isSubpotent =
  /// true". The reason is R4's immunization-subpotent-reason "partial", "The
  /// full volume of the dose was not administered to the patient" (4.0.1
  /// package, read 2026-12-24). Whether such a dose counts (rotavirus, live
  /// attenuated influenza) is the forecaster's decision, not the
  /// conversion's.
  void _cdcPartialDose(V2Segment seg, FNode imm) {
    if (seg.field(20).firstOrNull?.text != 'PA') return;
    entryFor(imm, 'isSubpotent', 0, repeats: false).value = true;
    final reason = FNode(FhirScope.root('CodeableConcept'));
    entryFor(imm, 'subpotentReason', 'cdc-pa', repeats: true).value = reason;
    final coding = FNode(FhirScope.root('Coding'));
    entryFor(reason, 'coding', 0, repeats: true).value = coding;
    entryFor(coding, 'system', 0, repeats: false).value =
        'http://terminology.hl7.org/CodeSystem/immunization-subpotent-reason';
    entryFor(coding, 'code', 0, repeats: false).value = 'partial';
    entryFor(coding, 'display', 0, repeats: false).value = 'Partial Dose';
  }

  /// RXA-5, the vaccine. OpenEvidence 2026-12-24 (A8): "An RXA-5 vaccine
  /// code with no system should raise an error for review, not be guessed
  /// or dropped." The code is still kept as text by [_coded].
  void _cdcVaccineCodeSystem(V2Segment seg, String where) {
    final v = seg.field(5).firstOrNull;
    if (v == null) return;
    for (final (c, s) in const [(1, 3), (4, 6)]) {
      final code = v.component(c).text;
      if (code != null && v.component(s).text == null) {
        note(
          where,
          'RXA-5 vaccine code "$code" has no coding system',
          error: true,
        );
      }
    }
  }

  /// ServiceRequest.status, which R4 requires and HL7's OrderControlCode
  /// map leaves empty for ORC-1 RE, the code every CDC VXU sends.
  /// OpenEvidence 2026-12-24 (A6): from the ORDER's RXA-20, CP and PA give
  /// completed, RE and NA give unknown ("revoked only if the sender says
  /// the order was cancelled", which RXA-20 does not say). An empty RXA-20
  /// is completed, as HL7's RXA[Immunization] map reads it for the
  /// Immunization. A status the ORC map wrote is kept.
  void _orderStatus(Occurrence occ, V2Segment rxa, String where) {
    final order = _instance(occ, 'ServiceRequest', null, create: false);
    if (order == null || order.node.isEmpty) return;
    final status = entryFor(order.node, 'status', 0, repeats: false);
    if (status.value != null) return;
    final rxa20 = rxa.field(20).firstOrNull?.text;
    status.value = switch (rxa20) {
      null || 'CP' || 'PA' => 'completed',
      _ => 'unknown',
    };
    note(
      where,
      'ServiceRequest.status ${status.value}, from RXA-20 '
      '${rxa20 ?? '(empty)'}',
    );
  }

  /// `Type[n]` names an instance; a bare `Type` is a resource the row's
  /// primary target names or builds when it has that type (SFT's target
  /// `Provenance[1].entity.what(Device)` and its References item
  /// `...what.reference=Device.id`), and otherwise instance 1 (HL7 writes
  /// both).
  FResource? _namedOrOwn(Occurrence occ, Step step, List<FResource> own) {
    if (step.index == null) {
      for (final r in own) {
        if (r.type == step.name) return r;
      }
    }
    return _instance(occ, step.name, step.index, create: false);
  }

  // ---------------------------------------------------------------- segment

  void _applySegmentMap(FieldMap map, _Target into, V2Segment seg) {
    final target = _fromParent(map, into);
    final app = ++_apps;
    // [each]: one instance per repetition of the field that repeats most
    // among the rows using it (OBX-5 in OBX[Observation-Component]).
    var eachCount = 1;
    for (final r in map.rows) {
      if (r.attribute?.contains('[each]') ?? false) {
        final f = _fieldNumber(r.identifier);
        if (f != null) eachCount = max(eachCount, seg.field(f).length);
      }
    }
    final written = <String, int>{};
    for (final row in map.rows) {
      final where =
          '${map.name} ${row.identifier ?? '(sort ${row.sortOrder})'}';
      if (_notConverted.contains(row.identifier)) {
        final f = _fieldNumber(row.identifier);
        if (f != null && seg.field(f).any((r) => r.isValued)) {
          note(
            where,
            '${row.identifier}, a Social Security number, is not '
            'converted',
          );
        }
        continue;
      }
      final attribute = row.attribute;
      final field = _fieldNumber(row.identifier);
      final absentOk = _testsOwnAbsence(row.condition, row.identifier);
      var reps = field == null
          ? <V2Value?>[null]
          : _componentsOf(seg.field(field), row.identifier!);
      if (absentOk && reps.every((x) => x == null || !x.isValued)) {
        reps = [null];
      }
      for (var r = 0; r < reps.length; r++) {
        final v = reps[r];
        if (v != null && !v.isValued) continue;
        // An identifier typed SS (HL7 table 0203 "Social Security number")
        // in any CX field: not converted, as PID-19 is not (_notConverted).
        if (row.v2Type == 'CX' && v?.component(5).text == 'SS') {
          if (written['ssn ${row.identifier} $r'] == null) {
            written['ssn ${row.identifier} $r'] = 1;
            note(
              where,
              'an identifier typed SS, a Social Security number, '
              'is not converted',
            );
          }
          continue;
        }
        final ctx = _Ctx(this, seg, v, row.v2Type);
        if (!_holds(
          row.condition,
          ctx,
          where,
          ('segment', map.name, row.identifier ?? '', attribute ?? ''),
          value: v,
          target: target,
        )) {
          continue;
        }
        if (attribute == null) continue;
        final FhirPath path;
        try {
          path = parseFhirPath(attribute);
        } on FhirPathSyntaxError catch (e) {
          note(where, '$e');
          continue;
        }
        _rowV2Type = row.v2Type;
        _field = row.identifier;
        final hasEach = path.steps.any((s) => s.index is EachIndex);
        int seen(int? e) => written.update(
          '${attribute.trim()}|$r|$e',
          (n) => n + 1,
          ifAbsent: () => 1,
        );
        if (!hasEach) {
          final keys = _Keys(app, r + 1, null, seen(null));
          _applyRow(row, target, path, v, ctx, keys, where);
          continue;
        }
        for (var e = 1; e <= eachCount; e++) {
          if (reps.length == eachCount && e != r + 1) continue;
          final keys = _Keys(app, r + 1, e, seen(e));
          _applyRow(row, target, path, v, ctx, keys, where);
        }
      }
    }
  }

  /// Whether a row's condition holds when its own element is not valued:
  /// HD[MessageHeader.source-endpoint] HD.3 `IF NOT VALUED OR NOT IN (...)`
  /// writes a data-absent-reason exactly when HD.3 is empty, and MSH-24
  /// `IF MSH-24 NOT VALUED AND MSH-3 NOT VALUED` likewise. Such a row is
  /// applied with no value; every other row needs its element valued.
  bool _testsOwnAbsence(MapCondition c, String? identifier) {
    final text = c.antlr;
    if (text == null) return false;
    final ParsedCondition parsed;
    try {
      parsed = parseMapCondition(text);
    } on ConditionSyntaxError {
      return false;
    }
    bool own(V2Ref r) {
      if (r.name == null && r.path.isEmpty) return true;
      if (identifier == null || r.name == null) return false;
      return identifier == '${r.name}-${r.path.join('.')}' ||
          identifier == '${r.name}.${r.path.join('.')}';
    }

    bool walk(Condition x) => switch (x) {
      And(:final parts) || Or(:final parts) => parts.any(walk),
      Not(inner: Valued(:final ref)) => own(ref),
      _ => false,
    };
    return walk(parsed.condition);
  }

  /// `PID-3` gives 3; `PID-5.1` gives 5; `MSH` or nothing gives null.
  int? _fieldNumber(String? identifier) {
    if (identifier == null) return null;
    final m = RegExp(r'^[A-Z0-9]{3}-(\d+)').firstMatch(identifier);
    return m == null ? null : int.parse(m[1]!);
  }

  /// For `PID-5.1`, component 1 of each repetition.
  List<V2Value?> _componentsOf(List<V2Value> reps, String identifier) {
    final parts = identifier.split('-').last.split('.');
    if (parts.length == 1) return reps;
    return [
      for (final r in reps)
        parts.skip(1).fold<V2Value>(r, (v, p) => v.component(int.parse(p))),
    ];
  }

  // ---------------------------------------------------------------- rows

  void _applyRow(
    FieldMapRow row,
    _Target base,
    FhirPath path,
    V2Value? v,
    _Ctx ctx,
    _Keys keys,
    String where,
  ) {
    final assignment = row.assignment;
    if (assignment != null &&
        (instructionHandlers[assignment]?.startsWith('device') ?? false)) {
      _referToConverter(base, path, keys, where);
      return;
    }
    final whole =
        path.steps.length == 1 &&
        (path.steps.single.name == r'$this' ||
            path.steps.single.name == r'$value');
    final place = whole
        ? _valueOf(base, path.steps.single.name, keys, where)
        : _navigate(base, path.steps, keys, where);
    if (place == null) return;
    if (path.assigned != null) {
      _writeText(place, path.assigned!, where);
      return;
    }
    if (assignment != null &&
        !(instructionHandlers[assignment]?.startsWith('map:') ?? false)) {
      final text = _assignment(assignment, ctx, v, place, where);
      if (text != null) _writeText(place, text, where);
      return;
    }
    if (v == null) return;
    // An extension's url is its canonical, fixed by the map; message data
    // written there (OBX[Observation] OBX-19 `extension[2].url`, no
    // assignment) is a map defect, and is not written.
    if (place is _SlotTarget && place.element.path == 'Extension.url') {
      note(where, 'message data is not written to Extension.url');
      return;
    }
    final dt = row.dataTypeMap;
    // A row whose path ends in a reference and names no data type map, such
    // as `[1].partOf.reference(Location[2])`, writes the link and nothing
    // else.
    if (dt == null && place is _NodeTarget && path.steps.last.ref != null) {
      return;
    }
    if (dt != null) {
      _applyDatatype(dt, place, v, row.vocabularyMap, row.v2Type, where);
    } else if (row.vocabularyMap != null) {
      _coded(place, v, row.vocabularyMap, row.v2Type, where);
    } else {
      final t = v.text;
      if (t != null) _writeText(place, t, where);
    }
  }

  // ---------------------------------------------------------------- data type

  static const _tripletTypes = {'CWE', 'CNE', 'CE', 'CF'};
  static const _codedFlavours = {'codeableconcept', 'coding', 'code'};

  void _applyDatatype(
    String name,
    _Target into,
    V2Value value,
    String? vocab,
    String? v2Type,
    String where,
  ) {
    final base = name.split('[').first;
    final flavour = name.contains('[')
        ? name.substring(name.indexOf('[') + 1, name.length - 1).toLowerCase()
        : '';
    final coded =
        (_tripletTypes.contains(base) && _codedFlavours.contains(flavour)) ||
        ((base == 'ID' || base == 'IS') && vocab != null);
    if (name == 'HD[uri]') {
      _hdSystem(into, value, where);
      return;
    }
    final map = _fieldMap(hl7DatatypeMaps, name);
    var slot = into;
    if (coded) {
      // The map's own data type when it names one of the coded types: OBX-5
      // is "varies", and OBX-2 picks CE[CodeableConcept] for it.
      _coded(
        slot,
        value,
        vocab,
        _tripletTypes.contains(base) ? base : v2Type ?? base,
        where,
      );
      if (map == null) return;
    } else if (map == null) {
      // A primitive "map" such as ID[String] or NM[PositiveInt]: the value
      // itself, typed by the element it is written to.
      final t = value.text;
      if (t != null) _writeText(slot, t, '$where ($name)');
      return;
    }
    // A map named for a resource, written to a Reference element that names
    // no resource: ORC[ServiceRequest] maps ORC-12 to
    // `requester(PractitionerRole.practitioner)` with XCN[Practitioner]. The
    // map builds that resource, and the element references it.
    final built = name.contains('[')
        ? name
              .substring(name.indexOf('[') + 1, name.length - 1)
              .split('-')
              .first
        : '';
    // Unless the map's rows start from that element (XCN[PractitionerRole]
    // writes `practitioner(Practitioner...)` and OBX[Observation] uses it on
    // `PractitionerRole[1].practitioner`): then the rows are read from the
    // object holding the element, the PractitionerRole, by the rule below.
    if (slot is _SlotTarget &&
        slot.element.type == 'Reference' &&
        isResource(built) &&
        identical(_fromParent(map, slot), slot)) {
      final res = _referencedResource(
        slot,
        RefTarget([built], null, const []),
        const _Keys(0, 1),
        where,
      );
      if (res == null) return;
      final old = slot.entry.value;
      final refNode = old is FNode ? old : FNode(FhirScope.root('Reference'));
      slot.entry.value = refNode;
      entryFor(refNode, 'reference', 0, repeats: false).value = ResourceRef(
        res,
      );
      slot = _NodeTarget(res.node, resource: res);
    }
    // A map whose rows start from the element it is used in, not from the
    // data type: HD[MessageHeader.source-endpoint] writes `name` and
    // `endpoint` and is used both for MessageHeader.source (MSH-24) and for
    // MessageHeader.source.endpoint (MSH-3); SAD writes `line[1]` for an XAD.1
    // mapped to `line[1-3]`. When any row starts with the element's own name,
    // every row is read from the object holding it.
    // A map named for another resource, applied to a resource as `$this`:
    // PID[Patient] maps PID-21 Mother's Identifier to `$this` with
    // CX[RelatedPerson-Mother], whose rows are RelatedPerson paths. The map
    // builds a RelatedPerson; its `patient(Patient...)` row reaches the
    // Patient being mapped.
    final outer = _outer;
    if (slot is _NodeTarget &&
        slot.resource != null &&
        isResource(built) &&
        built != slot.resource!.type) {
      final r = FResource(built, owner._newId());
      resources.add(r);
      _outer = slot.resource;
      slot = _NodeTarget(r.node, resource: r);
    }
    slot = _fromParent(map, _intoElementOfType(slot, built, where));
    final app = ++_apps;
    final outerFamily = _family;
    if (slot is _NodeTarget && slot.resource != null) {
      slot.family ??= {1: slot.resource!};
      _family = slot.family;
    } else {
      _family = null;
    }
    final deferred = <void Function()>[];
    final written = <String, int>{};
    for (final row in map.rows) {
      final w = '${map.name} ${row.identifier ?? '(sort ${row.sortOrder})'}';
      final attribute = row.attribute;
      // The coding rows are what Translator Logic writes.
      // Translator Logic has written the codings; the rows for the triplet
      // components (code, text, system and their alternates, versions) are
      // what it reads, so only the others apply (CWE.9 original text, ...).
      if (coded && (attribute == null || _isTripletRow(base, row.identifier))) {
        continue;
      }
      final comp = _componentPath(row.identifier);
      final v = row.identifier == null
          ? null
          : comp == null
          ? value
          : comp.fold<V2Value>(value, (x, n) => x.component(n));
      if (v != null &&
          !v.isValued &&
          !_testsOwnAbsence(row.condition, row.identifier)) {
        continue;
      }
      final ctx = _Ctx(this, _segment, value, base, own: v);
      if (!_holds(
        row.condition,
        ctx,
        w,
        ('datatype', map.name, row.identifier ?? '', attribute ?? ''),
        value: v,
        target: slot,
      )) {
        continue;
      }
      if (attribute == null) continue;
      final FhirPath path;
      try {
        path = parseFhirPath(attribute);
      } on FhirPathSyntaxError catch (e) {
        note(w, '$e');
        continue;
      }
      _rowV2Type = row.v2Type;
      final (rebased, steps) = _rebase(slot, path.steps);
      final keys = _Keys(
        app,
        1,
        null,
        written.update(attribute.trim(), (n) => n + 1, ifAbsent: () => 1),
      );
      final rowPath = FhirPath(null, steps, path.assigned);
      switch (path.prefix) {
        case null:
          _applyRow(row, rebased, rowPath, v, ctx, keys, w);
        case NumberedIndex(:final n):
          final t = _sibling(slot, n, keys, w);
          if (t != null) {
            final (rb, st) = _rebase(t, path.steps);
            _applyRow(
              row,
              rb,
              FhirPath(null, st, path.assigned),
              v,
              ctx,
              keys,
              w,
            );
          }
        case RangeIndex(:final from, :final to):
          deferred.add(() {
            for (var n = from; n <= to; n++) {
              final t = _sibling(slot, n, keys, w, create: false);
              if (t == null) continue;
              final (rb, st) = _rebase(t, path.steps);
              _applyRow(
                row,
                rb,
                FhirPath(null, st, path.assigned),
                v,
                ctx,
                keys,
                w,
              );
            }
          });
        case EachIndex():
          note(w, '[each] as a leading index is not defined by the guide');
      }
    }
    for (final d in deferred) {
      d();
    }
    final family = _family;
    if (family != null) _standIns(map, family);
    _family = outerFamily;
    _outer = outer;
  }

  /// PL[Location]'s comment (read 2026-12-24 from the map file at commit
  /// 873b331b): the referencing resource "must reference the most granular
  /// Location availabile [sic] in PL", and each Location's partOf
  /// references "the next less granular Location". The map's own partOf
  /// rows give that order (`[1].partOf.reference(Location[2])`: bed, then
  /// room). A level
  /// the message leaves out stands in for the next one present, so a
  /// reference to it reaches that one.
  void _standIns(FieldMap map, Map<int, FResource> family) {
    final next = <int, int>{};
    final link = RegExp(
      r'^\[(\d+)\]\.partOf\.reference\([A-Za-z]+\[(\d+)\]\)$',
    );
    for (final r in map.rows) {
      final m = link.firstMatch(r.attribute?.trim() ?? '');
      if (m != null) next[int.parse(m[1]!)] = int.parse(m[2]!);
    }
    if (next.isEmpty) return;
    for (final MapEntry(key: n, value: res) in family.entries.toList()) {
      if (!res.node.isEmpty) continue;
      var k = next[n];
      final seen = {n};
      while (k != null && seen.add(k)) {
        final candidate = family[k];
        if (candidate != null && !candidate.node.isEmpty) {
          res.standIn = candidate;
          break;
        }
        k = next[k];
      }
    }
  }

  static const _tripletComponents = {1, 2, 3, 4, 5, 6, 7, 8, 10, 11, 12, 13};

  bool _isTripletRow(String base, String? identifier) {
    if (!_tripletTypes.contains(base)) return true; // ID, IS: the code itself
    final c = _componentPath(identifier);
    return c == null || _tripletComponents.contains(c.first);
  }

  /// [slot], or the object holding it when any row of [map] starts with the
  /// element's own name. Segment maps do it too: NTE[ServiceRequest] writes
  /// `note.text` under the target `ServiceRequest[1].note`.
  _Target _fromParent(FieldMap map, _Target slot) {
    if (slot is! _SlotTarget) return slot;
    final own = slot.element.jsonName;
    final fromParent = map.rows.any((r) {
      final a = r.attribute;
      if (a == null) return false;
      try {
        final steps = parseFhirPath(a).steps;
        return steps.isNotEmpty && steps.first.name == own;
      } on FhirPathSyntaxError {
        return false;
      }
    });
    return fromParent ? _NodeTarget(slot.parent) : slot;
  }

  /// A data type map for FHIR type T applied to a resource that is not T:
  /// PRT[Observation-Location] maps PRT-14 to
  /// `extension[2].valueReference(Location)` with XAD[Address]. The rows are
  /// Address paths (line, city), so they go to the resource's one element
  /// of type T (Location.address). A local reading; with no such element,
  /// or more than one, the rows are reported where they fail.
  _Target _intoElementOfType(_Target slot, String type, String where) {
    if (slot is! _NodeTarget || slot.resource == null) return slot;
    if (type.isEmpty ||
        isResource(type) ||
        isPrimitive(type) ||
        slot.resource!.type == type) {
      return slot;
    }
    final prefix = '${slot.resource!.type}.';
    final matches = [
      for (final MapEntry(:key, :value) in fhirR4Elements.entries)
        if (key.startsWith(prefix) &&
            !key.substring(prefix.length).contains('.') &&
            value.types.length == 1 &&
            value.types.single == type)
          key.substring(prefix.length),
    ];
    if (matches.length != 1) return slot;
    final el = resolveElement(slot.node.scope, matches.single)!;
    return _SlotTarget(
      slot.node,
      el,
      entryFor(slot.node, el.jsonName, (0, 'n', 1, 1), repeats: el.def.repeats),
    );
  }

  /// `CX.4` gives [4]; `DTM.1` gives [1]; `MSG` gives null (the value).
  List<int>? _componentPath(String? identifier) {
    if (identifier == null) return null;
    final dot = identifier.indexOf('.');
    if (dot < 0) return null;
    final parts = identifier.substring(dot + 1).split('.');
    final out = <int>[];
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null) return null;
      out.add(n);
    }
    return out;
  }

  /// A data type map's row paths are written either from the data type
  /// (`value`), from the element it is used in (SAD[Address] writes
  /// `line[1]` for an XAD.1 mapped to `line[1-3]`; NTE[ServiceRequest]
  /// writes `note.text` under a target `Observation[1].note`), or after the
  /// type's name (CWE[Quantity] writes `Quantity.code`).
  (_Target, List<Step>) _rebase(_Target slot, List<Step> steps) {
    if (steps.isEmpty) return (slot, steps);
    final first = steps.first;
    if (slot is _SlotTarget && first.name == slot.element.jsonName) {
      return (_NodeTarget(slot.parent), steps);
    }
    final scope = _scopeOf(slot);
    final upper =
        first.name.codeUnitAt(0) >= 65 && first.name.codeUnitAt(0) <= 90;
    if (upper &&
        first.ref == null &&
        first.index == null &&
        steps.length > 1 &&
        (scope == null || resolveElement(scope, first.name) == null)) {
      return (slot, steps.sublist(1));
    }
    return (slot, steps);
  }

  /// Instance [n] of the element or resource [slot] is (a leading [n]).
  _Target? _sibling(
    _Target slot,
    int n,
    _Keys keys,
    String where, {
    bool create = true,
  }) {
    if (n == 1) return slot;
    switch (slot) {
      case _SlotTarget(:final parent, :final element, :final entry):
        final list = parent.children[element.jsonName];
        final key = (entry.key, 'sibling', n);
        if (!create && !(list?.any((e) => e.key == key) ?? false)) return null;
        if (!element.def.repeats) {
          note(where, '${element.path} does not repeat; instance $n dropped');
          return null;
        }
        return _SlotTarget(
          parent,
          element,
          entryFor(parent, element.jsonName, key, repeats: true),
        );
      case _NodeTarget(:final family, :final resource):
        if (family == null || resource == null) {
          note(where, 'a leading [$n] with no element or resource to number');
          return null;
        }
        final existing = family[n];
        if (existing != null) {
          return _NodeTarget(existing.node, resource: existing)
            ..family = family;
        }
        if (!create) return null;
        final r = FResource(resource.type, owner._newId());
        resources.add(r);
        family[n] = r;
        return _NodeTarget(r.node, resource: r)..family = family;
    }
  }

  // ---------------------------------------------------------------- paths

  FhirScope? _scopeOf(_Target t) => switch (t) {
    _NodeTarget(:final node) => node.scope,
    _SlotTarget(:final element) =>
      element.type != null && !isPrimitive(element.type!)
          ? element.childScope
          : null,
  };

  /// Walks [steps] from [start], making instances as needed.
  _Target? _navigate(
    _Target start,
    List<Step> steps,
    _Keys keys,
    String where, {
    Step? bump,
  }) {
    final bumpStep =
        bump ??
        (keys.occurrence > 1 ? _bumpStep(_scopeOf(start), steps) : null);
    var t = start;
    for (var i = 0; i < steps.length; i++) {
      final step = steps[i];
      if (step.name == r'$this' || step.name == r'$value') continue;
      if (step.name.contains('?') || step.name.startsWith('extension-')) {
        note(where, '"${step.name}" is a proposed extension; not written');
        return null;
      }
      final node = _objectOf(t, step.name, where);
      if (node == null) return null;
      final el = _resolve(node.scope, step.name, where);
      if (el == null) {
        // PL[Location] writes `[4].location(Location.mode)` for a Location
        // it is itself building; read as the path inside it.
        final ref = step.ref;
        if (ref != null &&
            t is _NodeTarget &&
            t.resource != null &&
            ref.types.contains(t.resource!.type) &&
            ref.inner.isNotEmpty) {
          return _navigate(
            t,
            [...ref.inner, ...steps.skip(i + 1)],
            keys,
            where,
            bump: bumpStep,
          );
        }
        note(
          where,
          '${node.scope.prefix}.${step.name} is not a FHIR R4 element',
        );
        return null;
      }
      if (step.index is RangeIndex && i != steps.length - 1) {
        note(where, '${step.index} inside a path is not read here');
        return null;
      }
      final entry = entryFor(
        node,
        el.jsonName,
        keys.key(step.index, bumped: identical(step, bumpStep)),
        repeats: el.def.repeats,
      );
      final slot = _SlotTarget(node, el, entry);
      final ref = step.ref;
      if (ref != null) {
        final res = _referencedResource(slot, ref, keys, where);
        if (res == null) return null;
        if (el.type == 'Reference') {
          final refNode =
              entry.value as FNode? ?? FNode(FhirScope.root('Reference'));
          entry.value = refNode;
          entryFor(refNode, 'reference', 0, repeats: false).value = ResourceRef(
            res,
          );
        } else {
          entry.value = ResourceRef(res);
        }
        final inner = ref.inner;
        final at = _NodeTarget(res.node, resource: res);
        if (inner.isEmpty) {
          if (i != steps.length - 1) {
            note(where, 'a path continues after a reference');
            return null;
          }
          return at;
        }
        return _navigate(
          at,
          [...inner, ...steps.skip(i + 1)],
          keys,
          where,
          bump: bumpStep,
        );
      }
      t = slot;
    }
    return t;
  }

  /// When two rows of one application write the same path, the second is a
  /// new instance, or it would overwrite the first: XCN[PractitionerRole]
  /// maps XCN.3 and XCN.4 both to `practitioner(Practitioner.name.given)`,
  /// the given name and the second given name; VXU_V04's MSH References
  /// write `Provenance[1].target.reference` twice, for the Bundle and the
  /// MessageHeader. The new instance is made at the deepest unindexed step
  /// that repeats (given; target), and the steps above it are shared (one
  /// name). Returns that step, or null when the path has none.
  Step? _bumpStep(FhirScope? scope, List<Step> steps) {
    Step? found;
    var sc = scope;
    void walk(List<Step> list) {
      for (final step in list) {
        if (sc == null) return;
        if (step.name == r'$this' || step.name == r'$value') continue;
        final el = _resolve(sc!, step.name, null);
        if (el == null) {
          final ref = step.ref;
          if (ref != null && ref.types.contains(sc!.type)) {
            walk(ref.inner);
            continue;
          }
          sc = null;
          return;
        }
        if (step.index == null && el.def.repeats) found = step;
        final ref = step.ref;
        if (ref != null) {
          sc = FhirScope.root(ref.types.first);
          walk(ref.inner);
          continue;
        }
        final type = el.type;
        sc = type == null
            ? null
            : isPrimitive(type)
            ? FhirScope.root('Element')
            : el.childScope;
      }
    }

    walk(steps);
    return found;
  }

  /// [name] in [scope]. A choice element written without its type
  /// (MSH[Provenance-Source] writes `occurred` for Provenance.occurred[x])
  /// takes the type the row's version 2 data type converts to: a local rule,
  /// since the guide names no type for these rows ([choiceTypeFor]).
  ResolvedElement? _resolve(FhirScope scope, String name, String? where) {
    final el = resolveElement(scope, name);
    if (el != null) return el;
    final choice = fhirR4Elements['${scope.prefix}.$name[x]'];
    if (choice == null) return null;
    for (final t in choiceTypeFor[_rowV2Type] ?? const <String>[]) {
      if (choice.types.contains(t)) {
        final suffix = '${t[0].toUpperCase()}${t.substring(1)}';
        return ResolvedElement(
          choice,
          '${scope.prefix}.$name[x]',
          '$name$suffix',
          t,
        );
      }
    }
    if (where != null) {
      note(
        where,
        '${scope.prefix}.$name[x]: no type of ${choice.types} for a '
        '${_rowV2Type ?? 'value with no data type'}',
      );
    }
    return null;
  }

  /// The object to look [name] up in: [t] itself, the object an element
  /// instance holds (made when absent), or for a primitive the `_name`
  /// object its extensions go in (R4 json.html, primitive elements).
  FNode? _objectOf(_Target t, String name, String where) {
    switch (t) {
      case _NodeTarget(:final node):
        return node;
      case _SlotTarget(:final parent, :final element, :final entry):
        final type = element.type;
        if (type == null) {
          note(where, '${element.path} has several types; none chosen');
          return null;
        }
        if (isPrimitive(type)) {
          if (element.def.repeats) {
            note(
              where,
              'an extension on a repeating primitive (${element.path}) is '
              'not written',
            );
            return null;
          }
          final e = entryFor(parent, '_${element.jsonName}', 0, repeats: false);
          return (e.value ??= FNode(FhirScope.root('Element'))) as FNode;
        }
        final v = entry.value;
        if (v is FNode) return v;
        if (v != null) {
          note(where, '${element.path} already holds a value');
          return null;
        }
        final n = FNode(element.childScope);
        entry.value = n;
        return n;
    }
  }

  /// The resource a `(Type)` step references: one per element instance.
  FResource? _referencedResource(
    _SlotTarget slot,
    RefTarget ref,
    _Keys keys,
    String where,
  ) {
    final type = ref.types.first;
    if (!isResource(type)) {
      note(where, '$type is not a FHIR R4 resource');
      return null;
    }
    final n = ref.index is NumberedIndex ? (ref.index! as NumberedIndex).n : 1;
    final outer = _outer;
    if (ref.index == null && outer != null && outer.type == type) return outer;
    // `[1].partOf.reference(Location[2])` in PL[Location]: instance 2 of the
    // Locations the map is building.
    final family = _family;
    if (ref.index is NumberedIndex &&
        family != null &&
        family[1]?.type == type) {
      return family.putIfAbsent(n, () {
        final r = FResource(type, owner._newId());
        resources.add(r);
        return r;
      });
    }
    final key = (
      identityHashCode(slot.parent),
      slot.element.jsonName,
      slot.entry.key,
      type,
      n,
    );
    return _referenced.putIfAbsent(key, () {
      final r = FResource(type, owner._newId());
      resources.add(r);
      return r;
    });
  }

  // ---------------------------------------------------------------- values

  /// Writes [text] at [t], converted to the element's FHIR type.
  void _writeText(_Target t, String text, String where) {
    if (t is! _SlotTarget) {
      note(where, 'a value "$text" with no element to hold it');
      return;
    }
    final type = t.element.type;
    if (type == null || !isPrimitive(type)) {
      note(
        where,
        'a value "$text" for ${t.element.path}, which is ${type ?? 'a choice'}',
      );
      return;
    }
    var value = text;
    // TQ.3 to boundsDuration.value, .unit and .system: each row writes the
    // whole TQ.3 text, and the narrative ("If the value and unit in TQ.3
    // can be unambiguously parsed", tq3Duration) means its parts.
    if (t.element.path.startsWith('Duration.')) {
      final d = _durationOf(text);
      if (d != null) {
        switch (t.element.jsonName) {
          case 'value':
            value = '${d.$1}';
          case 'unit':
            // R4 drt-1: "There SHALL be a code if there is a value and it
            // SHALL be an expression of time" (Duration, 4.0.1 package). HL7's
            // TQ map has no code row; the UCUM unit is the code.
            value = d.$2;
            entryFor(t.parent, 'code', 0, repeats: false).value ??= d.$2;
          case 'system':
            _put(t, 'http://unitsofmeasure.org', where);
            return;
        }
      }
    }
    // A coding system name written to a uri element (CWE[Quantity] CWE.3 to
    // Quantity.system, CWE[Organization] to Identifier.system): the URI table
    // 0396 gives for it. With none known the name is not written: a coding
    // system's name is not its URI, and the guide's option for an unmapped
    // code populates .system only "If an appropriate uri is known for the
    // code system" (implementation_considerations.md, read 2026-12-24).
    if (type == 'uri' &&
        t.element.jsonName == 'system' &&
        !text.contains(':')) {
      final uri =
          systemForCodingSystem(text) ?? owner.assigningAuthoritySystems[text];
      if (uri == null) {
        note(where, 'no URI known for "$text"; system not written');
        return;
      }
      value = uri;
    }
    // A code element with a required binding holds only the codes of the
    // bound value set (the binding strengths of R4 terminologies; the codes
    // come from the 4.0.1 package's value sets, fhirR4RequiredCodes). The
    // TelecommunicationEquipmentType vocabulary maps CP to mobile in the
    // contact-point-use system, which ContactPoint.system cannot hold.
    final allowed = fhirR4RequiredCodes[t.element.path];
    if (type == 'xhtml') {
      _xhtmlText(t, value);
      return;
    }
    if (value == 'mobile' && t.element.path == 'ContactPoint.system') {
      _cellularPhone(t);
      return;
    }
    if (type == 'code' && allowed != null && !allowed.contains(value)) {
      note(
        where,
        '$value is not a code ${t.element.path} may hold; not written',
      );
      return;
    }
    final c = toFhirPrimitive(value, type);
    if (c.value == null &&
        type == 'instant' &&
        t.element.path == 'Provenance.recorded') {
      if (c.note != null) note(where, c.note!);
      _absentRecorded(t, value, where);
      return;
    }
    if (c.note != null) note(where, c.note!);
    if (c.value != null) _put(t, c.value!, where);
  }

  /// A version 2 time that is not an instant, for Provenance.recorded, which
  /// R4 requires (MSH-7 in MSH[Provenance-Source]; PID[Provenance-Patient]
  /// sends PID-33 to occurredDateTime and recorded is the conversion's
  /// clock). OpenEvidence 2026-12-24 (A5): "ServiceRequest.status and
  /// Provenance.recorded are both required, so leaving them empty produces
  /// invalid resources"; for the source Provenance "put the zero-filled
  /// MSH-7 in occurredDateTime, and put a data-absent-reason extension on
  /// recorded". occurredDateTime takes what R4 dateTime can hold of the
  /// text (seconds "may be zero-filled"; a time needs a zone, so a time
  /// without one keeps its date). The reason (CodeSystem data-absent-reason,
  /// 4.0.1 package, read 2026-12-24) is "not-permitted", "The value is not
  /// permitted in this context (e.g. due to profiles, or the base data
  /// types)", when the text is a date or time an instant cannot hold; and
  /// "error", "Some system or workflow process error means that the
  /// information is not available", when the text is not a version 2 date
  /// at all (a local choice: the sender's value is malformed).
  void _absentRecorded(_SlotTarget t, String text, String where) {
    final dt = toFhirPrimitive(text, 'dateTime').value;
    final readable = dt is String;
    if (readable) {
      entryFor(t.parent, 'occurredDateTime', 0, repeats: false).value ??= dt;
    }
    final ext = _objectOf(t, 'extension', where);
    if (ext == null) return;
    final e = entryFor(ext, 'extension', 'dar', repeats: true);
    final n = FNode(FhirScope.root('Extension'));
    e.value = n;
    final reason = readable ? 'not-permitted' : 'error';
    entryFor(n, 'url', 0, repeats: false).value =
        'http://hl7.org/fhir/StructureDefinition/data-absent-reason';
    entryFor(n, 'valueCode', 0, repeats: false).value = reason;
    note(
      where,
      readable
          ? '"$text" is not an instant: written to Provenance.occurredDateTime '
                'as $dt; recorded carries data-absent-reason $reason'
          : '"$text" is not a version 2 date/time; recorded carries '
                'data-absent-reason $reason',
    );
  }

  /// Text written to Narrative.div (PV2-12 to Encounter.text.div). R4
  /// Narrative.div has type xhtml, and the R4 Narrative page's template
  /// writes it as one div in the XHTML namespace (hl7.org/fhir/R4/
  /// narrative.html, read 2026-12-24), so the text is escaped and wrapped.
  /// Narrative.status is 1..1 and no row gives one; "additional" is the R4
  /// code
  /// for text that "may contain additional information not found in the
  /// structured data" (CodeSystem narrative-status, 4.0.1 package, read
  /// 2026-12-24). A local rule.
  void _xhtmlText(_SlotTarget t, String text) {
    final escaped = text
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;');
    _put(t, '<div xmlns="http://www.w3.org/1999/xhtml">$escaped</div>', '');
    entryFor(t.parent, 'status', 0, repeats: false).value ??= 'additional';
  }

  /// XTN.3 CP. HL7's TelecommunicationEquipmentType vocabulary (row CP,
  /// read 2026-12-24 at commit 873b331b) gives "mobile" in
  /// http://hl7.org/fhir/contact-point-use, the code system of
  /// ContactPoint.use, while XTN[ContactPoint] writes it to
  /// ContactPoint.system. OpenEvidence 2026-12-24 (A4): system phone, and
  /// use mobile unless XTN.2 gives a use ([_bundleJson]).
  void _cellularPhone(_SlotTarget t) {
    t.entry.value ??= 'phone';
    _cellular.add(t.parent);
  }

  void _put(_Target t, Object value, String where) {
    if (t is! _SlotTarget) {
      note(where, 'a value with no element to hold it');
      return;
    }
    final old = t.entry.value;
    if (old != null && old != value) {
      if (old is FNode && old.isEmpty) {
        t.entry.value = value;
        return;
      }
      note(
        where,
        '${t.element.path} already holds "$old"; "$value" not written',
      );
      return;
    }
    t.entry.value = value;
  }

  /// Translator Logic (Implementation Considerations, Vocabulary Mapping):
  /// each CWE triplet with a code picks the vocabulary rows whose code and
  /// code system match, and each matching row gives a coding. A code no row
  /// matches is kept as sent, with its system from table 0396: the guide
  /// "strongly encourage[s] the retention of the original v2 value" (same
  /// page). An ID or IS value has no code system; its code alone is matched.
  /// A triplet with a code and no code system (PID-8 is IS in v2.5.1, so
  /// "F" arrives alone) matches the rows for an HL7 table: the guide's Edge
  /// Cases tell implementers to add rows with column C empty for exactly
  /// this, and this is that addition, made once for every map.
  void _coded(
    _Target slot,
    V2Value value,
    String? vocab,
    String? v2Type,
    String where,
  ) {
    final rows = vocab == null ? null : _vocabMap(vocab, where);
    final triplet = _tripletTypes.contains(v2Type);
    final found =
        <
          (String?, String?, String?, String?)
        >[]; // system, code, display, version
    final kept = <(String?, String?, String?, String?)>[];
    final textOnly = <String?>[];
    // Codes with neither a system nor text of their own.
    final bare = <String>[];
    final triplets = triplet
        ? const [(1, 2, 3, 7), (4, 5, 6, 8), (10, 11, 12, 13)]
        : const [(1, 0, 0, 0)];
    for (final (c, d, s, ver) in triplets) {
      final code = triplet ? value.component(c).text : value.text;
      if (code == null) continue;
      final system = s == 0 ? null : value.component(s).text;
      final display = d == 0 ? null : value.component(d).text;
      final version = ver == 0 ? null : value.component(ver).text;
      final matches = rows == null
          ? const <VocabMapRow>[]
          : [
              for (final r in rows.rows)
                if (r.v2Code == code &&
                    (!triplet ||
                        r.v2System == system ||
                        (system == null &&
                            (r.v2System?.startsWith('HL7') ?? false))) &&
                    _vocabRowHolds(r, value, where))
                  r,
            ];
      // A row with no FHIR code (Religion AME) translates to nothing; the
      // value is kept as sent, as with no match at all ("We strongly
      // encourage the retention of the original v2 value",
      // implementation_considerations.md, read 2026-12-24). A code sent
      // with no system is taken to be from the row's HL7 table.
      final translated = [
        for (final m in matches)
          if (m.fhirCode != null) m,
      ];
      for (final m in translated) {
        found.add((m.fhirSystem, m.fhirCode, m.fhirDisplay, null));
      }
      if (translated.isEmpty && matches.isNotEmpty) {
        final table = system ?? matches.first.v2System;
        kept.add((
          table == null ? null : systemForCodingSystem(table),
          code,
          display,
          version,
        ));
        continue;
      }
      if (matches.isEmpty) {
        if (rows != null) {
          note(
            where,
            '"$code"${system == null ? '' : ' ($system)'} is not in '
            'vocabulary map $vocab',
          );
        }
        var uri = system == null
            ? null
            : systemForCodingSystem(system) ??
                  owner.localCodingSystems[system] ??
                  _localSystem(system);
        // OpenEvidence 2026-12-24 (A8): a code with no system is LOINC when
        // the field is OBX-3, the check digit is valid and the code is on
        // the CDC guide's list; "Report it as inferred." Text alone would
        // lose a contraindication (30945-0).
        if (system == null &&
            triplet &&
            _segment.name == 'OBX' &&
            _field == 'OBX-3' &&
            isValidLoinc(code) &&
            cdcObservationLoincCodes.contains(code)) {
          uri = 'http://loinc.org';
          note(where, '"$code" has no coding system; LOINC inferred');
        }
        // A CWE code is carried over only with a system: the guide's option
        // for a value it cannot map is to carry the code over and populate
        // .system "If an appropriate uri is known for the code system", or
        // to convey its text in CodeableConcept.text
        // (implementation_considerations.md, read 2026-12-24). A code with
        // no system is not a coding a receiver can read.
        // With no text either, the code itself becomes the text when the
        // value has no other: "We strongly encourage the retention of the
        // original v2 value" (implementation_considerations.md, read
        // 2026-12-24).
        if (triplet && uri == null) {
          final text = value.component(9).text ?? display;
          note(
            where,
            system == null
                ? '"$code" has no coding system'
                : 'no FHIR system known for coding system "$system"; '
                      '"$code" is not coded',
          );
          if (text == null) {
            bare.add(code);
          } else {
            textOnly.add(text);
          }
          continue;
        }
        kept.add((uri, code, display, version));
      }
    }
    if (slot is! _SlotTarget) {
      note(where, 'a coded value with no element to hold it');
      return;
    }
    final type = slot.element.type;
    final all = [...found, ...kept];
    switch (type) {
      case 'CodeableConcept' || 'Coding':
        final node = _objectOf(slot, 'coding', where);
        if (node == null) return;
        final target = type == 'Coding' ? node : null;
        var i = 0;
        for (final (system, code, display, version) in all) {
          final FNode coding;
          if (target != null) {
            if (i++ > 0) break;
            coding = target;
          } else {
            final e = entryFor(node, 'coding', ('coding', i++), repeats: true);
            coding = (e.value ??= FNode(FhirScope.root('Coding'))) as FNode;
          }
          void set(String n, String? v) {
            if (v != null) entryFor(coding, n, 0, repeats: false).value = v;
          }

          set('system', system);
          set('version', version);
          set('code', code);
          set('display', display);
        }
        if (type == 'CodeableConcept' &&
            (all.isEmpty || textOnly.isNotEmpty || bare.isNotEmpty)) {
          // A triplet with text and no code: CodeableConcept.text (Edge
          // Cases, same page); the text of a code kept as text only; and,
          // when the value has no text at all, the bare code itself.
          final text = triplet
              ? (value.component(9).text ??
                    textOnly.whereType<String>().firstOrNull ??
                    value.component(2).text ??
                    bare.firstOrNull)
              : null;
          if (text != null) {
            final e = entryFor(node, 'text', 0, repeats: false)..value ??= text;
            for (final code in bare) {
              if (code != e.value) {
                note(where, '"$code" is dropped: no coding system, no text');
              }
            }
          }
        }
      case 'code' || 'boolean' || 'string' || 'uri':
        if (found.isEmpty && rows != null) {
          note(
            where,
            'nothing written to ${slot.element.path}: no vocabulary row '
            'matched',
          );
          return;
        }
        final pick = found.isNotEmpty ? found.first : kept.firstOrNull;
        final code = pick?.$2;
        if (code != null) _writeText(slot, code, where);
        if (code != null && slot.element.path == 'ContactPoint.use') {
          _explicitUse.add(slot.parent);
        }
        // A row that writes `...coding.code` with a vocabulary map: the
        // matched row also gives the coding's system and display (Translator
        // Logic: code from column G, display from I, system from J).
        if (pick != null &&
            slot.parent.scope.prefix == 'Coding' &&
            slot.element.jsonName == 'code') {
          for (final (name, v) in [('system', pick.$1), ('display', pick.$3)]) {
            if (v == null) continue;
            entryFor(slot.parent, name, 0, repeats: false).value ??= v;
          }
        }
      default:
        note(
          where,
          'a coded value for ${slot.element.path} (${type ?? 'a choice'})',
        );
    }
  }

  /// A local coding system (table 0396 "99zzz or L", "Local general code",
  /// CDC guide release 1.5) as a system scoped to the sending facility.
  /// OpenEvidence 2026-12-24 (A7): "Scope local "L" codes to the sending
  /// facility", and (A1) a system with no registered OID gets "a URI the
  /// engine owns". The URI is cicada's own IG namespace, then MSH-4's
  /// namespace ID or universal ID, then the local system's name. Null when
  /// [system] is not local or MSH-4 is empty: a local code from an unknown
  /// sender cannot be scoped.
  String? _localSystem(String system) {
    if (system != 'L' && !RegExp(r'^99[A-Za-z0-9]+$').hasMatch(system)) {
      return null;
    }
    final msh4 = message.segments.first.field(4).first;
    final facility = msh4.component(1).text ?? msh4.component(2).text;
    if (facility == null) {
      note('MSH-4', 'a local "$system" code cannot be scoped: MSH-4 is empty');
      return null;
    }
    return '$localCodeSystemBase/${Uri.encodeComponent(facility)}/'
        '${Uri.encodeComponent(system)}';
  }

  bool _vocabRowHolds(VocabMapRow r, V2Value value, String where) {
    final c = r.condition;
    if (c.antlr == null) return true;
    try {
      return parseMapCondition(c.antlr!).condition
          .evaluate(_Ctx(this, _segment, value, null));
    } on ConditionSyntaxError catch (e) {
      note(where, '$e');
      return false;
    }
  }

  // ---------------------------------------------------------------- cells

  /// An Assignment cell: "string", a v2 element, both joined by `+`, or an
  /// /instruction/ (Segment Spreadsheet, Assignment).
  String? _assignment(
    String cell,
    _Ctx ctx,
    V2Value? v,
    _Target place,
    String where,
  ) {
    if (cell.startsWith('/')) return _instruction(cell, ctx, v, place, where);
    final out = StringBuffer();
    var any = false;
    final token = RegExp(
      r'"([^"]*)"|([A-Z][A-Z0-9]{1,2})[-.](\d+(?:\.\d+)*)|\+|\s+',
    );
    var i = 0;
    while (i < cell.length) {
      final m = token.matchAsPrefix(cell, i);
      if (m == null) {
        note(where, 'assignment "$cell" not understood at ${i + 1}');
        return null;
      }
      i = m.end;
      if (m[1] != null) {
        out.write(m[1]);
        any = true;
      } else if (m[2] != null) {
        final path = m[3]!.split('.').map(int.parse).toList();
        final reps = ctx.repetitions(V2Ref(m[2], path));
        final t = reps.isEmpty ? '' : (reps.first.firstOrNull ?? '');
        if (t.isNotEmpty && t != '""') {
          out.write(t);
          any = true;
        }
      }
    }
    return any ? out.toString() : null;
  }

  String? _instruction(
    String cell,
    _Ctx ctx,
    V2Value? v,
    _Target place,
    String where,
  ) {
    final handler = instructionHandlers[cell];
    if (handler == null) {
      note(where, 'instruction $cell is not carried out');
      return null;
    }
    switch (handler.split(':').first) {
      case 'convert' || 'value':
        return v?.text;
      case 'now':
        return _formatNow();
      case 'message':
        return base64.encode(utf8.encode(message.text));
      case 'MTH':
        return 'MTH';
      case 'skip':
        return null;
      case 'name':
        return _assembledName(ctx.self);
    }
    return null;
  }

  /// `$this` is the element itself. `$value` marks a data type mapped to a
  /// primitive "to the single component of the primitive data type"
  /// (inc_datatype_mapping.md, read 2026-12-24 at commit 873b331b);
  /// NM[Quantity] also uses it, for a Quantity, where the one place a
  /// number goes is Quantity.value.
  _Target? _valueOf(_Target base, String name, _Keys keys, String where) {
    if (name != r'$value' || base is! _SlotTarget) return base;
    final type = base.element.type;
    if (type == null || isPrimitive(type)) return base;
    if (resolveElement(base.element.childScope, 'value') == null) return base;
    return _navigate(base, const [Step('value')], keys, where);
  }

  /// MSH[Provenance-Transformation] `agent[1].who(Organization|Device)` with
  /// /the organization owning or device performing the transformation by
  /// the mapping tool/: the agent is this converter, a Device.
  void _referToConverter(
    _Target base,
    FhirPath path,
    _Keys keys,
    String where,
  ) {
    final steps = [
      for (final s in path.steps)
        if (s.ref != null && s.ref!.types.contains('Device'))
          Step(s.name, slice: s.slice, index: s.index)
        else
          s,
    ];
    final slot = _navigate(base, steps, keys, where);
    if (slot is! _SlotTarget || slot.element.type != 'Reference') {
      note(where, 'no Reference element for the converter Device');
      return;
    }
    final refNode = FNode(FhirScope.root('Reference'));
    slot.entry.value = refNode;
    entryFor(refNode, 'reference', 0, repeats: false).value = ResourceRef(
      _converterDevice(),
    );
  }

  /// XPN as one string, in the order of HL7 table 0444, read 2026-12-24
  /// from hl7.terminology#7.5.0 CodeSystem-v2-0444.json:
  /// G "Prefix Given Middle Family Suffix";
  /// F "Prefix Family Middle Given Suffix".
  String? _assembledName(V2Value? xpn) {
    if (xpn == null) return null;
    String? c(int n) => xpn.component(n).text;
    final family = xpn.component(1).component(1).text;
    final order = c(11) == 'F'
        ? [c(5), family, c(3), c(2), c(4)]
        : [c(5), c(2), c(3), family, c(4)];
    final parts = order.whereType<String>().toList();
    return parts.isEmpty ? null : parts.join(' ');
  }

  FResource _converterDevice() => _converter ??= () {
    final r = FResource('Device', owner._newId());
    resources.add(r);
    final name = entryFor(r.node, 'deviceName', 0, repeats: true);
    final n = FNode(const FhirScope('Device', 'Device.deviceName'));
    name.value = n;
    entryFor(n, 'name', 0, repeats: false).value = 'cicada_v2';
    entryFor(n, 'type', 0, repeats: false).value = 'user-friendly-name';
    return r;
  }();

  /// The conversion time as v2 DTM text, so it converts like any value.
  String _formatNow() {
    final t = owner._clock().toUtc();
    String p(int n, [int w = 2]) => n.toString().padLeft(w, '0');
    return '${p(t.year, 4)}${p(t.month)}${p(t.day)}${p(t.hour)}${p(t.minute)}'
        '${p(t.second)}+0000';
  }

  // ---------------------------------------------------------------- conditions

  /// Whether a row's condition holds: its computable ANTLR condition (the
  /// FHIRPath one is its twin and is not read) and its narrative one, by
  /// the rule narrative_options.dart names.
  bool _holds(
    MapCondition c,
    _Ctx ctx,
    String where,
    (String, String, String, String) key, {
    V2Value? value,
    _Target? target,
  }) {
    if (c.antlr != null) {
      try {
        final parsed = parseMapCondition(c.antlr!);
        final cond = parsed.condition;
        // `IF CX.4 IN …identifier-registry.html`, the CX.4 to system row:
        // whether the authority names a system ([_authorityIsSystem]). Read
        // from the whole HD, since one with only a universal ID (HD.2, HD.3)
        // has no first leaf for the generic IN to test.
        if (cond is InExternal && cond.url.contains('identifier-registry')) {
          if (!_authorityIsSystem(ctx.own ?? value)) return false;
        } else if (!cond.evaluate(ctx)) {
          return false;
        }
      } on ConditionSyntaxError catch (e) {
        note(where, '$e');
        return false;
      }
    }
    final n = c.narrative;
    if (n == null) return true;
    final option = _narrative(key, n);
    if (option == null) {
      note(where, 'narrative condition with no option: "$n"');
      return false;
    }
    return _narrativeHolds(option, ctx, value, target, where);
  }

  NarrativeOption? _narrative(
    (String, String, String, String) key,
    String text,
  ) {
    for (final o in narrativeOptions) {
      if (o.kind == key.$1 &&
          o.map == key.$2 &&
          o.identifier == key.$3 &&
          o.target == key.$4 &&
          o.text == text) {
        return o;
      }
    }
    return null;
  }

  bool _narrativeHolds(
    NarrativeOption o,
    _Ctx ctx,
    V2Value? value,
    _Target? target,
    String where,
  ) {
    switch (o.rule) {
      case NarrativeRule.always || NarrativeRule.noAction:
        return true;
      case NarrativeRule.never:
        return false;
      case NarrativeRule.msh4Valued:
        return message.segments.first.field(4).any((r) => r.isValued);
      case NarrativeRule.snFallback:
        // OBX-5 rows 19 to 23 read SN values with a comparator, a range or a
        // ratio; this row is the text fallback when OBX-2 is SN.
        final seg = ctx.segment;
        if (seg.field(2).first.text != 'SN') return false;
        final sn = seg.field(5).first;
        final structured =
            sn.component(2).isValued ||
            sn.component(3).isValued ||
            num.tryParse(sn.component(2).text ?? '') != null;
        return !structured;
      case NarrativeRule.orc4IsEi:
        return !_orc4IsEip(ctx.segment, where);
      case NarrativeRule.orc4IsEip:
        return _orc4IsEip(ctx.segment, where);
      case NarrativeRule.positive:
        return (num.tryParse(value?.text ?? '') ?? 0) > 0;
      case NarrativeRule.negative:
        final n = num.tryParse(value?.text ?? '') ?? 0;
        if (n < 0) note(where, 'the number $n is negative', error: true);
        // OpenEvidence 2026-12-24 (N57-N63): zero is neither positive nor
        // negative; it is reported, not an error, and nothing is written.
        if (n == 0 && value != null && value.isValued) {
          note(where, 'the number is zero; not written');
        }
        return n < 0;
      case NarrativeRule.attributeRepeats:
        return target is _SlotTarget && target.element.def.repeats;
      case NarrativeRule.usCoreRace:
        _usCore(ctx, value, target, 'us-core-race', const {
          '1002-5', '2028-9', '2054-5', '2076-8', '2106-3', //
        }, where);
        return true;
      case NarrativeRule.sftIsSource:
        return owner.sftIsOriginalSource;
      case NarrativeRule.sftIsNotSource:
        return !owner.sftIsOriginalSource;
      case NarrativeRule.newlyAdministered:
        final rxa = ctx.occurrence?.parent?.children
            .map((o) => o.segment)
            .whereType<V2Segment>()
            .where((s) => s.name == 'RXA')
            .firstOrNull;
        final source = rxa?.field(9).first.component(1).text;
        final n = source == null ? null : int.tryParse(source);
        final historical = n != null && n >= 1 && n <= 8;
        if (historical) {
          note(where, 'no ServiceRequest: RXA-9 $source is a historical dose');
        }
        return !historical;
      case NarrativeRule.udiCarrier:
        return _isUdiCarrier(value);
      case NarrativeRule.notUdiCarrier:
        return value != null && value.isValued && !_isUdiCarrier(value);
      case NarrativeRule.authorityIsSystem:
        return _authorityIsSystem(value);
      case NarrativeRule.authorityIsOrganization:
        return _authorityIsOrganization(value);
      case NarrativeRule.tq3Duration:
        return _tq3Duration(value) != null;
      case NarrativeRule.tq3NotDuration:
        final holds =
            value != null && value.isValued && _tq3Duration(value) == null;
        if (holds) {
          note(
            where,
            'TQ.3 "${value.text}" is not a duration; the row for it names no '
            'extension (review/source_defects.tsv), so it is not kept',
          );
        }
        return holds;
      case NarrativeRule.usCoreEthnicity:
        _usCore(ctx, value, target, 'us-core-ethnicity', const {
          '2135-2',
          '2186-5',
        }, where);
        return true;
    }
  }

  /// Whether ORC-4 is sent as EIP. OpenEvidence 2026-12-24 (N29-N37):
  /// decide by MSH-12. ORC-4 is EI in versions 2.5.1, 2.6 and 2.7 (each
  /// version's chapter 4, "ORC-4 Placer Group Number (EI)", read 2026-12-24
  /// at hl7.eu), so through 2.7 it is EI and a subcomponent is reported as
  /// malformed. From 2.8 it is EIP (v2.8 chapter 4, "4.5.1.4 ORC-4 Placer
  /// Group Number (EIP) 00218", read 2026-12-24 at hl7.eu); "An EIP without
  /// subcomponents would also be misread as EI" (N32-N37).
  bool _orc4IsEip(V2Segment orc, String where) {
    final sub = orc.field(4).first.parts.any((p) => p.contains('\u0002'));
    final version = message.segments.first.field(12).first.component(1).text;
    final m = RegExp(r'^2\.(\d+)').firstMatch(version ?? '');
    final upTo27 = m == null || int.parse(m[1]!) <= 7;
    if (!upTo27) return true;
    if (sub) {
      note(
        where,
        'ORC-4 carries subcomponents, which its EI type in version '
        '${version ?? '(none)'} does not have',
        error: true,
      );
    }
    return false;
  }

  /// Whether an assigning authority (HD) names an identifier system.
  /// OpenEvidence 2026-12-24 (N55, N56, N68-N73).
  bool _authorityIsSystem(V2Value? hd) => _authoritySystem(hd) != null;

  /// Whether the authority goes to an assigner Organization: its namespace
  /// ID (HD.1) is a name with no known system (N55, N56 "A namespace name
  /// alone goes to assigner"; a name beside a typed universal ID goes to
  /// both, "Both may be written"), or it names no system at all, as a
  /// universal ID typed DNS or L or untyped. The ruling sends only typed
  /// ISO, UUID and URI IDs to the system; an authority it does not place is
  /// kept as the assigner HL7's organization rows build, not dropped.
  bool _authorityIsOrganization(V2Value? hd) {
    if (hd == null || !hd.isValued) return false;
    final name = hd.component(1).text;
    if (name != null) return _knownAuthority(name) == null;
    return _authoritySystem(hd) == null;
  }

  String? _knownAuthority(String name) =>
      systemForCodingSystem(name) ?? owner.assigningAuthoritySystems[name];

  /// The identifier system an assigning authority (HD) names, or null: a
  /// known name, else a universal ID typed ISO (urn:oid:), UUID (urn:uuid:)
  /// or URI (as sent). OpenEvidence 2026-12-24, N55, N56: "A universal ID
  /// typed ISO, UUID or URI goes to identifier.system"; "The common US
  /// identifier URIs (SSN, NPI) are few enough to list in configuration".
  String? _authoritySystem(V2Value? hd) {
    if (hd == null || !hd.isValued) return null;
    final name = hd.component(1).text;
    final known = name == null ? null : _knownAuthority(name);
    final id = hd.component(2).text;
    if (known != null) {
      if (id != null) {
        note(
          'HD',
          'assigning authority "$name" is known as $known; its '
              'universal ID "$id" is not kept',
        );
      }
      return known;
    }
    if (id == null) return null;
    return switch (hd.component(3).text?.toUpperCase()) {
      'ISO' => 'urn:oid:$id',
      'UUID' => 'urn:uuid:$id',
      'URI' => id,
      _ => null,
    };
  }

  /// HD[uri], used only for an identifier's system from an assigning
  /// authority (CX.4, XCN.9, XON.6). HL7's rows write HD.1 itself, and HD.2
  /// only when HD.1 is empty, so a name beside a typed universal ID would
  /// lose the universal ID the ruling sends to the system
  /// ([_authoritySystem]).
  void _hdSystem(_Target into, V2Value hd, String where) {
    final uri = _authoritySystem(hd);
    if (uri == null) {
      note(
        where,
        'no system known for assigning authority "${hd.leaves.join('&')}"',
      );
      return;
    }
    if (into is _SlotTarget) {
      _put(into, uri, where);
    } else {
      note(where, 'a system "$uri" with no element to hold it');
    }
  }

  /// PRT-10 as a UDI carrier. OpenEvidence 2026-12-24 (N44): "A UDI can
  /// often be recognized by its prefix, such as "(01)" for GS1 or "+" for
  /// HIBCC, or by its assigning authority. Use udiCarrier then."
  static bool _isUdiCarrier(V2Value? v) {
    final t = v?.text;
    if (t == null) return false;
    return t.startsWith('(01)') || t.startsWith('+') || _udiAuthority(v!);
  }

  /// PRT-10 is EI; its assigning authority (EI.2 namespace, EI.3 universal
  /// ID) names a UDI issuer: R4 Device.udiCarrier.issuer (4.0.1 package,
  /// read 2026-12-24) lists the US FDA issuers GS1, HIBCC and ICCBBA, with
  /// NamingSystem URIs http://hl7.org/fhir/NamingSystem/gs1-di, hibcc-dI,
  /// iccbba-blood-di and iccbba-other-di.
  static bool _udiAuthority(V2Value ei) {
    for (final c in [ei.component(2).text, ei.component(3).text]) {
      if (c == null) continue;
      final u = c.toUpperCase();
      if (const {'GS1', 'HIBCC', 'ICCBBA'}.contains(u)) return true;
      if (u.startsWith('HTTP://HL7.ORG/FHIR/NAMINGSYSTEM/') &&
          (u.endsWith('GS1-DI') ||
              u.endsWith('HIBCC-DI') ||
              u.endsWith('ICCBBA-BLOOD-DI') ||
              u.endsWith('ICCBBA-OTHER-DI'))) {
        return true;
      }
    }
    return false;
  }

  /// TQ.3 as a value and UCUM unit, or null. HL7 v2.5.1 Chapter 2A,
  /// 2.A.1.76.3 Duration component (read 2026-12-24 at hl7.eu ch02a.html):
  /// S seconds, M minutes, H hours, D days, W weeks, L months, each followed
  /// by the count; X (times) and T (until a total) are not durations, and
  /// INDEF has no length. OpenEvidence 2026-12-24 (N64-N66): parse "D5"
  /// style values.
  static (int, String)? _tq3Duration(V2Value? v) => _durationOf(v?.text);

  static (int, String)? _durationOf(String? text) {
    final m = RegExp(r'^([SMHDWL])(\d+)$').firstMatch(text ?? '');
    if (m == null) return null;
    const ucum = {
      'S': 's', 'M': 'min', 'H': 'h', 'D': 'd', 'W': 'wk', 'L': 'mo', //
    };
    return (int.parse(m[2]!), ucum[m[1]]!);
  }

  /// The US Core race or ethnicity extension (US Core 3.0.0,
  /// StructureDefinition us-core-race and us-core-ethnicity, read 2026-12-24
  /// in hl7.fhir.us.core#3.0.0): an `ombCategory` Coding for each OMB code,
  /// a `detailed` Coding for each other CDC race and ethnicity code (urn:oid
  /// 2.16.840.1.113883.6.238), and the required `text`. The narrative rows
  /// name this extension for the United States.
  void _usCore(
    _Ctx ctx,
    V2Value? value,
    _Target? target,
    String name,
    Set<String> omb,
    String where,
  ) {
    if (value == null || target is! _NodeTarget) return;
    const cdcrec = 'urn:oid:2.16.840.1.113883.6.238';
    // The field's repetitions, not just the one this row is applied to.
    final field = _fieldNumber(where.split(' ').last);
    final reps = field == null ? [value] : ctx.segment.field(field);
    final codings = <(String, String, String?)>[]; // slice, code, display
    final texts = <String>[];
    for (final r in reps) {
      var code = r.component(1).text;
      var display = r.component(2).text;
      final system = r.component(3).text;
      if (display != null) texts.add(display);
      if (code == null) continue;
      if (system == 'HL70189' && hl70189ToCdcrec.containsKey(code)) {
        (code, display) = hl70189ToCdcrec[code]!;
      }
      final uri = system == null ? null : systemForCodingSystem(system);
      // HL7 table 0005 (race) carries CDC race and ethnicity codes; a code
      // must still have their form (2106-3) to be one.
      final isCdcrec =
          (uri == cdcrec || system == 'HL70005' || system == 'HL70189') &&
          RegExp(r'^\d{4}-\d$').hasMatch(code);
      if (!isCdcrec) {
        note(
          where,
          '$name: "$code" ($system) is not a CDC race and ethnicity code; '
          'kept as text only',
        );
        continue;
      }
      codings.add((
        omb.contains(code) ? 'ombCategory' : 'detailed',
        code,
        display,
      ));
    }
    if (codings.isEmpty && texts.isEmpty) return;
    final node = target.node;
    final ext = entryFor(node, 'extension', ('us-core', name), repeats: true);
    final e = (ext.value ??= FNode(FhirScope.root('Extension'))) as FNode;
    entryFor(e, 'url', 0, repeats: false).value =
        'http://hl7.org/fhir/us/core/StructureDefinition/$name';
    var i = 0;
    void sub(String url, String field, Object v) {
      final s = entryFor(e, 'extension', i++, repeats: true);
      final n = FNode(FhirScope.root('Extension'));
      s.value = n;
      entryFor(n, 'url', 0, repeats: false).value = url;
      entryFor(n, field, 0, repeats: false).value = v;
    }

    for (final (slice, code, display) in codings) {
      final c = FNode(FhirScope.root('Coding'));
      entryFor(c, 'system', 0, repeats: false).value = cdcrec;
      entryFor(c, 'code', 0, repeats: false).value = code;
      if (display != null) {
        entryFor(c, 'display', 0, repeats: false).value = display;
      }
      sub(slice, 'valueCoding', c);
    }
    // The required text: what was sent, else each code's display (the
    // crosswalk's for HL70189 H and N, OpenEvidence A3), else the code.
    sub(
      'text',
      'valueString',
      texts.isNotEmpty
          ? texts.join(', ')
          : codings.map((c) => c.$3 ?? c.$2).join(', '),
    );
  }

  // ---------------------------------------------------------------- lookups

  FieldMap? _fieldMap(Map<String, FieldMap> maps, String name) =>
      maps[name] ?? maps[_folded[_fold(name)] ?? ''] ?? _findFolded(maps, name);

  static final Map<String, String> _folded = {};

  FieldMap? _findFolded(Map<String, FieldMap> maps, String name) {
    final f = _fold(name);
    for (final k in maps.keys) {
      if (_fold(k) == f) {
        _folded[f] = k;
        return maps[k];
      }
    }
    return null;
  }

  VocabMap? _vocabMap(String name, String where) {
    final m = hl7VocabMaps[name];
    if (m != null) return m;
    final f = _fold(name);
    for (final k in hl7VocabMaps.keys) {
      if (_fold(k) == f) return hl7VocabMaps[k];
    }
    note(where, 'no vocabulary map $name');
    return null;
  }

  /// HL7's converter matches map names ignoring case, spaces and `/`
  /// (ConverterMap and ConceptMapConverter.getLinkFromName, read
  /// 2026-12-23); tool/generate_maps.dart links the same way.
  static String _fold(String s) =>
      s.toLowerCase().replaceAll(RegExp(r'[\s/]'), '');

  // ---------------------------------------------------------------- output

  static Map<String, List<String>>? _requiredIndex;

  /// Required children (min 1) of each element path, from the R4 table.
  static Map<String, List<String>> get _required => _requiredIndex ??= () {
    final out = <String, List<String>>{};
    for (final MapEntry(:key, :value) in fhirR4Elements.entries) {
      if (value.min < 1) continue;
      final dot = key.lastIndexOf('.');
      (out[key.substring(0, dot)] ??= []).add(key.substring(dot + 1));
    }
    return out;
  }();

  /// An extension no row gave a url has no meaning (XAD[Address] XAD.7
  /// writes `extension[2].uri`, a typing slip with no url to put right), so
  /// it is removed and reported.
  void _dropUrlLessExtensions(FNode node, String where) {
    for (final MapEntry(key: name, value: list) in node.children.entries) {
      for (final e in list) {
        final v = e.value;
        if (v is! FNode) continue;
        if ((name == 'extension' || name == 'modifierExtension') &&
            !v.isEmpty) {
          bool has(String k) => v.children[k]?.any((x) => !x.isEmpty) ?? false;
          final hasValue = v.children.keys.any(
            (k) => k.startsWith('value') && has(k),
          );
          // R4 Extension: a url always, and ext-1, read 2026-12-24 from the
          // 4.0.1 StructureDefinition-Extension: "Must have either
          // extensions or value[x], not both".
          if (hasValue && has('extension')) {
            note(where, 'an extension with both a value and extensions');
          }
          if (!has('url') || (!hasValue && !has('extension'))) {
            note(
              where,
              'an extension with no ${has('url') ? 'value' : 'url'} is not '
              'written: ${nodeToJson(v)}',
            );
            e.value = null;
            continue;
          }
        }
        _dropUrlLessExtensions(v, where);
      }
    }
  }

  /// Reports every required element (min 1 in R4) the maps left empty in a
  /// written object: the output is still produced, and the issue says what
  /// a FHIR validator would refuse.
  void _checkRequired(FNode node, String where) {
    for (final name in _required[node.scope.prefix] ?? const <String>[]) {
      final present = name.endsWith('[x]')
          ? node.children.entries.any(
              (e) =>
                  e.key.startsWith(name.substring(0, name.length - 3)) &&
                  e.value.any((x) => !x.isEmpty),
            )
          : (node.children[name]?.any((x) => !x.isEmpty) ?? false) ||
                (node.children['_$name']?.any((x) => !x.isEmpty) ?? false);
      if (!present) {
        note(
          where,
          '${node.scope.prefix}.$name is required and no map row wrote it',
        );
      }
    }
    for (final list in node.children.values) {
      for (final e in list) {
        final v = e.value;
        if (v is FNode && !v.isEmpty) _checkRequired(v, where);
      }
    }
  }

  /// Resources of one type whose content is the same, references included,
  /// become one: the others stand in for the first. Implementation
  /// Considerations ("Common References", read 2026-12-24) strongly
  /// encourages reuse, with MSH-4's Organization referenced from both the
  /// MessageHeader and the Provenance as its example, and asks for
  /// deduplication on identifiers, name and credentials; the HL7 VXU message
  /// map's PRT note asks that the system "be certain that it's the same
  /// person". Identical content is that certainty; nothing less is merged.
  /// OpenEvidence 2026-12-24 (A9) adds two limits: a Practitioner merges
  /// only when it carries an identifier with its assigning authority (an
  /// identifier with a system or an assigner), since "Two identical names
  /// without an identifier are not proof of one person"; and an
  /// Immunization never merges, since "Two half-volume doses given the same
  /// day can count as one full dose, so both records matter".
  /// Repeated until nothing changes, since merging two resources can make
  /// the ones referring to them identical.
  void _mergeDuplicates() {
    for (var changed = true; changed;) {
      changed = false;
      final first = <String, FResource>{};
      for (final r in resources) {
        if (r.standIn != null || r.node.isEmpty) continue;
        if (r.type == 'Immunization') continue;
        if (r.type == 'Practitioner' && !_hasAuthoritativeId(r.node)) continue;
        final key = '${r.type} ${jsonEncode(nodeToJson(r.node))}';
        final seen = first[key];
        if (seen == null) {
          first[key] = r;
        } else {
          r.standIn = seen;
          changed = true;
        }
      }
    }
  }

  /// OpenEvidence 2026-12-24 (N5): write the Encounter "if the required
  /// Encounter status and class can be filled"; otherwise omit it. Clearing
  /// a resource drops it and every reference to it (fhir_tree.dart).
  void _dropIncompleteEncounters() {
    for (final r in resources) {
      if (r.type != 'Encounter' || r.node.isEmpty) continue;
      bool has(String k) => r.node.children[k]?.any((e) => !e.isEmpty) ?? false;
      if (has('status') && has('class')) continue;
      note(
        'Encounter/${r.id}',
        'no Encounter: ${has('status') ? 'class' : 'status'} cannot be filled',
      );
      r.node.children.clear();
    }
  }

  static bool _hasAuthoritativeId(FNode node) =>
      node.children['identifier']?.any((e) {
        final v = e.value;
        if (v is! FNode || v.isEmpty) return false;
        bool has(String k) => v.children[k]?.any((x) => !x.isEmpty) ?? false;
        return has('value') && (has('system') || has('assigner'));
      }) ??
      false;

  Map<String, Object?> _bundleJson() {
    // OpenEvidence 2026-12-24 (A4): "A default inferred from the field
    // should not override an explicit CP. With XTN-2 empty, write mobile."
    // An explicit XTN-2 wins. PID-13's "home" and PID-14's "work" are such
    // defaults (written only IF PID-13.2 IS NOT VALUED).
    for (final cp in _cellular) {
      if (_explicitUse.contains(cp)) continue;
      entryFor(cp, 'use', 0, repeats: false).value = 'mobile';
    }
    for (final r in resources) {
      _dropUrlLessExtensions(r.node, '${r.type}/${r.id}');
    }
    _dropIncompleteEncounters();
    _mergeDuplicates();
    for (final r in resources) {
      if (r.standIn == null && !r.node.isEmpty) {
        _checkRequired(r.node, '${r.type}/${r.id}');
      }
    }
    final body = nodeToJson(bundle.node);
    return {
      'resourceType': 'Bundle',
      'id': bundle.id,
      ...body,
      'entry': [
        for (final r in resources)
          if (r.standIn == null && !r.node.isEmpty)
            {
              'fullUrl': r.fullUrl,
              'resource': {
                'resourceType': r.type,
                'id': r.id,
                ...nodeToJson(r.node),
              },
            },
      ],
    };
  }
}

/// What a condition or assignment reads: the segment being mapped, and the
/// value a row maps from (`self`) with its data type name.
class _Ctx implements ConditionContext {
  new(
    this.run,
    this.segment,
    this.self,
    this.selfType, {
    this.own,
    this.occurrence,
  });

  /// The segment occurrence a message row is applied to.
  final Occurrence? occurrence;

  final _Run run;
  final V2Segment segment;
  final V2Value? self;
  final String? selfType;

  /// In a data type map, the component the row maps: a bare `IF NOT VALUED`
  /// on HD.3 asks about HD.3, while `HD-3` names it from the whole value.
  final V2Value? own;

  @override
  List<List<String>> repetitions(V2Ref ref) {
    final name = ref.name;
    if (name == null && ref.path.isEmpty && own != null) {
      return [own!.leaves];
    }
    List<V2Value> reps;
    List<int> path;
    if (name == null || name == selfType) {
      final s = self;
      if (s == null) return const [];
      reps = [s];
      path = ref.path;
    } else {
      final seg = name == segment.name
          ? segment
          : run.message.segments.where((s) => s.name == name).firstOrNull;
      if (seg == null || ref.path.isEmpty) return const [];
      reps = seg.field(ref.path.first);
      path = ref.path.sublist(1);
    }
    return [
      for (final r in reps)
        path.fold<V2Value>(r, (v, n) => v.component(n)).leaves,
    ];
  }

  @override
  bool inExternalSet(String url, String value) => false;
}

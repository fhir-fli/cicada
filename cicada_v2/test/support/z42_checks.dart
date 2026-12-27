/// Checks an RSP Z42 against the rules CDC's guide (HL7 Version 2.5.1
/// Implementation Guide for Immunization Messaging, Release 1.5, 2018 update)
/// states for it, read 2026-12-27 in the guide's text, verbatim:
/// - IZ-20: "The Value of OBX-1 (Set ID-OBX) SHALL be valued sequentially
///   starting with the value "1" within a message"; OBX-1's definition adds
///   that "the Set ID is also allowed to restart within a message, between
///   order groups".
/// - Appendix B, Important note 2: "The observation Sub-ID must be unique for
///   each related set of observations under a given vaccine order group",
///   and it "holds to one value for each related set of observations under
///   the vaccine group OBX".
/// - IZ-45: "If RXA-20 is valued "NA" or "RE" then ORC-3.1 SHALL be valued
///   "9999"".
/// - IZ-31 and IZ-47 (read 2026-12-27 in the guide's text, chapter 5 RXA,
///   verbatim): "If RXA-20 is valued "CP" or "PA" then RXA-9.1 (admin notes)
///   SHALL be valued one of the codes listed in NIP001 in the first
///   occurrence"; "If RXA-20 is NOT valued "CP" or "PA" then the first
///   occurrence of RXA-9.1 (admin notes) SHALL be empty". RXA-9's definition,
///   same place: "the third shall contain the name of the code system.
///   (NIP001)".
/// - Dates (RXA-3, RXA-4, OBX-14, and OBX-5 of a DT OBX) are DTM: YYYY,
///   then optionally MM, DD, HH, MM, SS, and a zone (HL7 v2.5.1 Chapter 2,
///   2.A.22), and name a real day.
/// - Codes (OBX-3, CE OBX-5, RXA-5, QPD-1, MSH-21 components 1 and 3) carry
///   no surrounding space: " Z44" is not code Z44, and "CVX " is not a
///   coding system in table 0396.
///
/// The checker is proved on CDC's own example first, where it must find
/// exactly the defects listed in test/cdc_z42_example_test.dart.
library;

/// NIP001, Immunization information source: 00 to 08 (the guide's table).
const _nip001 = {'00', '01', '02', '03', '04', '05', '06', '07', '08'};

/// Each defect as "SEGMENT[index] rule: detail", index counting segments
/// from 1.
List<String> z42Defects(String text) {
  final defects = <String>[];
  final segments = [
    for (final s in text.split(RegExp('\r\n?|\n')))
      if (s.isNotEmpty) s.split('|'),
  ];
  String f(List<String> s, int n) {
    // MSH-1 is the field separator itself, so MSH-n is element n - 1.
    final i = s.first == 'MSH' ? n - 1 : n;
    return i < s.length ? s[i] : '';
  }

  void codes(List<String> s, int n, String where) {
    for (final rep in f(s, n).split('~')) {
      final c = rep.split('^');
      for (final i in [0, 2]) {
        if (i < c.length && c[i] != c[i].trim()) {
          defects.add('$where code: component ${i + 1} is "${c[i]}"');
        }
      }
    }
  }

  void date(String value, String where) {
    if (value.isEmpty) return;
    final m = RegExp(
      r'^(\d{4})(?:(\d{2})(?:(\d{2})(?:(\d{2})(?:(\d{2})(?:(\d{2})(?:\.\d{1,4})?)?)?)?)?)?([+-]\d{4})?$',
    ).firstMatch(value);
    if (m == null) {
      defects.add('$where date: "$value" is not DTM');
      return;
    }
    final y = int.parse(m[1]!);
    final mo = m[2] == null ? 1 : int.parse(m[2]!);
    final d = m[3] == null ? 1 : int.parse(m[3]!);
    final real = DateTime.utc(y, mo, d);
    if (mo < 1 || mo > 12 || real.month != mo || real.day != d) {
      defects.add('$where date: "$value" names no real day');
    }
  }

  var expectedSet = 1;
  var group = 0;
  String? rxa20;
  String? orc3;
  // Sub-IDs of the sets in the current order group, and the open set's.
  final subIds = <String>{};
  String? openSubId;
  var index = 0;
  for (final s in segments) {
    index++;
    final where = '${s.first}[$index]';
    switch (s.first) {
      case 'MSH':
        codes(s, 21, where);
      case 'QPD':
        codes(s, 1, where);
      case 'ORC':
        group++;
        orc3 = f(s, 3).split('^').first;
        subIds.clear();
        openSubId = null;
      case 'RXA':
        date(f(s, 3).split('^').first, '$where RXA-3');
        date(f(s, 4).split('^').first, '$where RXA-4');
        codes(s, 5, where);
        for (final n in [20, 21]) {
          if (f(s, n) != f(s, n).trim()) {
            defects.add('$where code: RXA-$n is "${f(s, n)}"');
          }
        }
        rxa20 = f(s, 20).trim();
        if ((rxa20 == 'NA' || rxa20 == 'RE') && orc3 != '9999') {
          defects.add('$where IZ-45: RXA-20 $rxa20 with ORC-3.1 "$orc3"');
        }
        // RXA-9's first repetition is the information source.
        final rxa9 = f(s, 9).split('~').first.split('^');
        final given = rxa20 == 'CP' || rxa20 == 'PA';
        if (given && !_nip001.contains(rxa9.first)) {
          defects.add(
            '$where IZ-31: RXA-9.1 is "${rxa9.first}" with RXA-20 $rxa20',
          );
        }
        if (!given && rxa9.first.isNotEmpty) {
          defects.add(
            '$where IZ-47: RXA-9.1 is "${rxa9.first}" with RXA-20 $rxa20',
          );
        }
        if (rxa9.first.isNotEmpty && (rxa9.length < 3 || rxa9[2] != 'NIP001')) {
          defects.add(
            '$where RXA-9: code system "${rxa9.length < 3 ? '' : rxa9[2]}", '
            'not NIP001',
          );
        }
      case 'OBX':
        final setId = int.tryParse(f(s, 1));
        if (setId != expectedSet && !(setId == 1 && openSubId == null)) {
          defects.add('$where IZ-20: set ID ${f(s, 1)}, expected $expectedSet');
        }
        expectedSet = (setId ?? expectedSet) + 1;
        codes(s, 3, where);
        if (f(s, 2) == 'CE') codes(s, 5, where);
        if (f(s, 2) == 'DT') date(f(s, 5), '$where OBX-5');
        date(f(s, 14), '$where OBX-14');
        final code = f(s, 3).split('^').first;
        final sub = f(s, 4);
        if (code == '30956-7' || code == '38890-0') {
          if (!subIds.add(sub)) {
            defects.add(
              '$where sub-ID: $sub opens a second set in group $group',
            );
          }
          openSubId = sub;
        } else if (openSubId != null && sub != openSubId) {
          defects.add('$where sub-ID: $sub in the set opened with $openSubId');
        }
    }
  }
  return defects;
}

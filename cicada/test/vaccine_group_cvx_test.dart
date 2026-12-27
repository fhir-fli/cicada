import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:test/test.dart';

/// CDC's "CVX for Vaccine Group" table (IIS standards, rpt=vg; file
/// https://www2a.cdc.gov/vaccines/iis/iisstandards/downloads/VG.txt,
/// downloaded 2026-12-27 to test/cdc_tables/VG.txt). Columns: CVX short
/// description | CVX | status | vaccine group name | CVX for the group.
Map<String, String> _cdcGroupCvx() {
  final out = <String, String>{};
  for (final line in File('test/cdc_tables/VG.txt').readAsLinesSync()) {
    final p = [for (final x in line.split('|')) x.trim()];
    if (p.length >= 5 && p[4].isNotEmpty) out[p[1]] = p[4];
  }
  return out;
}

void main() {
  final cdc = _cdcGroupCvx();

  test('the table read has every CVX listed', () {
    // 317 is chikungunya's own code and its group's.
    expect(cdc['317'], '317');
    expect(cdc['329'], '317');
    expect(cdc.length, greaterThan(200));
  });

  test('every CDSi vaccine group has a group CVX', () {
    final groups = {
      for (final g in scheduleSupportingData.vaccineGroups!.vaccineGroup!)
        g.name!,
    };
    expect(groups, hasLength(26));
    expect(vaccineGroupCvx.keys.toSet(), groups);
  });

  test("each group CVX carries that group's antigens, and only those", () {
    // A swap between two groups passes the test below (each code is still
    // a group code); here CDSi's own maps tell the groups apart.
    final antigensOf = {
      for (final m
          in scheduleSupportingData.vaccineGroupToAntigenMap!.vaccineGroupMap!)
        m.name!: m.antigen!.toSet(),
    };
    for (final MapEntry(key: group, value: (cvx, _))
        in vaccineGroupCvx.entries) {
      final carried = antigensFromCvx(cvx).toSet();
      expect(carried, isNotEmpty, reason: '$group $cvx');
      expect(
        antigensOf[group]!.containsAll(carried),
        isTrue,
        reason: '$group $cvx carries $carried',
      );
    }
  });

  test("each is CDC's group CVX for that code", () {
    for (final MapEntry(key: group, value: (cvx, _))
        in vaccineGroupCvx.entries) {
      expect(cdc[cvx], cvx, reason: '$group $cvx');
    }
  });
}

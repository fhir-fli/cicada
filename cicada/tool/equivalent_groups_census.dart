// ignore_for_file: avoid_print, lines_longer_than_80_chars
// A command-line tool: it prints its table, and the rows are kept whole.
// Lists every series group of every CDC antigen with the "Equivalent Series
// Groups" value its series carry, and prints which groups Table 8-14 would
// treat as equivalent under two readings of that field:
//   NAMED: a series' value names the series group its group is equivalent to.
//   SAME:  two groups are equivalent when their series carry the same value.
//
//   dart run tool/equivalent_groups_census.dart
import 'package:cicada/cicada.dart';

void main() {
  var differ = 0;
  for (final entry in antigenSupportingDataMap.entries) {
    final byGroup = <String, List<Series>>{};
    for (final s in entry.value.series ?? const <Series>[]) {
      (byGroup[s.selectSeries?.seriesGroup ?? '?'] ??= []).add(s);
    }
    if (byGroup.values.every(
      (l) => l.every((s) => s.equivalentSeriesGroups == null),
    )) {
      continue;
    }
    print('== ${entry.key}');
    final value = <String, Set<String>>{};
    byGroup.forEach((g, list) {
      value[g] = {
        for (final s in list)
          if (s.equivalentSeriesGroups != null &&
              s.equivalentSeriesGroups != EquivalentSeriesGroups.none)
            s.equivalentSeriesGroups!.toJson(),
      };
      for (final s in list) {
        print(
          '  group $g  ${s.seriesType}  equivalent='
          '${s.equivalentSeriesGroups?.toJson() ?? '-'}  "${s.seriesName}"',
        );
      }
    });
    for (final a in byGroup.keys) {
      for (final b in byGroup.keys) {
        if (a.compareTo(b) >= 0) continue;
        final named = value[a]!.contains(b) || value[b]!.contains(a);
        final same =
            value[a]!.isNotEmpty &&
            value[b]!.isNotEmpty &&
            value[a]!.first == value[b]!.first;
        if (named != same) differ++;
        print(
          '  pair $a-$b  NAMED=$named  SAME=$same'
          '${named != same ? '   <-- readings differ' : ''}',
        );
      }
    }
  }
  print('pairs where the readings differ: $differ');
}

// Rewrites the WHO antigen workbooks in CDC's CDSi 4.65 layout, and proves
// the round trip before touching anything.
//
//   dart run lib/write_who_workbooks.dart          # WHO: write to results/, compare
//   dart run lib/write_who_workbooks.dart --apply  # ... and replace lib/WHO/antigen
//   dart run lib/write_who_workbooks.dart --cdc    # round-trip CDC's 30 into results/
//   dart run lib/write_who_workbooks.dart --from-json   # write lib/WHO from
//       the model in lib/generated_files/who/*.json, after an edit to it
//   ... --schedule [--cdc] [--apply]   # the same for the 5 schedule workbooks
//
// For every workbook: parse it (AntigenSheetParser), write the model through
// AntigenWorkbookWriter, parse the written file, and diff the two models as
// JSON. --cdc never replaces CDC's files; it exists because CDC's workbooks
// carry contraindications, immunity, indications and conditional skips that
// the WHO ones do not, so they are the real test of the writer.
// Results go to results/<mode>_roundtrip.tsv, one row per workbook as it
// finishes; exit code is non-zero if any workbook differs.
import 'dart:convert';
import 'dart:io';

import 'package:cicada/cicada.dart';
import 'package:cicada_generator/antigen_sheet_parser.dart';
import 'package:cicada_generator/antigen_workbook_writer.dart';
import 'package:cicada_generator/json_diff.dart';
import 'package:cicada_generator/repo_root.dart';
import 'package:cicada_generator/schedule_sheet_parser.dart';
import 'package:cicada_generator/schedule_workbook_writer.dart';

Future<void> main(List<String> args) async {
  if (args.contains('--from-json')) {
    _fromJson();
    return;
  }
  if (args.contains('--schedule')) {
    _schedule(args);
    return;
  }
  final cdc = args.contains('--cdc');
  final apply = args.contains('--apply') && !cdc;
  final Directory sourceDir;
  if (cdc) {
    final version = Directory(repoPath('cicada_generator/lib'))
        .listSync()
        .whereType<Directory>()
        .firstWhere((d) => d.path.split('/').last.startsWith('Version_'));
    sourceDir = Directory('${version.path}/Excel');
  } else {
    sourceDir = Directory(repoPath('cicada_generator/lib/WHO/antigen'));
  }
  final mode = cdc ? 'cdc' : 'who';
  final outDir = Directory(
    repoPath('cicada_generator/results/${mode}_roundtrip'),
  )..createSync(recursive: true);
  final tsv = File(
    repoPath('cicada_generator/results/${mode}_roundtrip.tsv'),
  ).openWrite()..writeln('workbook\tstatus\tdifferences\tfirst');
  final parser = AntigenSheetParser();
  final writer = AntigenWorkbookWriter();
  var failures = 0;

  final files =
      sourceDir
          .listSync()
          .whereType<File>()
          .where(
            (f) =>
                f.path.endsWith('.xlsx') &&
                (!cdc || f.path.contains('AntigenSupportingData')),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  for (final xlsx in files) {
    final name = xlsx.path.split('/').last;
    final written = File('${outDir.path}/$name');
    String status;
    var diffs = <String>[];
    try {
      final before = parser.parseFile(xlsx.path);
      written.writeAsBytesSync(writer.write(before).encode()!);
      final after = parser.parseFile(written.path);
      diffs = jsonDiff(before.toJson(), after.toJson());
      status = diffs.isEmpty ? 'MATCH' : 'DIFFERS';
    } on Object catch (e, st) {
      // Every failure is recorded per workbook; the run itself goes on.
      status = 'FAILED: $e';
      stdout.writeln(st.toString().split('\n').take(4).join('\n'));
    }
    if (status != 'MATCH') failures++;
    tsv.writeln(
      '$name\t$status\t${diffs.length}\t${diffs.isEmpty ? '' : diffs.first}',
    );
    stdout.writeln(
      '$name: $status${diffs.isEmpty ? '' : ' (${diffs.length})'}',
    );
    for (final d in diffs.take(6)) {
      stdout.writeln('    $d');
    }
    if (apply && status == 'MATCH') {
      written.copySync(xlsx.path);
    }
  }
  await tsv.close();
  stdout.writeln(
    '${files.length} workbooks, $failures not round-tripping'
    '${apply ? ', matching ones replaced in ${sourceDir.path}' : ''}.',
  );
  exit(failures == 0 ? 0 : 1);
}

/// Writes every WHO workbook from the JSON model, then parses each back and
/// compares. Nothing is replaced unless all of them match.
void _fromJson() {
  Map<String, dynamic> read(File f) =>
      json.decode(f.readAsStringSync()) as Map<String, dynamic>;
  final jsonDir = Directory(
    repoPath('cicada_generator/lib/generated_files/who'),
  );
  final outDir = Directory(repoPath('cicada_generator/results/who_from_json'))
    ..createSync(recursive: true);
  final replace = <String, String>{};
  var failures = 0;
  void check(String name, List<String> diffs) {
    if (diffs.isNotEmpty) failures++;
    stdout.writeln('$name: ${diffs.isEmpty ? 'MATCH' : diffs.take(5)}');
  }

  final files = jsonDir.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final f in files) {
    final stem = f.path.split('/').last.replaceAll('.json', '');
    if (stem == 'schedule_supporting_data') {
      final data = ScheduleSupportingData.fromJson(read(f));
      var after = ScheduleSupportingData();
      for (final e in ScheduleWorkbookWriter().write(data).entries) {
        final path = '${outDir.path}/WHO ${e.key}.xlsx';
        File(path).writeAsBytesSync(e.value.encode()!);
        after = ScheduleSheetParser().parseFile(path, after);
        replace[path] = repoPath(
          'cicada_generator/lib/WHO/schedule/WHO ${e.key}.xlsx',
        );
      }
      check(stem, jsonDiff(data.toJson(), after.toJson()));
    } else {
      final data = AntigenSupportingData.fromJson(read(f));
      final path = '${outDir.path}/$stem.xlsx';
      File(path)
          .writeAsBytesSync(AntigenWorkbookWriter().write(data).encode()!);
      check(
        stem,
        jsonDiff(data.toJson(), AntigenSheetParser().parseFile(path).toJson()),
      );
      replace[path] = repoPath('cicada_generator/lib/WHO/antigen/$stem.xlsx');
    }
  }
  if (failures == 0) {
    replace.forEach((from, to) => File(from).copySync(to));
    stdout.writeln('replaced ${replace.length} workbooks.');
  }
  exit(failures == 0 ? 0 : 1);
}

/// The five schedule workbooks: parse them into one model, write the five
/// again through ScheduleWorkbookWriter, parse those, compare.
void _schedule(List<String> args) {
  final cdc = args.contains('--cdc');
  final apply = args.contains('--apply') && !cdc;
  final Directory sourceDir;
  if (cdc) {
    final version = Directory(repoPath('cicada_generator/lib'))
        .listSync()
        .whereType<Directory>()
        .firstWhere((d) => d.path.split('/').last.startsWith('Version_'));
    sourceDir = Directory('${version.path}/Excel');
  } else {
    sourceDir = Directory(repoPath('cicada_generator/lib/WHO/schedule'));
  }
  final mode = cdc ? 'cdc' : 'who';
  final outDir = Directory(
    repoPath('cicada_generator/results/${mode}_schedule_roundtrip'),
  )..createSync(recursive: true);
  final parser = ScheduleSheetParser();
  final files =
      sourceDir
          .listSync()
          .whereType<File>()
          .where(
            (f) =>
                f.path.endsWith('.xlsx') &&
                (!cdc || f.path.contains('ScheduleSupportingData')),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  var before = ScheduleSupportingData();
  for (final f in files) {
    before = parser.parseFile(f.path, before);
  }
  final written = ScheduleWorkbookWriter().write(before);
  final prefix = cdc ? 'ScheduleSupportingData- ' : 'WHO ';
  final suffix = cdc ? '-508.xlsx' : '.xlsx';
  var after = ScheduleSupportingData();
  final paths = <String, String>{};
  for (final e in written.entries) {
    final path = '${outDir.path}/$prefix${e.key}$suffix';
    File(path).writeAsBytesSync(e.value.encode()!);
    paths[e.key] = path;
  }
  for (final path in paths.values.toList()..sort()) {
    after = parser.parseFile(path, after);
  }
  final diffs = jsonDiff(before.toJson(), after.toJson());
  final tsv =
      File(repoPath('cicada_generator/results/${mode}_schedule_roundtrip.tsv'))
        ..writeAsStringSync(
          'workbooks\tstatus\tdifferences\tfirst\n'
          '${files.length}\t${diffs.isEmpty ? 'MATCH' : 'DIFFERS'}\t'
          '${diffs.length}\t${diffs.isEmpty ? '' : diffs.first}\n',
        );
  stdout.writeln(
    '${files.length} schedule workbooks: '
    '${diffs.isEmpty ? 'MATCH' : 'DIFFERS (${diffs.length})'}',
  );
  for (final d in diffs.take(12)) {
    stdout.writeln('    $d');
  }
  if (apply && diffs.isEmpty) {
    for (final e in paths.entries) {
      File(e.value).copySync('${sourceDir.path}/$prefix${e.key}$suffix');
    }
    stdout.writeln('replaced ${paths.length} workbooks in ${sourceDir.path}');
  }
  stdout.writeln(tsv.path);
  exit(diffs.isEmpty ? 0 : 1);
}

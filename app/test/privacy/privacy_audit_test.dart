import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:owdio/src/core/storage/session_csv.dart';
import 'package:owdio/src/core/storage/session_stats.dart';
import 'package:owdio/src/core/sync/sync_payload.dart';

import '../src/core/sync/sync_payload_test.dart' as payload_fixtures;

/// Audio file extensions that must never appear as path literals in `lib/`.
const _audioExtensions = [
  'wav',
  'm4a',
  'mp3',
  'aac',
  'pcm',
  'ogg',
  'opus',
  'flac',
];

/// Files allowed to write bytes/strings to disk, with exact call counts.
/// A debug PCM write changes these counts and fails the audit: the fix is
/// to delete the write, not to extend this map.
const _allowedWrites = <String, int>{
  'lib/src/features/sessions/share_csv.dart': 1, // CSV share-sheet temp file
};

/// Longest numeric list the sync schema can legitimately hold.
/// Levels bucket per minute, so 20k entries is two weeks of metering;
/// anything longer is audio-shaped (16 kHz mono hits this in 1.3 s).
const _maxNumericRun = 20000;

/// Resolves the app package root from this test's own location.
Directory _packageRoot() {
  var dir = File(Platform.script.toFilePath()).parent;
  while (dir.path != dir.parent.path) {
    if (File('${dir.path}/pubspec.yaml').existsSync()) {
      return dir;
    }
    dir = dir.parent;
  }
  return Directory.current;
}

/// Lines of [file] with `//` and `/* */` comments stripped.
List<String> _codeLines(File file) {
  var text = file.readAsStringSync();
  text = text.replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '');
  return [
    for (final line in text.split('\n'))
      if (!line.trimLeft().startsWith('//')) line,
  ];
}

/// Offending `path:line` hits for audio-extension literals under `lib/`.
List<String> _audioLiteralHits(Directory lib) {
  final pattern = RegExp(
    "\\.(${_audioExtensions.join('|')})(['\"\\\\/]|\\\$)",
  );
  final hits = <String>[];
  for (final entity in lib.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    final lines = _codeLines(entity);
    for (var i = 0; i < lines.length; i++) {
      if (pattern.hasMatch(lines[i])) {
        hits.add('${entity.path}:${i + 1}');
      }
    }
  }
  return hits;
}

/// Counts of file-write calls per lib-relative path.
Map<String, int> _writeCounts(Directory root) {
  final pattern = RegExp(
    r'\.(writeAsBytesSync|writeAsBytes|writeAsStringSync|writeAsString|writeFromSync|writeFrom|openWrite)\s*\(',
  );
  final counts = <String, int>{};
  final lib = Directory('${root.path}/lib');
  for (final entity in lib.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) {
      continue;
    }
    var n = 0;
    for (final line in _codeLines(entity)) {
      n += pattern.allMatches(line).length;
    }
    if (n > 0) {
      counts[entity.path.substring(root.path.length + 1)] = n;
    }
  }
  return counts;
}

/// Human reasons why [value] looks like audio, empty when clean.
List<String> findAudioBlobs(Object? value, [String path = r'$']) {
  if (value is ByteData || value is TypedData) {
    return ['$path holds ${value.runtimeType}'];
  }
  if (value is List) {
    if (value.length > _maxNumericRun && value.every((e) => e is num)) {
      return ['$path holds ${value.length} numbers'];
    }
    return [
      for (var i = 0; i < value.length; i++)
        ...findAudioBlobs(value[i], '$path[$i]'),
    ];
  }
  if (value is Map) {
    return [
      for (final e in value.entries)
        ...findAudioBlobs(e.value, '$path.${e.key}'),
    ];
  }
  if (value is String &&
      value.length > 1024 &&
      RegExp(r'^[A-Za-z0-9+/=\s]+$').hasMatch(value)) {
    return ['$path holds a ${value.length}-char blob string'];
  }
  return [];
}

void main() {
  test('no audio file literals in lib/', () {
    final lib = Directory('${_packageRoot().path}/lib');
    expect(_audioLiteralHits(lib), isEmpty);
  });

  test('only the CSV share writes files', () {
    expect(_writeCounts(_packageRoot()), _allowedWrites);
  });

  test('no Blob columns in the drift schema', () {
    final schema = File(
      '${_packageRoot().path}/lib/src/core/storage/database.dart',
    ).readAsStringSync();
    expect(schema, isNot(contains('Blob')));
  });

  test('sync payload carries no audio-shaped blobs', () {
    final samples = [
      for (var i = 0; i < 130; i++) payload_fixtures.sample(i, 80 + (i % 10)),
    ];
    final bundle = payload_fixtures.bundleOf(samples);
    final payload = buildSyncPayload(
      bundle: bundle,
      stats: summarizeSession(bundle),
      orgId: 'acme',
      memberKey: 'm1',
    );
    expect(findAudioBlobs(payload), isEmpty);
  });

  test('CSV export carries no audio-shaped rows', () {
    final samples = [
      for (var i = 0; i < 130; i++) payload_fixtures.sample(i, 80 + (i % 10)),
    ];
    final bundle = payload_fixtures.bundleOf(samples);
    final csv = sessionCsv(bundle, summarizeSession(bundle));
    final long = [
      for (final line in csv.split('\n'))
        if (line.length > 2048) line.substring(0, 64),
    ];
    expect(long, isEmpty);
  });

  test('blob detector catches planted audio shapes', () {
    expect(
      findAudioBlobs({
        'levels': List.filled(_maxNumericRun + 1, 0.5),
        'raw': Float32List(16),
        'dump': 'QUJD' * 300,
      }),
      hasLength(3),
    );
  });
}

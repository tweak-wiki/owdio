import 'dart:io';

import 'package:owdio/src/core/storage/database.dart';
import 'package:share_plus/share_plus.dart';

/// Export filename for [session], e.g. `owdio-session-7-2026-11-30.csv`.
String sessionCsvFilename(Session session) {
  final day = session.startedAt.toIso8601String().split('T').first;
  return 'owdio-session-${session.id}-$day.csv';
}

/// Writes [csv] to a temp [filename] and offers it via the share sheet.
Future<void> shareCsvFile(String csv, String filename) async {
  final file = File('${Directory.systemTemp.path}/$filename');
  await file.writeAsString(csv);
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: filename),
  );
}

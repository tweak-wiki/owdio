import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';

/// Renders [bundle] as CSV with a disclaimer header plus the gig tag.
///
/// Comment lines (`# …`) carry the disclaimer, session metadata, and
/// markers; data rows carry one recorded second each.
String sessionCsv(SessionBundle bundle, SessionStats stats) {
  final session = bundle.session;
  final out = StringBuffer()
    ..writeln('# owdio session export v1')
    ..writeln('# Indicative sound levels. Not IEC 61672 compliant.')
    ..writeln('# gig: ${_cell(session.gigTitle ?? '-')}')
    ..writeln(
      '# session: ${session.id},${_stamp(session.startedAt)},'
      '${session.endedAt == null ? 'open' : _stamp(session.endedAt!)},'
      '${stats.duration.inSeconds}s',
    )
    ..writeln(
      '# scale: v${session.scaleVersion}'
      '${session.scaleVersion >= sessionScaleVersion ? '' : ' (predates the SPL scale fix; not comparable)'}',
    )
    ..writeln('# envelopes: ${stats.envelopes.map(_cell).join('; ')}')
    ..writeln(
      '# calibration: ${stats.uncalibratedSeconds} uncalibrated seconds '
      'of ${stats.sampleCount}',
    );
  for (final marker in bundle.markers) {
    out.writeln(
      '# marker +${marker.offsetSeconds}s ${marker.kind} '
      '${_cell(marker.detail)}',
    );
  }
  out.writeln(
    'offset_s,timestamp,instant_db,leq_db,peak_db,'
    'input,anc_mode,calibrated,offset_db',
  );
  for (final sample in bundle.samples) {
    out.writeln(
      [
        sample.offsetSeconds,
        _stamp(session.startedAt.add(Duration(seconds: sample.offsetSeconds))),
        _db(sample.instantA),
        _db(sample.leq),
        _db(sample.peakC),
        _cell(sample.device),
        _cell(sample.ancMode),
        sample.calibrated,
        sample.offsetDb.toStringAsFixed(2),
      ].join(','),
    );
  }
  return out.toString();
}

String _db(double value) => value.isFinite ? value.toStringAsFixed(1) : '-inf';

/// UTC stamp: database datetimes come back in the local zone.
String _stamp(DateTime when) => when.toUtc().toIso8601String();

/// Quotes [value] when it would break the row shape.
String _cell(String value) {
  if (value.contains(RegExp('[",\n]'))) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

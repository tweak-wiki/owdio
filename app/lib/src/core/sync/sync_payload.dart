import 'dart:math';

import 'package:owdio/src/core/dose/dose.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';

/// Payload schema mirrored by the server validator.
const String syncSchemaVersion = 'owdio.sync/v1';

/// Console host (self-hosted per README; #21 adds org auth around it).
const String defaultSyncBaseUrl = 'https://owdio.tweak.wiki';

/// Builds the `owdio.sync/v1` upload payload for [bundle].
///
/// Per-minute levels (energy-mean Leq, max peak), dose, marker events plus
/// derived dose/peak crossings, device/mode metadata, and calibration
/// counts. Derived numbers only — no audio can appear: samples carry no
/// audio to begin with, and the key set is fixed below.
Map<String, Object?> buildSyncPayload({
  required SessionBundle bundle,
  required SessionStats stats,
  required String orgId,
  required String memberKey,
}) {
  final session = bundle.session;
  final samples = bundle.samples;
  String stamp(int offsetSeconds) => session.startedAt
      .add(Duration(seconds: offsetSeconds))
      .toUtc()
      .toIso8601String();

  final levels = <Map<String, Object?>>[];
  for (var start = 0; start < samples.length; start += 60) {
    final minute = samples.sublist(
      start,
      min(start + 60, samples.length),
    );
    var energy = 0.0;
    var finite = 0;
    var peak = double.negativeInfinity;
    for (final sample in minute) {
      if (sample.instantA.isFinite) {
        energy += pow(10, sample.instantA / 10);
        finite++;
      }
      if (sample.peakC.isFinite && sample.peakC > peak) {
        peak = sample.peakC;
      }
    }
    levels.add({
      't': stamp(minute.first.offsetSeconds),
      'leq': finite == 0
          ? double.negativeInfinity
          : 10 * log(energy / finite) / ln10,
      'peak': peak,
      'n': minute.length,
    });
  }

  // Non-finite doubles are not JSON; encode silence floors instead.
  for (final row in levels) {
    for (final key in ['leq', 'peak']) {
      final value = row[key]! as double;
      if (!value.isFinite) {
        row[key] = -120.0;
      }
    }
  }

  final events = <Map<String, Object?>>[
    for (final marker in bundle.markers)
      {
        't': stamp(marker.offsetSeconds),
        'kind': marker.kind,
        'detail': marker.detail,
      },
    ...doseCrossings(samples, stamp),
  ]..sort((a, b) => (a['t']! as String).compareTo(b['t']! as String));

  final envelopes = <String>{};
  final inputs = <String>{};
  for (final sample in samples) {
    envelopes.add('${sample.device} / ${sample.ancMode}');
    inputs.add(sample.device);
  }

  return {
    'schema': syncSchemaVersion,
    'orgId': orgId,
    'memberKey': memberKey,
    'session': {
      'id': session.id,
      'startedAt': session.startedAt.toUtc().toIso8601String(),
      'endedAt': session.endedAt?.toUtc().toIso8601String(),
      'gigTitle': session.gigTitle,
      'durationS': stats.duration.inSeconds,
    },
    'dose': {
      'percent': stats.dosePercent,
      'hse': stats.hseBand.name,
    },
    'levels': levels,
    'events': events,
    'device': {
      'envelopes': envelopes.toList()..sort(),
      'inputs': inputs.toList()..sort(),
    },
    'calibration': {
      'uncalibratedSeconds': stats.uncalibratedSeconds,
      'totalSeconds': stats.sampleCount,
    },
  };
}

/// Dose/peak crossing events re-derived from [samples].
///
/// Alerts fire live but are not stored; the crossing offsets recompute
/// deterministically here. [stamp] maps a sample offset to an ISO stamp.
List<Map<String, Object?>> doseCrossings(
  List<LevelSample> samples,
  String Function(int offsetSeconds) stamp,
) {
  final tracker = DoseTracker();
  final out = <Map<String, Object?>>[];
  var half = false;
  var full = false;
  var peak = false;
  for (var i = 0; i < samples.length; i++) {
    tracker.addSecond(samples[i].instantA);
    final dose = tracker.dosePercent;
    if (!half && dose >= 50) {
      half = true;
      out.add({'t': stamp(i), 'kind': 'dose', 'detail': '50% of daily'});
    }
    if (!full && dose >= 100) {
      full = true;
      out.add({'t': stamp(i), 'kind': 'dose', 'detail': '100% of daily'});
    }
    final peakDb = samples[i].peakC;
    if (!peak && peakDb.isFinite && peakDb >= 140) {
      peak = true;
      out.add({
        't': stamp(i),
        'kind': 'peak',
        'detail': '${peakDb.toStringAsFixed(1)} dB(C)',
      });
    }
  }
  return out;
}

/// Sync payload contract, mirrored by the client's builder.
///
/// Anything audio-shaped is rejected before structural checks: the server
/// must never accept, let alone store, audio in any form.
library;

/// Payload schema the client stamps and the server requires.
const String syncSchemaVersion = 'owdio.sync/v1';

/// Most per-minute rows accepted (24 h plus one).
const int maxSyncLevels = 24 * 60 + 1;

/// Most event rows accepted.
const int maxSyncEvents = 500;

/// Longest free-text field accepted.
const int maxSyncString = 500;

/// Key fragments that mark a payload audio-shaped (case-insensitive).
const Set<String> audioKeys = {
  'audio',
  'pcm',
  'wav',
  'm4a',
  'aac',
  'flac',
  'ogg',
  'opus',
  'waveform',
  'blob',
  'recording',
};

/// Validates a decoded sync [payload]; null when acceptable, else the reason.
String? validateSyncPayload(Object? payload) {
  if (payload is! Map<String, Object?>) {
    return 'payload must be an object';
  }
  final audioHit = findAudioKey(payload);
  if (audioHit != null) {
    return 'audio-shaped field rejected: $audioHit';
  }
  const top = {
    'schema',
    'orgId',
    'memberKey',
    'session',
    'dose',
    'levels',
    'events',
    'device',
    'calibration',
  };
  for (final key in payload.keys) {
    if (!top.contains(key)) {
      return 'unknown field: $key';
    }
  }
  if (payload['schema'] != syncSchemaVersion) {
    return 'unsupported schema';
  }
  final orgId = payload['orgId'];
  if (orgId is! String || orgId.isEmpty || orgId.length > 200) {
    return 'orgId must be a non-empty string';
  }
  final memberKey = payload['memberKey'];
  if (memberKey is! String || memberKey.isEmpty || memberKey.length > 200) {
    return 'memberKey must be a non-empty string';
  }
  return _validateSession(payload['session']) ??
      _validateDose(payload['dose']) ??
      _validateLevels(payload['levels']) ??
      _validateEvents(payload['events']) ??
      _validateDevice(payload['device']) ??
      _validateCalibration(payload['calibration']);
}

String? _validateSession(Object? value) {
  if (value is! Map<String, Object?>) {
    return 'session must be an object';
  }
  const keys = {'id', 'startedAt', 'endedAt', 'gigTitle', 'durationS'};
  for (final key in value.keys) {
    if (!keys.contains(key)) {
      return 'unknown session field: $key';
    }
  }
  if (value['id'] is! int) {
    return 'session.id must be an int';
  }
  if (DateTime.tryParse('${value['startedAt']}') == null) {
    return 'session.startedAt must be ISO-8601';
  }
  final endedAt = value['endedAt'];
  if (endedAt != null && DateTime.tryParse('$endedAt') == null) {
    return 'session.endedAt must be ISO-8601 or null';
  }
  final gigTitle = value['gigTitle'];
  if (gigTitle != null &&
      (gigTitle is! String || gigTitle.length > maxSyncString)) {
    return 'session.gigTitle must be a short string or null';
  }
  final durationS = value['durationS'];
  if (durationS is! int || durationS < 0) {
    return 'session.durationS must be a non-negative int';
  }
  return null;
}

String? _validateDose(Object? value) {
  if (value is! Map<String, Object?>) {
    return 'dose must be an object';
  }
  if (value.keys.any((k) => k != 'percent' && k != 'hse')) {
    return 'unknown dose field';
  }
  final percent = value['percent'];
  if (percent is! num || !percent.isFinite || percent < 0) {
    return 'dose.percent must be a finite non-negative number';
  }
  if (!{'belowLower', 'between', 'aboveUpper'}.contains(value['hse'])) {
    return 'dose.hse must be a known band';
  }
  return null;
}

String? _validateLevels(Object? value) {
  if (value is! List<Object?>) {
    return 'levels must be an array';
  }
  if (value.length > maxSyncLevels) {
    return 'too many levels rows';
  }
  for (final row in value) {
    if (row is! Map<String, Object?>) {
      return 'level row must be an object';
    }
    if (row.keys.any(
      (k) => k != 't' && k != 'leq' && k != 'peak' && k != 'n',
    )) {
      return 'unknown level field';
    }
    if (DateTime.tryParse('${row['t']}') == null) {
      return 'level.t must be ISO-8601';
    }
    for (final key in ['leq', 'peak']) {
      final v = row[key];
      if (v is! num || !v.isFinite) {
        return 'level.$key must be finite';
      }
    }
    final n = row['n'];
    if (n is! int || n < 1 || n > 60) {
      return 'level.n must cover 1..60 seconds';
    }
  }
  return null;
}

String? _validateEvents(Object? value) {
  if (value is! List<Object?>) {
    return 'events must be an array';
  }
  if (value.length > maxSyncEvents) {
    return 'too many event rows';
  }
  for (final row in value) {
    if (row is! Map<String, Object?>) {
      return 'event row must be an object';
    }
    if (row.keys.any((k) => k != 't' && k != 'kind' && k != 'detail')) {
      return 'unknown event field';
    }
    if (DateTime.tryParse('${row['t']}') == null) {
      return 'event.t must be ISO-8601';
    }
    final kind = row['kind'];
    if (kind is! String || kind.isEmpty || kind.length > 100) {
      return 'event.kind must be a short string';
    }
    final detail = row['detail'];
    if (detail is! String || detail.length > maxSyncString) {
      return 'event.detail must be a short string';
    }
  }
  return null;
}

String? _validateDevice(Object? value) {
  if (value is! Map<String, Object?>) {
    return 'device must be an object';
  }
  if (value.keys.any((k) => k != 'envelopes' && k != 'inputs')) {
    return 'unknown device field';
  }
  for (final key in ['envelopes', 'inputs']) {
    final list = value[key];
    if (list is! List<Object?> || list.length > 20) {
      return 'device.$key must be a short string array';
    }
    for (final item in list) {
      if (item is! String || item.length > maxSyncString) {
        return 'device.$key entries must be short strings';
      }
    }
  }
  return null;
}

String? _validateCalibration(Object? value) {
  if (value is! Map<String, Object?>) {
    return 'calibration must be an object';
  }
  if (value.keys.any(
    (k) => k != 'uncalibratedSeconds' && k != 'totalSeconds',
  )) {
    return 'unknown calibration field';
  }
  for (final key in ['uncalibratedSeconds', 'totalSeconds']) {
    final v = value[key];
    if (v is! int || v < 0) {
      return 'calibration.$key must be a non-negative int';
    }
  }
  return null;
}

/// First audio-shaped key found anywhere in [value], or null.
///
/// Exported so the client's privacy audit test can run the same scan.
String? findAudioKey(Object? value) {
  if (value is Map<String, Object?>) {
    for (final entry in value.entries) {
      final key = entry.key.toLowerCase();
      for (final banned in audioKeys) {
        if (key.contains(banned)) {
          return entry.key;
        }
      }
      final nested = findAudioKey(entry.value);
      if (nested != null) {
        return nested;
      }
    }
  } else if (value is List<Object?>) {
    for (final item in value) {
      final nested = findAudioKey(item);
      if (nested != null) {
        return nested;
      }
    }
  }
  return null;
}

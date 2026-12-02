import 'dart:convert';

import 'package:owdio/src/core/calibration/calibration.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists [CalibrationState] in shared preferences as versioned JSON.
///
/// Corrupt or foreign payloads read back as empty state rather than
/// crashing startup; the next write heals the stored copy.
class CalibrationStore {
  /// Wraps a [SharedPreferences] instance for calibration persistence.
  CalibrationStore(this._prefs);

  /// Opens the store on the default shared-preferences instance.
  static Future<CalibrationStore> load() async =>
      CalibrationStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const String _recordsKey = 'calibration.records.v1';
  static const String _activeKey = 'calibration.active.v1';

  /// Reads persisted state, or empty state when nothing (valid) is stored.
  CalibrationState read() {
    try {
      return CalibrationState(records: _readRecords(), active: _readActive());
    } on FormatException catch (_) {
      return CalibrationState();
    }
  }

  Map<CalibrationKey, CalibrationRecord> _readRecords() {
    final raw = _prefs.getString(_recordsKey);
    final decoded = raw == null ? null : jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      return {};
    }
    final records = <CalibrationKey, CalibrationRecord>{};
    for (final entry in decoded.entries) {
      final key = jsonDecode(entry.key);
      final value = entry.value;
      if (key is Map<String, Object?> && value is Map<String, Object?>) {
        records[CalibrationKey.fromJson(key)] = CalibrationRecord.fromJson(
          value,
        );
      }
    }
    return records;
  }

  CalibrationKey _readActive() {
    final raw = _prefs.getString(_activeKey);
    final decoded = raw == null ? null : jsonDecode(raw);
    return decoded is Map<String, Object?>
        ? CalibrationKey.fromJson(decoded)
        : CalibrationKey.unknown;
  }

  /// Writes [state], replacing any previous copy.
  Future<void> write(CalibrationState state) async {
    await _prefs.setString(
      _recordsKey,
      jsonEncode({
        for (final entry in state.records.entries)
          jsonEncode(entry.key.toJson()): entry.value.toJson(),
      }),
    );
    await _prefs.setString(_activeKey, jsonEncode(state.active.toJson()));
  }
}

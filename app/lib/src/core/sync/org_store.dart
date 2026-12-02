import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// An org sessions can sync to. Membership invites land in #21; until
/// then orgs are entered by hand.
@immutable
class Org {
  /// Creates an org with server-side [id] and display [name].
  const Org({required this.id, required this.name});

  /// Server-side org id.
  final String id;

  /// Display name.
  final String name;
}

/// Local orgs, per-session associations, and sync stamps.
class OrgStore extends ChangeNotifier {
  /// Wraps a [SharedPreferences] instance.
  OrgStore(this._prefs);

  /// Opens the store on the default shared-preferences instance.
  static Future<OrgStore> load() async =>
      OrgStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  static const String _orgsKey = 'sync.orgs.v1';
  static const String _assocKey = 'sync.assoc.v1';
  static const String _syncedKey = 'sync.stamps.v1';

  /// Known orgs, in added order.
  List<Org> orgs() {
    final raw = _prefs.getString(_orgsKey);
    final orgs = <Org>[];
    try {
      final decoded = raw == null ? null : jsonDecode(raw);
      if (decoded is List<Object?>) {
        for (final item in decoded) {
          if (item is Map<String, Object?> &&
              item['id'] is String &&
              item['name'] is String) {
            orgs.add(
              Org(
                id: item['id']! as String,
                name: item['name']! as String,
              ),
            );
          }
        }
      }
    } on FormatException catch (_) {
      return [];
    }
    return orgs;
  }

  /// Adds [org], replacing any same-id entry.
  Future<void> addOrg(Org org) async {
    final all = orgs().where((o) => o.id != org.id).toList()..add(org);
    await _prefs.setString(
      _orgsKey,
      jsonEncode([
        for (final o in all) {'id': o.id, 'name': o.name},
      ]),
    );
    notifyListeners();
  }

  /// Removes [id] plus its session associations.
  Future<void> removeOrg(String id) async {
    final all = orgs().where((o) => o.id != id).toList();
    await _prefs.setString(
      _orgsKey,
      jsonEncode([
        for (final o in all) {'id': o.id, 'name': o.name},
      ]),
    );
    final assoc = _stringMap(_assocKey)..removeWhere((_, orgId) => orgId == id);
    await _prefs.setString(_assocKey, jsonEncode(assoc));
    notifyListeners();
  }

  /// Org id [sessionId] syncs to, or null for local-only.
  String? association(int sessionId) => _stringMap(_assocKey)['$sessionId'];

  /// Associates [sessionId] with [orgId] (null clears to local-only).
  Future<void> setAssociation(int sessionId, String? orgId) async {
    final assoc = _stringMap(_assocKey);
    if (orgId == null) {
      assoc.remove('$sessionId');
    } else {
      assoc['$sessionId'] = orgId;
    }
    await _prefs.setString(_assocKey, jsonEncode(assoc));
    notifyListeners();
  }

  /// Last successful upload of [sessionId], if any.
  DateTime? lastSyncedAt(int sessionId) {
    final raw = _stringMap(_syncedKey)['$sessionId'];
    return raw == null ? null : DateTime.tryParse(raw);
  }

  /// Stamps [sessionId] synced at [at].
  Future<void> setSynced(int sessionId, DateTime at) async {
    final stamps = _stringMap(_syncedKey)
      ..['$sessionId'] = at.toIso8601String();
    await _prefs.setString(_syncedKey, jsonEncode(stamps));
    notifyListeners();
  }

  Map<String, String> _stringMap(String key) {
    final raw = _prefs.getString(key);
    final map = <String, String>{};
    try {
      final decoded = raw == null ? null : jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        for (final entry in decoded.entries) {
          if (entry.value is String) {
            map[entry.key] = entry.value! as String;
          }
        }
      }
    } on FormatException catch (_) {
      return {};
    }
    return map;
  }
}

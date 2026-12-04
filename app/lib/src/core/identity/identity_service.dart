import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:owdio/src/core/identity/identity_client.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Google provider id (matches the server).
const googleProviderId = 'google';

/// Apple provider id (matches the server).
const appleProviderId = 'apple';

/// One native sign-in: returns an ID token for [IdentityClient.link].
abstract class SignInProvider {
  /// Runs the native flow, returning the ID token or null on cancel.
  Future<String?> signIn();
}

/// Google sign-in via the native SDK.
class GoogleSignInProvider implements SignInProvider {
  /// Creates Google sign-in; [serverClientId] is the web OAuth client.
  GoogleSignInProvider({String? serverClientId})
    : _serverClientId = serverClientId ?? _defineClientId;

  static const _defineClientId = String.fromEnvironment('GOOGLE_CLIENT_ID');

  final String _serverClientId;
  bool _ready = false;

  @override
  Future<String?> signIn() async {
    if (_serverClientId.isEmpty) {
      throw const IdentityException('Google sign-in is not set up yet');
    }
    if (!_ready) {
      await GoogleSignIn.instance.initialize(
        serverClientId: _serverClientId,
      );
      _ready = true;
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      rethrow;
    }
  }
}

/// Apple sign-in via the native SDK.
class AppleSignInProvider implements SignInProvider {
  @override
  Future<String?> signIn() async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email],
      );
      return credential.identityToken;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        return null;
      }
      rethrow;
    }
  }
}

@immutable
class AccountLink {
  /// Creates a link of [provider]/[subject] authorized by [linkToken].
  const AccountLink({
    required this.provider,
    required this.subject,
    required this.linkToken,
  });

  /// Provider id.
  final String provider;

  /// Provider subject.
  final String subject;

  /// History token.
  final String linkToken;
}

/// Links, unlinks, and pulls linked history. One provider links at most
/// once; providers unlink independently; unlinking keeps local data.
class IdentityService extends ChangeNotifier {
  /// Creates the service over [prefs], [orgs], and [client].
  IdentityService({
    required SharedPreferences prefs,
    required OrgStore orgs,
    required IdentityClient client,
    Map<String, SignInProvider>? providers,
  }) : _prefs = prefs,
       _orgs = orgs,
       _client = client,
       _providers =
           providers ??
           {
             googleProviderId: GoogleSignInProvider(),
             appleProviderId: AppleSignInProvider(),
           };

  /// Loads the service on the default shared-preferences instance.
  static Future<IdentityService> load({required OrgStore orgs}) async =>
      IdentityService(
        prefs: await SharedPreferences.getInstance(),
        orgs: orgs,
        client: IdentityClient(),
      );

  final SharedPreferences _prefs;
  final OrgStore _orgs;
  final IdentityClient _client;
  final Map<String, SignInProvider> _providers;

  static const _linksKey = 'identity.links.v1';

  /// Stored links by provider.
  Map<String, AccountLink> links() {
    final raw = _prefs.getString(_linksKey);
    if (raw == null || raw.isEmpty) {
      return {};
    }
    final decoded = jsonDecode(raw) as Map<String, Object?>;
    return {
      for (final e in decoded.entries)
        e.key: AccountLink(
          provider: e.key,
          subject: (e.value! as Map<String, Object?>)['subject']! as String,
          linkToken: (e.value as Map<String, Object?>)['linkToken']! as String,
        ),
    };
  }

  /// Links [provider]: native sign-in, then server link.
  Future<void> link(String provider) async {
    final signIn = _providers[provider];
    if (signIn == null) {
      throw const IdentityException('Unknown provider');
    }
    final String? idToken;
    try {
      idToken = await signIn.signIn();
    } on IdentityException {
      rethrow;
    } catch (_) {
      throw const IdentityException('Sign-in failed — try again');
    }
    if (idToken == null || idToken.isEmpty) {
      throw const IdentityException('Sign-in was cancelled');
    }
    final linked = await _client.link(
      provider: provider,
      idToken: idToken,
      memberKey: await _orgs.memberKey(),
    );
    final all = links();
    all[provider] = AccountLink(
      provider: provider,
      subject: linked.subject,
      linkToken: linked.linkToken,
    );
    await _save(all);
    notifyListeners();
  }

  /// Unlinks [provider]: server forgets this device; local data stays.
  Future<void> unlink(String provider) async {
    final all = links();
    final existing = all[provider];
    if (existing == null) {
      return;
    }
    try {
      await _client.unlink(
        linkToken: existing.linkToken,
        memberKey: await _orgs.memberKey(),
      );
    } on IdentityException catch (e) {
      // Already gone server-side still unlinks locally.
      if (e.message != 'Link already removed') {
        rethrow;
      }
    }
    all.remove(provider);
    await _save(all);
    notifyListeners();
  }

  /// Linked sessions across all providers, newest first.
  Future<List<LinkedSession>> pullHistory() async {
    final out = <LinkedSession>[];
    for (final link in links().values) {
      out.addAll(await _client.history(linkToken: link.linkToken));
    }
    out.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return out;
  }

  Future<void> _save(Map<String, AccountLink> all) async {
    await _prefs.setString(
      _linksKey,
      jsonEncode({
        for (final e in all.entries)
          e.key: {'subject': e.value.subject, 'linkToken': e.value.linkToken},
      }),
    );
  }
}

/// Merges [local] with [linked] by start time, newest first.
///
/// A linked row whose (memberKey, startedAt) matches a local row is the
/// same session already on this device and is dropped.
List<LinkedSession> mergeHistories({
  required List<LinkedSession> local,
  required List<LinkedSession> linked,
}) {
  final seen = {
    for (final s in local) (s.memberKey, s.startedAt),
  };
  final merged = [
    ...local,
    for (final s in linked)
      if (!seen.contains((s.memberKey, s.startedAt))) s,
  ];
  merged.sort((a, b) => b.startedAt.compareTo(a.startedAt));
  return merged;
}

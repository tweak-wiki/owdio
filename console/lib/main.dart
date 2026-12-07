import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:owdio_console/src/auth_views.dart';
import 'package:owdio_console/src/console_api.dart';
import 'package:owdio_console/src/org_views.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stored admin session key.
@visibleForTesting
const sessionKey = 'console.session';

/// Entry point: routes between setup, login, and teams.
void main() {
  final api = ConsoleApi(
    baseUrl: const String.fromEnvironment('CONSOLE_API'),
  );
  runApp(ConsoleApp(api: api.baseUrl.isEmpty ? null : api));
}

/// Console root; routes by stored session and server setup state.
class ConsoleApp extends StatefulWidget {
  /// Creates the app around [api] (null = same-origin default).
  const ConsoleApp({required this.api, this.httpClient, super.key});

  /// Console API, or null to build one pointed at this origin.
  final ConsoleApi? api;

  /// HTTP client for the default API; tests inject a mock.
  final http.Client? httpClient;

  @override
  State<ConsoleApp> createState() => _ConsoleAppState();
}

enum _Route { loading, setup, login, teams, unreachable }

class _ConsoleAppState extends State<ConsoleApp> {
  late final ConsoleApi _api;
  _Route _route = _Route.loading;
  String _session = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    _api =
        widget.api ??
        ConsoleApi(baseUrl: _defaultBase(), client: widget.httpClient);
    unawaited(_resolve());
  }

  static String _defaultBase() =>
      kIsWeb ? Uri.base.origin : 'http://localhost:8080';

  Future<void> _resolve() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) {
      return;
    }
    final stored = prefs.getString(sessionKey);
    if (stored != null && stored.isNotEmpty) {
      try {
        await _api.orgs(stored);
        if (!mounted) {
          return;
        }
        setState(() {
          _session = stored;
          _route = _Route.teams;
        });
        return;
      } on ConsoleApiException {
        await prefs.remove(sessionKey);
        if (!mounted) {
          return;
        }
      }
    }
    final bool needsSetup;
    try {
      needsSetup = await _api.needsSetup();
    } on ConsoleApiException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = e.message;
        _route = _Route.unreachable;
      });
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _route = needsSetup ? _Route.setup : _Route.login;
    });
  }

  Future<void> _retry() async {
    setState(() {
      _route = _Route.loading;
    });
    await _resolve();
  }

  Future<void> _authed(String session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionKey, session);
    if (mounted) {
      setState(() {
        _session = session;
        _route = _Route.teams;
      });
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(sessionKey);
    if (mounted) {
      setState(() {
        _session = '';
        _route = _Route.login;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      home: switch (_route) {
        _Route.loading => const CupertinoPageScaffold(
          child: Center(child: CupertinoActivityIndicator()),
        ),
        _Route.setup => SetupView(api: _api, onAuthed: _authed),
        _Route.login => LoginView(
          api: _api,
          onAuthed: _authed,
          onSetupRequired: () => setState(() => _route = _Route.setup),
        ),
        _Route.teams => OrgsView(
          api: _api,
          session: _session,
          onLogout: _logout,
        ),
        _Route.unreachable => CupertinoPageScaffold(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error),
                const SizedBox(height: 8),
                CupertinoButton.filled(
                  onPressed: _retry,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      },
    );
  }
}

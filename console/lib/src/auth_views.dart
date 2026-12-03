import 'package:flutter/cupertino.dart';
import 'package:owdio_console/src/console_api.dart';

/// First-run setup: setup token, then TOTP enrolment.
class SetupView extends StatefulWidget {
  /// Creates setup against [api], reporting [onAuthed].
  const SetupView({required this.api, required this.onAuthed, super.key});

  /// Console API.
  final ConsoleApi api;

  /// Called with the admin session once enrolled.
  final ValueChanged<String> onAuthed;

  @override
  State<SetupView> createState() => _SetupViewState();
}

class _SetupViewState extends State<SetupView> {
  final _token = TextEditingController();
  final _code = TextEditingController();
  String? _otpauthUrl;
  late String _enrollToken;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _token.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final materials = await widget.api.setupStart(_token.text.trim());
      setState(() {
        _otpauthUrl = materials.otpauthUrl;
        _enrollToken = materials.enrollToken;
      });
    } on ConsoleApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _verify() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await widget.api.setupVerify(
        enrollToken: _enrollToken,
        code: _code.text.trim(),
      );
      widget.onAuthed(session);
    } on ConsoleApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Console setup'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            if (_otpauthUrl == null) ...[
              const Text(
                'Paste the setup token from the server logs (single use).',
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _token,
                placeholder: 'Setup token',
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              CupertinoButton.filled(
                onPressed: _busy || _token.text.trim().isEmpty ? null : _start,
                child: const Text('Begin enrolment'),
              ),
            ] else ...[
              const Text(
                'Add this account to your authenticator app, then enter '
                'its 6-digit code.',
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: TextEditingController(text: _otpauthUrl),
                readOnly: true,
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              CupertinoTextField(
                controller: _code,
                placeholder: '6-digit code',
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 8),
              CupertinoButton.filled(
                onPressed: _busy || _code.text.trim().length < 6
                    ? null
                    : _verify,
                child: const Text('Verify and finish'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Admin login with a TOTP code.
class LoginView extends StatefulWidget {
  /// Creates login against [api].
  const LoginView({
    required this.api,
    required this.onAuthed,
    required this.onSetupRequired,
    super.key,
  });

  /// Console API.
  final ConsoleApi api;

  /// Called with the admin session.
  final ValueChanged<String> onAuthed;

  /// Called when the server has no admin yet.
  final VoidCallback onSetupRequired;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      widget.onAuthed(await widget.api.login(_code.text.trim()));
    } on ConsoleApiException catch (e) {
      if (e.message == 'Setup required') {
        widget.onSetupRequired();
        return;
      }
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('owdio console'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            const Text('Enter the admin authenticator code.'),
            const SizedBox(height: 8),
            CupertinoTextField(
              controller: _code,
              placeholder: '6-digit code',
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CupertinoButton.filled(
              onPressed: _busy || _code.text.trim().length < 6 ? null : _login,
              child: const Text('Log in'),
            ),
          ],
        ),
      ),
    );
  }
}

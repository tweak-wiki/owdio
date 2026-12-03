import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/sync/org_client.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:url_launcher/url_launcher.dart';

/// Checkout return pages (console serves these in #22; the subscription
/// itself is what matters here).
const String billingSuccessUrl = 'https://owdio.tweak.wiki/billing/done';

/// Checkout cancel page.
const String billingCancelUrl = 'https://owdio.tweak.wiki/billing/cancel';

/// Org list: join by code, see subscription status, subscribe, remove.
///
/// Sessions sync per-session to one org, or stay local-only.
class TeamsView extends StatefulWidget {
  /// Creates the org list over [orgs], talking to [client].
  TeamsView({
    required this.orgs,
    OrgClient? client,
    this.launch = launchUrl,
    super.key,
  }) : client = client ?? OrgClient();

  /// Org membership under test.
  final OrgStore orgs;

  /// Org API transport.
  final OrgClient client;

  /// URL opener (injected in tests).
  final Future<bool> Function(Uri url) launch;

  @override
  State<TeamsView> createState() => _TeamsViewState();
}

class _TeamsViewState extends State<TeamsView> {
  String? _error;
  bool _busy = false;

  Future<void> _join(String code) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final membership = await widget.client.redeem(
        code: code.trim(),
        memberKey: await widget.orgs.memberKey(),
      );
      await widget.orgs.addOrg(
        Org(id: membership.orgId, name: membership.orgName),
      );
    } on OrgClientException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final memberKey = await widget.orgs.memberKey();
      for (final org in widget.orgs.orgs()) {
        final status = await widget.client.status(
          orgId: org.id,
          memberKey: memberKey,
        );
        await widget.orgs.setOrgStatus(
          org.id,
          status.subscription ?? 'none',
        );
      }
    } on OrgClientException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _subscribe(String orgId) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final url = await widget.client.checkout(
        orgId: orgId,
        successUrl: billingSuccessUrl,
        cancelUrl: billingCancelUrl,
      );
      await widget.launch(Uri.parse(url));
    } on OrgClientException catch (e) {
      _error = e.message;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Teams'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _busy
                  ? null
                  : () => showCupertinoDialog<void>(
                      context: context,
                      builder: (_) => _JoinDialog(onJoin: _join),
                    ),
              child: const Text('Join'),
            ),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: _busy ? null : _refresh,
              child: const Text('Refresh'),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: widget.orgs,
          builder: (context, _) {
            final all = widget.orgs.orgs();
            return ListView(
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: CupertinoColors.systemRed,
                      ),
                    ),
                  ),
                if (all.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No teams yet. Join one with an invite code to sync '
                      'sessions to it.',
                    ),
                  ),
                for (final org in all)
                  _OrgRow(
                    org: org,
                    status: widget.orgs.orgStatus(org.id),
                    busy: _busy,
                    onSubscribe: () => _subscribe(org.id),
                    onRemove: () => unawaited(widget.orgs.removeOrg(org.id)),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _OrgRow extends StatelessWidget {
  const _OrgRow({
    required this.org,
    required this.status,
    required this.busy,
    required this.onSubscribe,
    required this.onRemove,
  });

  final Org org;
  final String? status;
  final bool busy;
  final VoidCallback onSubscribe;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final subscribed = status == 'active' || status == 'trialing';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(org.name),
          Text(
            status == null ? 'Subscription: unknown' : 'Subscription: $status',
          ),
          Row(
            children: [
              if (!subscribed)
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: busy ? null : onSubscribe,
                  child: const Text('Subscribe'),
                ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: busy ? null : onRemove,
                child: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JoinDialog extends StatefulWidget {
  const _JoinDialog({required this.onJoin});

  final Future<void> Function(String code) onJoin;

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  late final TextEditingController _code;

  @override
  void initState() {
    super.initState();
    _code = TextEditingController();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Join team'),
      content: CupertinoTextField(
        controller: _code,
        placeholder: 'Invite code',
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _code.text.trim().isEmpty
              ? null
              : () {
                  final code = _code.text.trim();
                  Navigator.of(context).pop();
                  unawaited(widget.onJoin(code));
                },
          child: const Text('Join'),
        ),
      ],
    );
  }
}

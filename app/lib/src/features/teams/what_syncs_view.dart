import 'dart:convert';

import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/core/sync/sync_payload.dart';

/// Pre-upload screen: exactly what leaves the device, then the upload.
///
/// Shown before the first upload of every session and on demand after.
/// Audio can never appear here: the payload builder only sees derived
/// levels, and the key set is fixed.
class WhatSyncsView extends StatefulWidget {
  /// Creates the preview for uploading [bundle] to [orgId].
  const WhatSyncsView({
    required this.client,
    required this.orgs,
    required this.sessionId,
    required this.bundle,
    required this.orgId,
    required this.memberKey,
    super.key,
  });

  /// Upload transport.
  final SyncClient client;

  /// Sync stamps.
  final OrgStore orgs;

  /// Session being uploaded.
  final int sessionId;

  /// Session content to preview and upload.
  final SessionBundle bundle;

  /// Receiving org id.
  final String orgId;

  /// Member identity stamped on the payload.
  final String memberKey;

  @override
  State<WhatSyncsView> createState() => _WhatSyncsViewState();
}

class _WhatSyncsViewState extends State<WhatSyncsView> {
  static const JsonEncoder _pretty = JsonEncoder.withIndent('  ');

  bool _uploading = false;
  bool _done = false;
  String? _error;

  Future<void> _upload() async {
    setState(() {
      _uploading = true;
      _error = null;
    });
    final result = await widget.client(
      buildSyncPayload(
        bundle: widget.bundle,
        stats: summarizeSession(widget.bundle),
        orgId: widget.orgId,
        memberKey: widget.memberKey,
      ),
    );
    if (!mounted) {
      return;
    }
    if (result.uploaded) {
      await widget.orgs.setSynced(widget.sessionId, DateTime.now());
    }
    if (result.lapsed) {
      await widget.orgs.setOrgStatus(widget.orgId, 'lapsed');
    }
    setState(() {
      _uploading = false;
      _done = result.uploaded;
      _error = result.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final payload = buildSyncPayload(
      bundle: widget.bundle,
      stats: summarizeSession(widget.bundle),
      orgId: widget.orgId,
      memberKey: widget.memberKey,
    );
    final lastSynced = widget.orgs.lastSyncedAt(widget.sessionId);
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('What syncs'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Uploading to org "${widget.orgId}".'),
            if (lastSynced != null)
              Text('Last synced ${lastSynced.toLocal().toIso8601String()}.'),
            const SizedBox(height: 8),
            const Text(
              'Sync uploads only derived numbers: per-minute levels, '
              'dose, exposure events, and device/mode metadata. Raw audio '
              'never leaves this phone and is never stored.',
            ),
            const SizedBox(height: 8),
            Container(
              color: CupertinoColors.secondarySystemBackground,
              padding: const EdgeInsets.all(8),
              child: Text(
                _pretty.convert(payload),
                style: const TextStyle(fontFamily: 'Courier', fontSize: 11),
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: CupertinoColors.systemRed),
              ),
            if (_done)
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(CupertinoIcons.checkmark_seal),
                  SizedBox(width: 4),
                  Text('Synced'),
                ],
              )
            else
              CupertinoButton.filled(
                onPressed: _uploading ? null : _upload,
                child: Text(_uploading ? 'Uploading…' : 'Upload now'),
              ),
          ],
        ),
      ),
    );
  }
}

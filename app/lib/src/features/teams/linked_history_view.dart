import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/identity/identity_client.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/sync/org_store.dart';

/// Merged timeline: this device's sessions plus linked-device sessions,
/// newest first, duplicates reconciled by (member, start).
class LinkedHistoryView extends StatelessWidget {
  /// Creates the merged view over [identity], [repo], and [orgs].
  const LinkedHistoryView({
    required this.identity,
    required this.repo,
    required this.orgs,
    super.key,
  });

  /// Linked-history source.
  final IdentityService identity;

  /// Local sessions source.
  final SessionRepository repo;

  /// Member identity source.
  final OrgStore orgs;

  Future<({String memberKey, List<LinkedSession> rows})> _merged() async {
    final memberKey = await orgs.memberKey();
    final local = [
      for (final s in await repo.sessionsNewestFirst())
        LinkedSession(
          memberKey: memberKey,
          sessionId: s.id,
          startedAt: s.startedAt.toUtc().toIso8601String(),
          endedAt: s.endedAt?.toUtc().toIso8601String(),
          gigTitle: s.gigTitle,
        ),
    ];
    return (
      memberKey: memberKey,
      rows: mergeHistories(
        local: local,
        linked: await identity.pullHistory(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: const CupertinoNavigationBar(
        middle: Text('Linked history'),
      ),
      child: SafeArea(
        child: FutureBuilder<({String memberKey, List<LinkedSession> rows})>(
          future: _merged(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CupertinoActivityIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            final merged = snapshot.data!;
            if (merged.rows.isEmpty) {
              return const Center(child: Text('No sessions yet.'));
            }
            return ListView(
              children: [
                for (final s in merged.rows)
                  _HistoryRow(
                    row: s,
                    mine: s.memberKey == merged.memberKey,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.row, required this.mine});

  final LinkedSession row;

  /// True for rows metered on this device.
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final title = row.gigTitle ?? 'Session ${row.sessionId}';
    final date = row.startedAt.split('T').first;
    final dose = row.dosePercent;
    final detail = mine
        ? 'This device · $date'
        : '${_short(row.memberKey)} · $date'
              '${dose == null ? '' : ' · ${dose.toStringAsFixed(0)}% dose'}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(title), Text(detail)],
      ),
    );
  }

  static String _short(String memberKey) =>
      memberKey.length <= 8 ? memberKey : memberKey.substring(0, 8);
}

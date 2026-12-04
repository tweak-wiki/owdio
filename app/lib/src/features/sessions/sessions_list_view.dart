import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/identity/identity_service.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/storage/database.dart';
import 'package:owdio/src/core/storage/session_csv.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';
import 'package:owdio/src/core/sync/org_store.dart';
import 'package:owdio/src/core/sync/sync_client.dart';
import 'package:owdio/src/features/sessions/session_detail_view.dart';
import 'package:owdio/src/features/sessions/session_recorder.dart';
import 'package:owdio/src/features/sessions/share_csv.dart';
import 'package:owdio/src/features/teams/teams_view.dart';

/// Session history with storage warnings and per-row export shortcuts.
class SessionsListView extends StatefulWidget {
  /// Creates the history over [repo].
  const SessionsListView({
    required this.repo,
    required this.calendar,
    required this.orgs,
    required this.identity,
    required this.syncClient,
    this.shareCsv = shareCsvFile,
    super.key,
  });

  /// Session persistence.
  final SessionRepository repo;

  /// Gig tagging source for the detail screen.
  final CalendarService calendar;

  /// Orgs and associations for the detail screen.
  final OrgStore orgs;

  /// Account linking for the teams screen.
  final IdentityService identity;

  /// Upload transport for the detail screen.
  final SyncClient syncClient;

  /// CSV share hook (injected in tests).
  final Future<void> Function(String csv, String filename) shareCsv;

  @override
  State<SessionsListView> createState() => _SessionsListViewState();
}

class _SessionsListViewState extends State<SessionsListView> {
  late Future<(_Sessions, StorageStats)> _library;

  @override
  void initState() {
    super.initState();
    _library = _load();
  }

  Future<(_Sessions, StorageStats)> _load() async => (
    await widget.repo.sessionsNewestFirst(),
    await widget.repo.storageStats(),
  );

  void _reload() => setState(() => _library = _load());

  Future<void> _openDetail(int sessionId) async {
    await Navigator.of(context).push(
      CupertinoPageRoute<bool>(
        builder: (_) => SessionDetailView(
          repo: widget.repo,
          calendar: widget.calendar,
          orgs: widget.orgs,
          identity: widget.identity,
          syncClient: widget.syncClient,
          shareCsv: widget.shareCsv,
          sessionId: sessionId,
        ),
      ),
    );
    if (mounted) {
      _reload();
    }
  }

  Future<void> _export(Session session) async {
    final bundle = await widget.repo.sessionBundle(session.id);
    if (bundle == null || !mounted) {
      return;
    }
    await widget.shareCsv(
      sessionCsv(bundle, summarizeSession(bundle)),
      sessionCsvFilename(session),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Sessions'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => Navigator.of(context).push(
            CupertinoPageRoute<void>(
              builder: (_) => TeamsView(
                orgs: widget.orgs,
                identity: widget.identity,
                repo: widget.repo,
              ),
            ),
          ),
          child: const Text('Teams'),
        ),
      ),
      child: SafeArea(
        child: FutureBuilder<(_Sessions, StorageStats)>(
          future: _library,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CupertinoActivityIndicator());
            }
            final (sessions, stats) = snapshot.data!;
            if (sessions.isEmpty) {
              return const Center(
                child: Text('No sessions yet — start one from the meter.'),
              );
            }
            return ListView(
              children: [
                if (stats.totalBytes >= sessionStorageWarnBytes)
                  _StorageBanner(stats: stats, sessions: sessions),
                for (final session in sessions)
                  _SessionRow(
                    session: session,
                    sampleCount: stats.sampleCounts[session.id] ?? 0,
                    onOpen: () => _openDetail(session.id),
                    onExport: () => _export(session),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

typedef _Sessions = List<Session>;

class _StorageBanner extends StatelessWidget {
  const _StorageBanner({required this.stats, required this.sessions});

  final StorageStats stats;
  final _Sessions sessions;

  @override
  Widget build(BuildContext context) {
    final mb = (stats.totalBytes / 1000000).toStringAsFixed(0);
    return Container(
      color: CupertinoColors.systemYellow.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(CupertinoIcons.exclamationmark_triangle),
              SizedBox(width: 4),
              Text('Storage is filling up'),
            ],
          ),
          Text(
            '$mb MB of session levels stored. Export sessions to keep '
            'them — owdio never deletes automatically.',
          ),
          for (final session in sessions)
            Text(
              'Session ${session.id}: '
              '${stats.sampleCounts[session.id] ?? 0} seconds',
            ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.session,
    required this.sampleCount,
    required this.onOpen,
    required this.onExport,
  });

  final Session session;
  final int sampleCount;
  final VoidCallback onOpen;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final ended = session.endedAt;
    final title = session.gigTitle ?? 'Session ${session.id}';
    final subtitle = ended == null
        ? 'Recording… · ${_date(session.startedAt)}'
        : '${_duration(session.startedAt, ended)} · '
              '${_date(session.startedAt)}';
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Semantics(
        button: true,
        label: '$title, $subtitle, $sampleCount seconds recorded',
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(title), Text(subtitle)],
                ),
              ),
              CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onExport,
                child: const Icon(CupertinoIcons.share),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _date(DateTime when) =>
      when.toLocal().toIso8601String().split('T').first;

  static String _duration(DateTime start, DateTime end) {
    final minutes = end.difference(start).inMinutes;
    if (minutes < 1) {
      return '${end.difference(start).inSeconds}s';
    }
    return '${minutes}m';
  }
}

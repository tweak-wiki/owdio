import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/calendar/calendar_service.dart';
import 'package:owdio/src/core/dose/dose.dart';
import 'package:owdio/src/core/storage/session_csv.dart';
import 'package:owdio/src/core/storage/session_repository.dart';
import 'package:owdio/src/core/storage/session_stats.dart';
import 'package:owdio/src/features/meter/meter_view.dart';
import 'package:owdio/src/features/sessions/link_gig_view.dart';
import 'package:owdio/src/features/sessions/session_chart.dart';
import 'package:owdio/src/features/sessions/share_csv.dart';

/// One session: chart, stats, markers, gig tag, export, delete.
///
/// Works fully offline; the bundle is loaded once from [repo].
class SessionDetailView extends StatefulWidget {
  /// Creates the detail for [sessionId].
  const SessionDetailView({
    required this.repo,
    required this.calendar,
    required this.sessionId,
    this.shareCsv = shareCsvFile,
    super.key,
  });

  /// Session persistence.
  final SessionRepository repo;

  /// Gig tagging source.
  final CalendarService calendar;

  /// Session to show.
  final int sessionId;

  /// CSV share hook (injected in tests).
  final Future<void> Function(String csv, String filename) shareCsv;

  @override
  State<SessionDetailView> createState() => _SessionDetailViewState();
}

class _SessionDetailViewState extends State<SessionDetailView> {
  late Future<SessionBundle?> _bundle;

  @override
  void initState() {
    super.initState();
    _bundle = widget.repo.sessionBundle(widget.sessionId);
  }

  Future<void> _linkGig() async {
    final linked = await Navigator.of(context).push(
      CupertinoPageRoute<bool>(
        builder: (_) => LinkGigView(
          repo: widget.repo,
          calendar: widget.calendar,
          sessionId: widget.sessionId,
        ),
      ),
    );
    if (linked == true && mounted) {
      setState(() => _bundle = widget.repo.sessionBundle(widget.sessionId));
    }
  }

  Future<void> _export(SessionBundle bundle) => widget.shareCsv(
    sessionCsv(bundle, summarizeSession(bundle)),
    sessionCsvFilename(bundle.session),
  );

  Future<void> _delete() async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete session?'),
        content: const Text(
          'Levels, markers, and the gig tag are removed from this device.',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await widget.repo.deleteSession(widget.sessionId);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text('Session ${widget.sessionId}'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _delete,
          child: const Text('Delete'),
        ),
      ),
      child: SafeArea(
        child: FutureBuilder<SessionBundle?>(
          future: _bundle,
          builder: (context, snapshot) {
            // hasData is false for a loaded null; gate on completion.
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CupertinoActivityIndicator());
            }
            final bundle = snapshot.data;
            if (bundle == null) {
              return const Center(child: Text('Session not found.'));
            }
            return _DetailBody(
              bundle: bundle,
              stats: summarizeSession(bundle),
              onLinkGig: _linkGig,
              onExport: () => _export(bundle),
            );
          },
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.bundle,
    required this.stats,
    required this.onLinkGig,
    required this.onExport,
  });

  final SessionBundle bundle;
  final SessionStats stats;
  final VoidCallback onLinkGig;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final session = bundle.session;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SessionChart(samples: bundle.samples),
        if (stats.dosePercent >= doseLimitPercent)
          _OverExposureBanner(
            uncalibratedSeconds: stats.uncalibratedSeconds,
          ),
        const SizedBox(height: 16),
        _StatRow(
          label: 'Noise dose',
          value: '${stats.dosePercent.toStringAsFixed(0)}% of daily',
        ),
        _StatRow(label: 'HSE band', value: stats.hseBand.description),
        _StatRow(label: 'Duration', value: _duration(stats.duration)),
        _StatRow(
          label: 'Overall LAeq',
          value: formatDb(stats.overallLeq),
        ),
        _StatRow(label: 'Session peak', value: formatDb(stats.sessionPeak)),
        _StatRow(
          label: 'Calibration',
          value: stats.uncalibratedSeconds == 0
              ? 'Calibrated'
              : '${stats.uncalibratedSeconds}s uncalibrated',
        ),
        _StatRow(
          label: 'Envelopes',
          value: stats.envelopes.isEmpty ? '—' : stats.envelopes.join(', '),
        ),
        const SizedBox(height: 8),
        _StatRow(
          label: 'Gig',
          value: session.gigTitle ?? 'Not tagged',
        ),
        CupertinoButton(
          onPressed: onLinkGig,
          child: Text(
            session.gigTitle == null ? 'Link gig' : 'Change gig',
          ),
        ),
        if (bundle.markers.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Markers'),
          for (final marker in bundle.markers)
            Text('+${marker.offsetSeconds}s ${marker.kind}: ${marker.detail}'),
        ],
        const SizedBox(height: 16),
        CupertinoButton.filled(
          onPressed: onExport,
          child: const Text('Export CSV'),
        ),
        const SizedBox(height: 24),
        const Text(
          'Indicative sound levels. Not IEC 61672 compliant.',
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  static String _duration(Duration duration) {
    final minutes = duration.inMinutes;
    if (minutes < 1) {
      return '${duration.inSeconds}s';
    }
    return '${minutes}m ${duration.inSeconds % 60}s';
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label), Text(value)],
      ),
    );
  }
}

/// Over-exposure banner, qualified when any second was uncalibrated.
class _OverExposureBanner extends StatelessWidget {
  /// Creates the banner for [uncalibratedSeconds].
  const _OverExposureBanner({required this.uncalibratedSeconds});

  /// Seconds recorded without a calibration offset.
  final int uncalibratedSeconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: CupertinoColors.systemRed.withValues(alpha: 0.15),
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          const Icon(CupertinoIcons.exclamationmark_octagon),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              uncalibratedSeconds == 0
                  ? 'Daily noise dose reached in this session'
                  : 'UNCALIBRATED — daily noise dose reached '
                        'in this session',
            ),
          ),
        ],
      ),
    );
  }
}

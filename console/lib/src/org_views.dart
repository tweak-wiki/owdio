import 'package:flutter/cupertino.dart';
import 'package:owdio_console/src/console_api.dart';

/// Org list; each row opens its dashboard.
class OrgsView extends StatefulWidget {
  /// Creates the list over [api] authed as [session].
  const OrgsView({
    required this.api,
    required this.session,
    required this.onLogout,
    super.key,
  });

  /// Console API.
  final ConsoleApi api;

  /// Admin session.
  final String session;

  /// Clears the session.
  final VoidCallback onLogout;

  @override
  State<OrgsView> createState() => _OrgsViewState();
}

class _OrgsViewState extends State<OrgsView> {
  late Future<List<ConsoleOrg>> _orgs;

  @override
  void initState() {
    super.initState();
    _orgs = widget.api.orgs(widget.session);
  }

  Future<void> _create() async {
    final name = await showCupertinoDialog<String>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController();
        return CupertinoAlertDialog(
          title: const Text('New team'),
          content: CupertinoTextField(
            controller: controller,
            placeholder: 'Team name',
            autofocus: true,
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Create'),
            ),
          ],
        );
      },
    );
    if (name == null || name.isEmpty || !mounted) {
      return;
    }
    await widget.api.createOrg(widget.session, name);
    if (mounted) {
      setState(() {
        _orgs = widget.api.orgs(widget.session);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Teams'),
        leading: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _create,
          child: const Text('New'),
        ),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: widget.onLogout,
          child: const Text('Log out'),
        ),
      ),
      child: SafeArea(
        child: FutureBuilder<List<ConsoleOrg>>(
          future: _orgs,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CupertinoActivityIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            final orgs = snapshot.data!;
            if (orgs.isEmpty) {
              return const Center(
                child: Text('No teams yet. Create one with New.'),
              );
            }
            return ListView(
              children: [
                for (final org in orgs)
                  _OrgRow(
                    org: org,
                    onOpen: () => Navigator.of(context).push(
                      CupertinoPageRoute<void>(
                        builder: (_) => DashboardView(
                          api: widget.api,
                          session: widget.session,
                          org: org,
                        ),
                      ),
                    ),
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
  const _OrgRow({required this.org, required this.onOpen});

  final ConsoleOrg org;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(org.name), Text(org.id)],
              ),
            ),
            const Icon(CupertinoIcons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// Org dashboard: members, 24 h events, sessions, invites.
class DashboardView extends StatefulWidget {
  /// Creates the dashboard for [org].
  const DashboardView({
    required this.api,
    required this.session,
    required this.org,
    super.key,
  });

  /// Console API.
  final ConsoleApi api;

  /// Admin session.
  final String session;

  /// Org under review.
  final ConsoleOrg org;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  late Future<ConsoleOverview> _overview;
  late Future<List<ConsoleSession>> _sessions;
  late Future<List<ConsoleInvite>> _invites;

  @override
  void initState() {
    super.initState();
    _overview = widget.api.overview(widget.session, widget.org.id);
    _sessions = widget.api.sessions(widget.session, widget.org.id);
    _invites = widget.api.invites(widget.session, widget.org.id);
  }

  Future<void> _newInvite() async {
    await widget.api.createInvite(widget.session, widget.org.id);
    if (mounted) {
      setState(() {
        _invites = widget.api.invites(widget.session, widget.org.id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(widget.org.name),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section('Subscription', _SubscriptionBody(overview: _overview)),
            _Section('Members', _MembersBody(overview: _overview)),
            _Section('Last 24 hours', _EventsBody(overview: _overview)),
            _Section('Sessions', _SessionsBody(sessions: _sessions)),
            _Section(
              'Invites',
              _InvitesBody(invites: _invites, onNew: _newInvite),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.body);

  final String title;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          body,
        ],
      ),
    );
  }
}

class _SubscriptionBody extends StatelessWidget {
  const _SubscriptionBody({required this.overview});

  final Future<ConsoleOverview> overview;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConsoleOverview>(
      future: overview,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }
        return Text(snapshot.data!.subscription ?? 'No subscription');
      },
    );
  }
}

class _MembersBody extends StatelessWidget {
  const _MembersBody({required this.overview});

  final Future<ConsoleOverview> overview;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConsoleOverview>(
      future: overview,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }
        final members = snapshot.data!.members;
        if (members.isEmpty) {
          return const Text('No synced sessions yet.');
        }
        return Column(
          children: [
            for (final m in members)
              Row(
                children: [
                  if (m.active)
                    const Icon(
                      CupertinoIcons.circle_fill,
                      color: CupertinoColors.activeGreen,
                      size: 12,
                    ),
                  if (m.dosePercent >= 100)
                    const Icon(
                      CupertinoIcons.exclamationmark_octagon,
                      color: CupertinoColors.systemRed,
                      size: 12,
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${_short(m.memberKey)} · '
                      '${m.dosePercent.toStringAsFixed(0)}% '
                      '(session ${m.sessionId})',
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  static String _short(String memberKey) =>
      memberKey.length <= 8 ? memberKey : memberKey.substring(0, 8);
}

class _EventsBody extends StatelessWidget {
  const _EventsBody({required this.overview});

  final Future<ConsoleOverview> overview;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ConsoleOverview>(
      future: overview,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }
        final events = snapshot.data!.events;
        if (events.isEmpty) {
          return const Text('No exposure events in the last 24 hours.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final e in events) Text('${e.t} · ${e.kind}: ${e.detail}'),
          ],
        );
      },
    );
  }
}

class _SessionsBody extends StatelessWidget {
  const _SessionsBody({required this.sessions});

  final Future<List<ConsoleSession>> sessions;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ConsoleSession>>(
      future: sessions,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }
        final rows = snapshot.data!;
        if (rows.isEmpty) {
          return const Text('No sessions yet.');
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final s in rows)
              Text(
                '#${s.sessionId} · ${s.startedAt} · '
                '${s.dosePercent.toStringAsFixed(0)}% · '
                '${s.gigTitle ?? 'untagged'}',
              ),
          ],
        );
      },
    );
  }
}

class _InvitesBody extends StatelessWidget {
  const _InvitesBody({required this.invites, required this.onNew});

  final Future<List<ConsoleInvite>> invites;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ConsoleInvite>>(
      future: invites,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final i in snapshot.data!)
              Text('${i.code} · ${i.role} · ${i.uses}/${i.maxUses}'),
            CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: onNew,
              child: const Text('New invite'),
            ),
          ],
        );
      },
    );
  }
}

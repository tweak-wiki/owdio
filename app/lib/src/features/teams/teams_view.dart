import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:owdio/src/core/sync/org_store.dart';

/// Org list: sessions sync per-session to one of these, or stay local.
///
/// Invite redemption lands in #21; until then orgs are entered by hand
/// with the id shown in the web console.
class TeamsView extends StatelessWidget {
  /// Creates the org list over [orgs].
  const TeamsView({required this.orgs, super.key});

  /// Org membership under test.
  final OrgStore orgs;

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Teams'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => showCupertinoDialog<void>(
            context: context,
            builder: (_) => _AddOrgDialog(orgs: orgs),
          ),
          child: const Text('Add'),
        ),
      ),
      child: SafeArea(
        child: ListenableBuilder(
          listenable: orgs,
          builder: (context, _) {
            final all = orgs.orgs();
            if (all.isEmpty) {
              return const Center(
                child: Text('No teams yet. Add one to sync sessions to it.'),
              );
            }
            return ListView(
              children: [
                for (final org in all)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [Text(org.name), Text(org.id)],
                          ),
                        ),
                        CupertinoButton(
                          padding: EdgeInsets.zero,
                          onPressed: () => orgs.removeOrg(org.id),
                          child: const Text('Remove'),
                        ),
                      ],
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

class _AddOrgDialog extends StatefulWidget {
  const _AddOrgDialog({required this.orgs});

  final OrgStore orgs;

  @override
  State<_AddOrgDialog> createState() => _AddOrgDialogState();
}

class _AddOrgDialogState extends State<_AddOrgDialog> {
  late final TextEditingController _id;
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _id = TextEditingController();
    _name = TextEditingController();
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    super.dispose();
  }

  bool get _valid => _id.text.trim().isNotEmpty && _name.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: const Text('Add team'),
      content: Column(
        children: [
          CupertinoTextField(
            controller: _id,
            placeholder: 'Org id from the console',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          CupertinoTextField(
            controller: _name,
            placeholder: 'Display name',
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: _valid
              ? () {
                  unawaited(
                    widget.orgs.addOrg(
                      Org(id: _id.text.trim(), name: _name.text.trim()),
                    ),
                  );
                  Navigator.of(context).pop();
                }
              : null,
          child: const Text('Add'),
        ),
      ],
    );
  }
}

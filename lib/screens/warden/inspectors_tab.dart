import 'package:flutter/material.dart';

import '../../data/messes.dart';
import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Warden: approve new inspectors, change their mess, remove access.
class InspectorsTab extends StatelessWidget {
  const InspectorsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppUser>>(
      stream: Db.watchInspectors(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text(context.tr('somethingWrong')));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final all = snap.data!;
        final waiting = all.where((u) => !u.approved && !u.removed).toList();
        final approved = all.where((u) => u.approved).toList()
          ..sort((a, b) => a.messId.compareTo(b.messId));

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            SectionHeader('${context.tr('pendingApproval')} (${waiting.length})'),
            if (waiting.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(context.tr('noPendingInspectors'),
                    style: const TextStyle(color: AppColors.muted)),
              ),
            for (final u in waiting)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InspectorCard(user: u, pending: true),
              ),
            SectionHeader('${context.tr('approved')} (${approved.length})'),
            if (approved.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(context.tr('noInspectors'),
                    style: const TextStyle(color: AppColors.muted)),
              ),
            for (final u in approved)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InspectorCard(user: u, pending: false),
              ),
          ],
        );
      },
    );
  }
}

class _InspectorCard extends StatelessWidget {
  final AppUser user;
  final bool pending;
  const _InspectorCard({required this.user, required this.pending});

  Future<void> _run(BuildContext context, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (context.mounted) showError(context, e);
    }
  }

  Future<void> _changeMess(BuildContext context) async {
    final lang = context.lang;
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final m in messes)
              ListTile(
                leading: Text(m.emoji, style: const TextStyle(fontSize: 22)),
                title: Text(m.name(lang)),
                trailing: m.id == user.messId
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.pop(ctx, m.id),
              ),
          ],
        ),
      ),
    );
    if (picked != null && picked != user.messId && context.mounted) {
      await _run(context, () => Db.setMess(user.uid, picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mess = messById(user.messId);
    final lang = context.lang;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: pending ? AppColors.pendingBg : AppColors.passBg,
                  child: Text(
                    user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: pending ? AppColors.pending : AppColors.pass,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(user.roleLabel(lang),
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _line(Icons.restaurant_outlined, '${mess.emoji} ${mess.name(lang)}'),
            _line(Icons.phone_outlined, user.phone),
            _line(Icons.mail_outline_rounded, user.email),
            const SizedBox(height: 12),
            if (pending)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.fail),
                      onPressed: () => _run(context, () => Db.setApproved(user.uid, false)),
                      child: Text(context.tr('reject')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 52),
                        backgroundColor: AppColors.pass,
                      ),
                      onPressed: () => _run(context, () => Db.setApproved(user.uid, true)),
                      child: Text(context.tr('approve')),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _changeMess(context),
                      icon: const Icon(Icons.swap_horiz_rounded),
                      label: Text(context.tr('changeMess')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.outlined(
                    tooltip: context.tr('reject'),
                    color: AppColors.fail,
                    onPressed: () async {
                      final ok = await confirmDialog(
                        context,
                        title: context.tr('reject'),
                        body: context.tr('removeAccessConfirm'),
                        yes: context.tr('reject'),
                        danger: true,
                      );
                      if (ok && context.mounted) {
                        await _run(context, () => Db.setApproved(user.uid, false));
                      }
                    },
                    icon: const Icon(Icons.person_remove_outlined),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Icon(icon, size: 17, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

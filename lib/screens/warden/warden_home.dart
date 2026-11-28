import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/messes.dart';
import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../models/inspection.dart';
import '../../services/db.dart';
import '../../services/local_store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../inspection_detail_screen.dart';
import 'inspectors_tab.dart';
import 'mess_history_screen.dart';

class WardenHome extends StatefulWidget {
  final AppUser me;
  const WardenHome({super.key, required this.me});

  @override
  State<WardenHome> createState() => _WardenHomeState();
}

class _WardenHomeState extends State<WardenHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('wardenDashboard')),
        actions: [
          const LangToggle(),
          IconButton(
            tooltip: context.tr('logout'),
            onPressed: () => confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [_OverviewTab(), InspectorsTab()],
      ),
      bottomNavigationBar: StreamBuilder<List<AppUser>>(
        stream: Db.watchInspectors(),
        builder: (context, snap) {
          final waiting = (snap.data ?? const <AppUser>[])
              .where((u) => !u.approved && !u.removed)
              .length;
          return NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.restaurant_outlined),
                selectedIcon: const Icon(Icons.restaurant),
                label: context.tr('overview'),
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: waiting > 0,
                  label: Text('$waiting'),
                  child: const Icon(Icons.people_outline),
                ),
                selectedIcon: Badge(
                  isLabelVisible: waiting > 0,
                  label: Text('$waiting'),
                  child: const Icon(Icons.people),
                ),
                label: context.tr('inspectors'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// All 6 messes for the chosen day: submitted or pending.
class _OverviewTab extends StatefulWidget {
  const _OverviewTab();

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  DateTime _day = DateTime.now();

  bool get _isToday => dateKey(_day) == todayKey();

  void _shift(int days) {
    final next = _day.add(Duration(days: days));
    if (next.isAfter(DateTime.now())) return;
    setState(() => _day = next);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final key = dateKey(_day);

    return StreamBuilder<List<Inspection>>(
      stream: Db.watchDay(key),
      builder: (context, snap) {
        final byMess = {for (final i in snap.data ?? const <Inspection>[]) i.messId: i};
        final done = messes.where((m) => byMess.containsKey(m.id)).length;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            // Day picker
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => _shift(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            firstDate: DateTime(2025),
                            lastDate: DateTime.now(),
                            initialDate: _day,
                          );
                          if (picked != null) setState(() => _day = picked);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Text(
                                _isToday ? context.tr('today') : DateFormat('EEEE').format(_day),
                                style: const TextStyle(
                                    color: AppColors.muted, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                DateFormat('d MMM yyyy').format(_day),
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _isToday ? null : () => _shift(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Summary bar
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: done == messes.length ? AppColors.pass : AppColors.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Text(
                    '$done/${messes.length}',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      fill(context.tr('submittedCount'), {'a': done, 'b': messes.length}),
                      style: const TextStyle(color: Colors.white, fontSize: 15.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (snap.hasError)
              Text('${snap.error}', style: const TextStyle(color: AppColors.fail)),
            for (final m in messes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _MessCard(
                  emoji: m.emoji,
                  name: m.name(lang),
                  insp: byMess[m.id],
                  loading: !snap.hasData && !snap.hasError,
                  onTap: () {
                    final i = byMess[m.id];
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => i != null
                            ? InspectionDetailScreen(insp: i)
                            : MessHistoryScreen(messId: m.id),
                      ),
                    );
                  },
                  onHistory: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => MessHistoryScreen(messId: m.id)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _MessCard extends StatelessWidget {
  final String emoji;
  final String name;
  final Inspection? insp;
  final bool loading;
  final VoidCallback onTap;
  final VoidCallback onHistory;

  const _MessCard({
    required this.emoji,
    required this.name,
    required this.insp,
    required this.loading,
    required this.onTap,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    final i = insp;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    if (loading)
                      const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                    else if (i == null)
                      StatusPill.pending(context)
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            fill(context.tr('passOutOf'), {'n': i.passCount}),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          StatusPill.rating(context, i.rating),
                          Text(
                            '· ${i.inspectorName}',
                            style: const TextStyle(color: AppColors.muted, fontSize: 13),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: context.tr('history'),
                onPressed: onHistory,
                icon: const Icon(Icons.insights_rounded, color: AppColors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

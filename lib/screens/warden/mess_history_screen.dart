import 'package:flutter/material.dart';

import '../../data/checklist.dart';
import '../../data/messes.dart';
import '../../l10n/strings.dart';
import '../../models/inspection.dart';
import '../../services/db.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../inspector/inspector_home.dart' show InspectionTile;

/// Trends + full history for one mess (warden).
class MessHistoryScreen extends StatelessWidget {
  final String messId;
  const MessHistoryScreen({super.key, required this.messId});

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final mess = messById(messId);

    return Scaffold(
      appBar: AppBar(
        title: Text('${mess.emoji} ${mess.name(lang)}'),
        actions: const [LangToggle()],
      ),
      body: StreamBuilder<List<Inspection>>(
        stream: Db.watchMessHistory(messId),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(context.tr('somethingWrong')));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data!;
          if (all.isEmpty) {
            return Center(
              child: Text(context.tr('noInspectionsYet'),
                  style: const TextStyle(color: AppColors.muted)),
            );
          }

          final recent = all.take(30).toList();
          final avg = recent.map((i) => i.passCount).reduce((a, b) => a + b) / recent.length;
          final goodDays = recent.where((i) => i.rating == 'satisfactory').length;

          // How many times each point failed in the recent inspections.
          final failCounts = <int, int>{};
          for (final i in recent) {
            for (final no in i.failedItems) {
              failCounts[no] = (failCounts[no] ?? 0) + 1;
            }
          }
          final topFails = failCounts.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              Text(
                context.tr('last30'),
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: context.tr('avgScore'),
                      value: '${avg.toStringAsFixed(1)}/14',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: context.tr('passRate'),
                      value: '$goodDays/${recent.length}',
                      color: goodDays == recent.length ? AppColors.pass : AppColors.pending,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ScoreStrip(inspections: recent.reversed.toList()),
              SectionHeader(context.tr('mostFailed')),
              if (topFails.isEmpty)
                Text(context.tr('nothingFailed'),
                    style: const TextStyle(color: AppColors.muted))
              else
                Card(
                  child: Column(
                    children: [
                      for (final e in topFails.take(5))
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppColors.failBg,
                            child: Text('${e.key}',
                                style: const TextStyle(
                                    color: AppColors.fail, fontWeight: FontWeight.w800)),
                          ),
                          title: Text(itemByNo(e.key).title(lang)),
                          trailing: Text(
                            fill(context.tr('timesFailed'), {'n': e.value}),
                            style: const TextStyle(
                                color: AppColors.fail, fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                ),
              SectionHeader(context.tr('history')),
              for (final i in all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InspectionTile(insp: i),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(value,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w900, color: color)),
            ],
          ),
        ),
      );
}

/// Tiny bar chart of daily scores (oldest -> newest).
class _ScoreStrip extends StatelessWidget {
  final List<Inspection> inspections;
  const _ScoreStrip({required this.inspections});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
        child: SizedBox(
          height: 90,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final i in inspections)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1.5),
                    child: Tooltip(
                      message: '${i.date}: ${i.passCount}/14',
                      child: Container(
                        height: 8 + 82 * (i.passCount / totalItems),
                        decoration: BoxDecoration(
                          color: i.rating == 'satisfactory'
                              ? AppColors.pass
                              : AppColors.fail,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

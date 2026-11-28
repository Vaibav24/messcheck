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
import 'inspection_form_screen.dart';

class InspectorHome extends StatefulWidget {
  final AppUser me;
  const InspectorHome({super.key, required this.me});

  @override
  State<InspectorHome> createState() => _InspectorHomeState();
}

class _InspectorHomeState extends State<InspectorHome> {
  bool _hasDraft = false;

  @override
  void initState() {
    super.initState();
    _checkDraft();
  }

  Future<void> _checkDraft() async {
    final has = await LocalStore.hasDraft(widget.me.messId, todayKey());
    if (mounted) setState(() => _hasDraft = has);
  }

  Future<void> _openForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => InspectionFormScreen(me: widget.me)),
    );
    _checkDraft();
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final mess = messById(me.messId);
    final lang = context.lang;
    final today = todayKey();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('appName')),
        actions: [
          const LangToggle(),
          IconButton(
            tooltip: context.tr('logout'),
            onPressed: () => confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: StreamBuilder<List<Inspection>>(
        stream: Db.watchMessHistory(me.messId),
        builder: (context, snap) {
          final list = snap.data ?? const <Inspection>[];
          Inspection? todays;
          for (final i in list) {
            if (i.date == today) todays = i;
          }
          final past = list.where((i) => i.date != today).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              Text(
                '${context.tr('hello')}, ${me.name.split(' ').first} 👋',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 4),
              Text(
                '${mess.emoji}  ${mess.name(lang)}',
                style: const TextStyle(fontSize: 16, color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              _TodayCard(
                date: today,
                todays: todays,
                loading: !snap.hasData && !snap.hasError,
                hasDraft: _hasDraft,
                onStart: _openForm,
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('morningOnly'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 13),
              ),
              SectionHeader(context.tr('pastInspections')),
              if (snap.hasData && past.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(context.tr('noInspectionsYet'),
                      style: const TextStyle(color: AppColors.muted)),
                ),
              for (final i in past.take(30))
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

class _TodayCard extends StatelessWidget {
  final String date;
  final Inspection? todays;
  final bool loading;
  final bool hasDraft;
  final VoidCallback onStart;

  const _TodayCard({
    required this.date,
    required this.todays,
    required this.loading,
    required this.hasDraft,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    final done = todays;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: done != null
              ? [AppColors.pass, const Color(0xFF167A45)]
              : [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('todayInspection'),
            style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            prettyDate(date),
            style: const TextStyle(
                color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(color: Colors.white),
              ),
            )
          else if (done != null) ...[
            Text(
              '✅ ${fill(context.tr('passOutOf'), {'n': done.passCount})}',
              style: const TextStyle(
                  color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            Text(
              '${context.tr('submittedBy')} ${done.inspectorName}'
              '${done.submittedAt != null ? ' · ${DateFormat('h:mm a').format(done.submittedAt!)}' : ''}',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.pass,
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => InspectionDetailScreen(insp: done)),
              ),
              icon: const Icon(Icons.description_outlined),
              label: Text(context.tr('viewReport')),
            ),
          ] else ...[
            Text(
              context.tr('notDoneYet'),
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
              ),
              onPressed: onStart,
              icon: Icon(hasDraft ? Icons.edit_note_rounded : Icons.play_arrow_rounded),
              label: Text(context.tr(hasDraft ? 'continueDraft' : 'startInspection')),
            ),
          ],
        ],
      ),
    );
  }
}

/// One row in a list of inspections (used by inspector + warden).
class InspectionTile extends StatelessWidget {
  final Inspection insp;
  final bool showMess;
  const InspectionTile({super.key, required this.insp, this.showMess = false});

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final good = insp.rating == 'satisfactory';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => InspectionDetailScreen(insp: insp)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: good ? AppColors.passBg : AppColors.failBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${insp.passCount}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: good ? AppColors.pass : AppColors.fail,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showMess ? messById(insp.messId).name(lang) : prettyDate(insp.date),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${fill(context.tr('passOutOf'), {'n': insp.passCount})} · ${insp.inspectorName}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              StatusPill.rating(context, insp.rating),
            ],
          ),
        ),
      ),
    );
  }
}

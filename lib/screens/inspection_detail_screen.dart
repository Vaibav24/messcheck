import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/checklist.dart';
import '../data/messes.dart';
import '../l10n/strings.dart';
import '../models/inspection.dart';
import '../services/local_store.dart';
import '../services/pdf_export.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Read-only view of a submitted inspection (inspector + warden).
class InspectionDetailScreen extends StatefulWidget {
  final Inspection insp;
  const InspectionDetailScreen({super.key, required this.insp});

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends State<InspectionDetailScreen> {
  bool _exporting = false;

  Future<void> _share() async {
    setState(() => _exporting = true);
    try {
      await PdfExport.share(widget.insp);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final insp = widget.insp;
    final lang = context.lang;
    final mess = messById(insp.messId);

    String typeLabel() => insp.messType.isEmpty ? '-' : context.tr(insp.messType);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('report')),
        actions: const [LangToggle()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          // Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(mess.emoji, style: const TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(mess.name(lang),
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w800)),
                            Text(prettyDate(insp.date),
                                style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        fill(context.tr('passOutOf'), {'n': insp.passCount}),
                        style: const TextStyle(
                            fontSize: 24, fontWeight: FontWeight.w900),
                      ),
                      const Spacer(),
                      StatusPill.rating(context, insp.rating),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SectionHeader(context.tr('stepDetails')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _kv(context.tr('type'), typeLabel()),
                  if (insp.messType == 'contractor')
                    _kv(context.tr('contractorName'), insp.contractorName),
                  _kv(context.tr('studentsFed'), insp.studentsFed),
                  _kv(context.tr('auditTime'), insp.auditTime),
                  if (insp.messSupervisor.isNotEmpty)
                    _kv(context.tr('roleMess'), insp.messSupervisor),
                  if (insp.asstSupervisor.isNotEmpty)
                    _kv(context.tr('roleAsst'), insp.asstSupervisor),
                  if (insp.messSupervisor.isEmpty && insp.asstSupervisor.isEmpty)
                    _kv(context.tr('inspector'), insp.inspectorName),
                  if (insp.submittedAt != null)
                    _kv(context.tr('submittedBy'),
                        DateFormat('d MMM yyyy, h:mm a').format(insp.submittedAt!)),
                ],
              ),
            ),
          ),
          for (final s in checklist) ...[
            SectionHeader('${s.icon}  ${s.no}. ${s.title(lang)}'),
            Card(
              child: Column(
                children: [
                  for (final item in s.items)
                    _ItemResult(
                      no: item.no,
                      title: item.title(lang),
                      pass: insp.answers[item.no],
                      note: insp.notes[item.no],
                    ),
                ],
              ),
            ),
          ],
          SectionHeader(context.tr('stepDefects')),
          if (insp.defects.isEmpty)
            Text(context.tr('nothingFailed'),
                style: const TextStyle(color: AppColors.muted))
          else
            for (var i = 0; i < insp.defects.length; i++) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. ${insp.defects[i].defect}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      _kv(context.tr('actionTaken'),
                          insp.defects[i].action.isEmpty ? '-' : insp.defects[i].action),
                      _kv(context.tr('responsible'),
                          insp.defects[i].responsible.isEmpty
                              ? '-'
                              : insp.defects[i].responsible),
                      _kv(
                          context.tr('targetDate'),
                          insp.defects[i].targetDate.isEmpty
                              ? '-'
                              : shortDate(insp.defects[i].targetDate)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _exporting ? null : _share,
            icon: _exporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Icon(Icons.picture_as_pdf_rounded),
            label: Text(context.tr('exportPdf')),
          ),
        ],
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Text(k, style: const TextStyle(color: AppColors.muted)),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 6,
              child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

class _ItemResult extends StatelessWidget {
  final int no;
  final String title;
  final bool? pass;
  final String? note;
  const _ItemResult({required this.no, required this.title, this.pass, this.note});

  @override
  Widget build(BuildContext context) {
    final ok = pass == true;
    return ListTile(
      leading: Icon(
        ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
        color: ok ? AppColors.pass : AppColors.fail,
        size: 28,
      ),
      title: Text('$no. $title', style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: (note != null && note!.trim().isNotEmpty) ? Text(note!) : null,
      trailing: Text(
        context.tr(ok ? 'pass' : 'fail'),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: ok ? AppColors.pass : AppColors.fail,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/checklist.dart';
import '../../data/messes.dart';
import '../../l10n/strings.dart';
import '../../models/app_user.dart';
import '../../models/inspection.dart';
import '../../services/db.dart';
import '../../services/local_store.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// The daily checklist, one step per screen:
/// Details -> Checklist (all 14 points) -> Defects -> Review & submit.
class InspectionFormScreen extends StatefulWidget {
  final AppUser me;
  const InspectionFormScreen({super.key, required this.me});

  @override
  State<InspectionFormScreen> createState() => _InspectionFormScreenState();
}

class _InspectionFormScreenState extends State<InspectionFormScreen> {
  static const int _steps = 4; // details, checklist (all 14), defects, review

  final _pager = PageController();
  final _detailsForm = GlobalKey<FormState>();
  Inspection? _insp;
  int _step = 0;
  bool _showErrors = false;
  bool _confirmed = false;
  bool _submitting = false;

  /// One key per checklist point, to scroll to it (e.g. the first unanswered one).
  final Map<int, GlobalKey> _itemKeys = {for (final i in allItems) i.no: GlobalKey()};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final messId = widget.me.messId;
    final draft = await LocalStore.loadDraft(messId, todayKey());
    final insp = draft ?? await LocalStore.newInspection(messId);
    if (mounted) setState(() => _insp = insp);
  }

  /// Call after every change: redraw + save draft on the phone.
  void _changed() {
    setState(() {});
    final insp = _insp;
    if (insp != null) LocalStore.saveDraft(insp);
  }

  // ---------- Navigation ----------

  String _stepTitle(BuildContext context, int step) {
    if (step == 0) return context.tr('stepDetails');
    if (step == 1) return context.tr('stepChecklist');
    if (step == 2) return context.tr('stepDefects');
    return context.tr('stepReview');
  }

  bool _validateStep() {
    final insp = _insp!;
    if (_step == 0) {
      final ok = _detailsForm.currentState?.validate() ?? false;
      if (!ok || insp.messType.isEmpty) {
        setState(() => _showErrors = true);
        _toast(context.tr('fillRequired'));
        return false;
      }
    } else if (_step == 1) {
      final missing = allItems.where((i) => !insp.answers.containsKey(i.no)).toList();
      if (missing.isNotEmpty) {
        setState(() => _showErrors = true);
        _toast('${context.tr('answerAll')} (${fill(context.tr('leftToAnswer'), {'n': missing.length})})');
        _scrollToItem(missing.first.no, delay: Duration.zero);
        return false;
      }
    }
    return true;
  }

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    if (step == 2) _syncDefects();
    if (step == 3 && _insp!.rating.isEmpty) _insp!.rating = _insp!.suggestedRating;
    setState(() {
      _step = step;
      _showErrors = false;
    });
    _pager.animateToPage(step,
        duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
    _changed();
  }

  /// Scrolls the checklist page so point [no] is visible.
  void _scrollToItem(int no, {Duration delay = const Duration(milliseconds: 320)}) {
    Future.delayed(delay, () {
      final ctx = _itemKeys[no]?.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.1, duration: const Duration(milliseconds: 300));
      }
    });
  }

  void _next() {
    if (!_validateStep()) return;
    if (_step < _steps - 1) _goTo(_step + 1);
  }

  void _back() {
    if (_step > 0) _goTo(_step - 1);
  }

  Future<void> _handleSystemBack() async {
    if (_step > 0) {
      _back();
      return;
    }
    final leave = await confirmDialog(
      context,
      title: context.tr('leaveForm'),
      yes: context.tr('leave'),
      no: context.tr('stay'),
    );
    if (leave && mounted) Navigator.pop(context);
  }

  /// Keeps the defects table in step with the failed points:
  /// adds a row for each new failure, drops untouched rows that now pass.
  void _syncDefects() {
    final insp = _insp!;
    final lang = context.lang;
    final failed = insp.failedItems.toSet();
    insp.defects.removeWhere((d) =>
        d.itemNo != null &&
        !failed.contains(d.itemNo) &&
        d.action.trim().isEmpty &&
        d.responsible.trim().isEmpty);
    for (final no in failed) {
      if (insp.defects.any((d) => d.itemNo == no)) continue;
      final item = itemByNo(no);
      final note = insp.notes[no]?.trim() ?? '';
      insp.defects.add(Defect(
        itemNo: no,
        defect: '$no. ${item.title(lang)}${note.isEmpty ? '' : ': $note'}',
      ));
    }
    insp.defects.sort((a, b) => (a.itemNo ?? 99).compareTo(b.itemNo ?? 99));
  }

  // ---------- Submit ----------

  Future<void> _submit() async {
    final insp = _insp!;
    final ok = await confirmDialog(
      context,
      title: context.tr('submitConfirmTitle'),
      body: context.tr('submitWarning'),
      yes: context.tr('submit'),
    );
    if (!ok || !mounted) return;

    setState(() => _submitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final submittedMsg = context.tr('submitted');
    try {
      insp
        ..inspectorUid = widget.me.uid
        ..inspectorName = widget.me.name
        ..date = todayKey() // in case the form was left open overnight
        // The paper form's supervisor fields = the person submitting.
        ..messSupervisor = widget.me.isAsst ? '' : widget.me.name
        ..asstSupervisor = widget.me.isAsst ? widget.me.name : '';
      await Db.submit(insp);
      await LocalStore.saveLastHeader(insp);
      await LocalStore.clearDrafts();
      HapticFeedback.mediumImpact();
      messenger.showSnackBar(SnackBar(content: Text(submittedMsg)));
      navigator.pop();
    } on AlreadySubmittedException {
      await LocalStore.clearDrafts();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(context.tr('alreadySubmitted')),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      navigator.pop();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final insp = _insp;
    if (insp == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleSystemBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              final leave = await confirmDialog(
                context,
                title: context.tr('leaveForm'),
                yes: context.tr('leave'),
                no: context.tr('stay'),
              );
              if (leave && context.mounted) Navigator.pop(context);
            },
          ),
          title: Text(context.tr('todayInspection')),
          actions: const [LangToggle()],
        ),
        body: Column(
          children: [
            _ProgressHeader(
              step: _step,
              total: _steps,
              title: _stepTitle(context, _step),
              trailing: _step == 1
                  ? '${insp.answers.length}/$totalItems'
                  : null,
            ),
            Expanded(
              child: PageView(
                controller: _pager,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _DetailsStep(
                    formKey: _detailsForm,
                    me: widget.me,
                    insp: insp,
                    showErrors: _showErrors,
                    onChanged: _changed,
                  ),
                  _ChecklistStep(
                    insp: insp,
                    itemKeys: _itemKeys,
                    showErrors: _showErrors,
                    onChanged: _changed,
                  ),
                  _DefectsStep(insp: insp, onChanged: _changed),
                  _ReviewStep(
                    insp: insp,
                    confirmed: _confirmed,
                    onConfirmed: (v) => setState(() => _confirmed = v),
                    onChanged: _changed,
                    onJumpToItem: (no) {
                      _goTo(1);
                      _scrollToItem(no);
                    },
                  ),
                ],
              ),
            ),
            _BottomBar(
              step: _step,
              total: _steps,
              submitting: _submitting,
              canSubmit: _confirmed,
              onBack: _back,
              onNext: _next,
              onSubmit: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final int step;
  final int total;
  final String title;
  final String? trailing;
  const _ProgressHeader({
    required this.step,
    required this.total,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (step + 1) / total,
              minHeight: 8,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            fill(context.tr('stepOf'), {'a': step + 1, 'b': total}),
            style: const TextStyle(
                color: AppColors.muted, fontWeight: FontWeight.w600, fontSize: 13),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              if (trailing != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.passBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    trailing!,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.pass),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int step;
  final int total;
  final bool submitting;
  final bool canSubmit;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  const _BottomBar({
    required this.step,
    required this.total,
    required this.submitting,
    required this.canSubmit,
    required this.onBack,
    required this.onNext,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final last = step == total - 1;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, 12 + MediaQuery.of(context).padding.bottom),
      child: Row(
        children: [
          if (step > 0) ...[
            SizedBox(
              width: 110,
              child: OutlinedButton(
                onPressed: submitting ? null : onBack,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 56)),
                child: Text(context.tr('back')),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: last
                ? FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.pass),
                    onPressed: (canSubmit && !submitting) ? onSubmit : null,
                    icon: submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: Colors.white),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(context.tr('submit')),
                  )
                : FilledButton(
                    onPressed: onNext,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(context.tr('next')),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Step 1: Details ----------------

class _DetailsStep extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final AppUser me;
  final Inspection insp;
  final bool showErrors;
  final VoidCallback onChanged;

  const _DetailsStep({
    required this.formKey,
    required this.me,
    required this.insp,
    required this.showErrors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final mess = messById(insp.messId);
    String? req(String? v) =>
        (v == null || v.trim().isEmpty) ? context.tr('required') : null;

    return Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _InfoRow(label: context.tr('messName'), value: '${mess.emoji} ${mess.name(lang)}'),
                  const Divider(height: 22),
                  _InfoRow(label: context.tr('date'), value: prettyDate(insp.date)),
                  const Divider(height: 22),
                  _InfoRow(label: context.tr('shift'), value: '☀️ ${context.tr('morning')}'),
                  const Divider(height: 22),
                  _InfoRow(
                    label: me.roleLabel(lang),
                    value: me.name,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(context.tr('type'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final t in const ['college', 'contractor']) ...[
                Expanded(
                  child: _ChoiceBox(
                    label: context.tr(t),
                    selected: insp.messType == t,
                    error: showErrors && insp.messType.isEmpty,
                    onTap: () {
                      insp.messType = t;
                      onChanged();
                    },
                  ),
                ),
                if (t == 'college') const SizedBox(width: 10),
              ],
            ],
          ),
          if (showErrors && insp.messType.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(context.tr('required'),
                  style: const TextStyle(color: AppColors.fail, fontSize: 12.5)),
            ),
          const SizedBox(height: 16),
          if (insp.messType == 'contractor') ...[
            TextFormField(
              initialValue: insp.contractorName,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: context.tr('contractorName')),
              validator: req,
              onChanged: (v) {
                insp.contractorName = v;
                onChanged();
              },
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: insp.studentsFed,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(labelText: context.tr('studentsFed')),
                  validator: (v) =>
                      (int.tryParse(v ?? '') == null) ? context.tr('required') : null,
                  onChanged: (v) {
                    insp.studentsFed = v;
                    onChanged();
                  },
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 130,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final parts = insp.auditTime.split(':');
                    final initial = parts.length == 2
                        ? TimeOfDay(
                            hour: int.tryParse(parts[0]) ?? 8,
                            minute: int.tryParse(parts[1]) ?? 0)
                        : TimeOfDay.now();
                    final t = await showTimePicker(context: context, initialTime: initial);
                    if (t != null) {
                      insp.auditTime =
                          '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
                      onChanged();
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: context.tr('auditTime'),
                      suffixIcon: const Icon(Icons.schedule_rounded),
                    ),
                    child: Text(insp.auditTime.isEmpty ? '--:--' : insp.auditTime,
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      );
}

class _ChoiceBox extends StatelessWidget {
  final String label;
  final bool selected;
  final bool error;
  final VoidCallback onTap;
  const _ChoiceBox({
    required this.label,
    required this.selected,
    required this.error,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : (error ? AppColors.fail : AppColors.border),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.text,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Step 2: Checklist (all 14 points, one page) ----------------

class _ChecklistStep extends StatelessWidget {
  final Inspection insp;
  final Map<int, GlobalKey> itemKeys;
  final bool showErrors;
  final VoidCallback onChanged;

  const _ChecklistStep({
    required this.insp,
    required this.itemKeys,
    required this.showErrors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    // SingleChildScrollView (not ListView) so every point is built and
    // "scroll to the first unanswered point" always works.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final section in checklist) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
              child: Row(
                children: [
                  Text(section.icon, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${section.no}. ${section.title(lang)}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            for (final item in section.items) ...[
              _ItemCard(
                key: itemKeys[item.no],
                item: item,
                insp: insp,
                showErrors: showErrors,
                onChanged: onChanged,
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final ChecklistItem item;
  final Inspection insp;
  final bool showErrors;
  final VoidCallback onChanged;

  const _ItemCard({
    super.key,
    required this.item,
    required this.insp,
    required this.showErrors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final missing = showErrors && !insp.answers.containsKey(item.no);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: missing ? AppColors.fail : AppColors.border,
          width: missing ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text('${item.no}',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.title(lang),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800, height: 1.3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.detail(lang),
              style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5),
            ),
            const SizedBox(height: 14),
            PassFailButtons(
              value: insp.answers[item.no],
              onChanged: (v) {
                HapticFeedback.selectionClick();
                insp.answers[item.no] = v;
                if (v) insp.notes.remove(item.no);
                onChanged();
              },
            ),
            if (insp.answers[item.no] == false) ...[
              const SizedBox(height: 12),
              TextFormField(
                key: ValueKey('note${item.no}'),
                initialValue: insp.notes[item.no] ?? '',
                maxLines: 2,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: context.tr('addNote'),
                  fillColor: AppColors.failBg.withValues(alpha: 0.4),
                ),
                onChanged: (v) {
                  insp.notes[item.no] = v;
                  onChanged();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------- Step 3: Defects ----------------

class _DefectsStep extends StatelessWidget {
  final Inspection insp;
  final VoidCallback onChanged;
  const _DefectsStep({required this.insp, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final noFails = insp.failCount == 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: noFails ? AppColors.passBg : AppColors.pendingBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            context.tr(noFails ? 'noDefects' : 'defectsHint'),
            style: const TextStyle(height: 1.45),
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < insp.defects.length; i++) ...[
          _DefectCard(
            key: ObjectKey(insp.defects[i]),
            index: i + 1,
            defect: insp.defects[i],
            onChanged: onChanged,
            onRemove: () {
              insp.defects.removeAt(i);
              onChanged();
            },
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          onPressed: () {
            insp.defects.add(Defect());
            onChanged();
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(context.tr('addDefect')),
        ),
      ],
    );
  }
}

class _DefectCard extends StatelessWidget {
  final int index;
  final Defect defect;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _DefectCard({
    super.key,
    required this.index,
    required this.defect,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          children: [
            Row(
              children: [
                Text('#$index',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: AppColors.fail)),
                const Spacer(),
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: Text(context.tr('remove')),
                  style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Column(
                children: [
                  TextFormField(
                    initialValue: defect.defect,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(labelText: context.tr('defect')),
                    onChanged: (v) {
                      defect.defect = v;
                      onChanged();
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    initialValue: defect.action,
                    maxLines: 3,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(labelText: context.tr('actionTaken')),
                    onChanged: (v) {
                      defect.action = v;
                      onChanged();
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          initialValue: defect.responsible,
                          textCapitalization: TextCapitalization.words,
                          decoration:
                              InputDecoration(labelText: context.tr('responsible')),
                          onChanged: (v) {
                            defect.responsible = v;
                            onChanged();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 140,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: context,
                              firstDate: DateTime(now.year, now.month, now.day),
                              lastDate: now.add(const Duration(days: 365)),
                              initialDate: defect.targetDate.isNotEmpty
                                  ? parseDateKey(defect.targetDate)
                                  : now.add(const Duration(days: 1)),
                            );
                            if (picked != null) {
                              defect.targetDate = dateKey(picked);
                              onChanged();
                            }
                          },
                          child: InputDecorator(
                            decoration: InputDecoration(
                              labelText: context.tr('targetDate'),
                            ),
                            child: Text(
                              defect.targetDate.isEmpty
                                  ? context.tr('pickDate')
                                  : shortDate(defect.targetDate),
                              style: TextStyle(
                                color: defect.targetDate.isEmpty
                                    ? AppColors.muted
                                    : AppColors.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- Step 4: Review & submit ----------------

class _ReviewStep extends StatelessWidget {
  final Inspection insp;
  final bool confirmed;
  final ValueChanged<bool> onConfirmed;
  final VoidCallback onChanged;
  final ValueChanged<int> onJumpToItem;

  const _ReviewStep({
    required this.insp,
    required this.confirmed,
    required this.onConfirmed,
    required this.onChanged,
    required this.onJumpToItem,
  });

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    final failed = insp.failedItems;
    final pct = insp.passCount / totalItems;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: pct,
                        strokeWidth: 8,
                        backgroundColor: AppColors.failBg,
                        color: failed.isEmpty ? AppColors.pass : AppColors.pending,
                      ),
                      Center(
                        child: Text(
                          '${insp.passCount}/14',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('score'),
                          style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(
                        fill(context.tr('passOutOf'), {'n': insp.passCount}),
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (failed.isNotEmpty) ...[
          SectionHeader(context.tr('failedPoints')),
          Card(
            child: Column(
              children: [
                for (final no in failed)
                  ListTile(
                    leading: const Icon(Icons.cancel_rounded, color: AppColors.fail),
                    title: Text('$no. ${itemByNo(no).title(lang)}'),
                    subtitle: (insp.notes[no]?.trim().isNotEmpty ?? false)
                        ? Text(insp.notes[no]!)
                        : null,
                    trailing: const Icon(Icons.edit_outlined, size: 20),
                    onTap: () => onJumpToItem(no),
                  ),
              ],
            ),
          ),
        ],
        SectionHeader(context.tr('overallRating')),
        Row(
          children: [
            for (final r in const ['satisfactory', 'action']) ...[
              Expanded(
                child: _ChoiceBox(
                  label: context.tr(r == 'satisfactory' ? 'satisfactory' : 'actionRequired'),
                  selected: insp.rating == r,
                  error: false,
                  onTap: () {
                    insp.rating = r;
                    onChanged();
                  },
                ),
              ),
              if (r == 'satisfactory') const SizedBox(width: 10),
            ],
          ],
        ),
        const SizedBox(height: 18),
        Card(
          child: Column(
            children: [
              CheckboxListTile(
                value: confirmed,
                onChanged: (v) => onConfirmed(v ?? false),
                title: Text(
                  context.tr('iConfirm'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(Icons.lock_outline_rounded, size: 18, color: AppColors.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(context.tr('submitWarning'),
                  style: const TextStyle(color: AppColors.muted)),
            ),
          ],
        ),
      ],
    );
  }
}

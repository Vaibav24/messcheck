import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/db.dart';
import '../theme.dart';

/// "EN | த" switch shown in every app bar.
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    Widget seg(String code, String label) {
      final on = lang == code;
      return GestureDetector(
        onTap: () => LangController.instance.set(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: on ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: on ? Colors.white : AppColors.muted,
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [seg('en', 'EN'), seg('ta', 'த')],
        ),
      ),
    );
  }
}

/// Small coloured pill: Satisfactory / Action required / Pending.
class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  final Color bg;
  const StatusPill({super.key, required this.text, required this.color, required this.bg});

  factory StatusPill.rating(BuildContext context, String rating) =>
      rating == 'satisfactory'
          ? StatusPill(
              text: context.tr('satisfactory'),
              color: AppColors.pass,
              bg: AppColors.passBg,
            )
          : StatusPill(
              text: context.tr('actionRequired'),
              color: AppColors.fail,
              bg: AppColors.failBg,
            );

  factory StatusPill.pending(BuildContext context) => StatusPill(
        text: context.tr('pending'),
        color: AppColors.pending,
        bg: AppColors.pendingBg,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );
  }
}

/// Big Pass / Fail buttons for one checklist point.
class PassFailButtons extends StatelessWidget {
  final bool? value;
  final ValueChanged<bool> onChanged;
  const PassFailButtons({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget btn(bool isPass) {
      final selected = value == isPass;
      final color = isPass ? AppColors.pass : AppColors.fail;
      final bg = isPass ? AppColors.passBg : AppColors.failBg;
      return Expanded(
        child: Material(
          color: selected ? color : bg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(isPass),
            child: SizedBox(
              height: 54,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isPass ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: selected ? Colors.white : color,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.tr(isPass ? 'pass' : 'fail'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: selected ? Colors.white : color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [btn(true), const SizedBox(width: 10), btn(false)]);
  }
}

/// Shows a translated error message for an exception.
void showError(BuildContext context, Object e) {
  final key = e is OfflineException ? 'noInternet' : 'somethingWrong';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr(key))));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  required String yes,
  String? no,
  bool danger = false,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(no ?? context.tr('cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 44),
            backgroundColor: danger ? AppColors.fail : AppColors.primary,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return res ?? false;
}

Future<void> confirmLogout(BuildContext context) async {
  final ok = await confirmDialog(
    context,
    title: context.tr('logoutConfirm'),
    yes: context.tr('logout'),
    danger: true,
  );
  if (ok) await Db.logout();
}

class SectionHeader extends StatelessWidget {
  final String text;
  const SectionHeader(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.muted,
            letterSpacing: 0.2,
          ),
        ),
      );
}

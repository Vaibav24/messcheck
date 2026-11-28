import 'package:flutter/material.dart';

import '../data/messes.dart';
import '../l10n/strings.dart';
import '../services/db.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Shown once, right after the first login.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _role; // 'mess_inspector' | 'asst_inspector'
  String? _messId;
  bool _busy = false;
  bool _tried = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final valid = _form.currentState!.validate();
    if (!valid || _messId == null || _role == null) {
      setState(() => _tried = true); // shows the "pick your mess" error
      return;
    }
    setState(() => _busy = true);
    try {
      await Db.createProfile(
        name: _name.text,
        phone: _phone.text,
        designation: _role!,
        messId: _messId!,
      );
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.lang;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('setupTitle')),
        actions: [
          const LangToggle(),
          IconButton(
            tooltip: context.tr('logout'),
            onPressed: () => confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              Text(
                context.tr('setupSubtitle'),
                style: const TextStyle(color: AppColors.muted, fontSize: 15),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.tr('yourName'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? context.tr('required') : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: context.tr('phone'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                  counterText: '',
                ),
                validator: (v) => (v == null || !RegExp(r'^[0-9]{10}$').hasMatch(v.trim()))
                    ? context.tr('errPhone')
                    : null,
              ),
              SectionHeader(context.tr('yourRole')),
              Row(
                children: [
                  for (final r in const ['mess_inspector', 'asst_inspector']) ...[
                    Expanded(
                      child: _RoleTile(
                        label: context.tr(r == 'mess_inspector' ? 'roleMess' : 'roleAsst'),
                        icon: r == 'mess_inspector'
                            ? Icons.workspace_premium_outlined
                            : Icons.support_agent_outlined,
                        selected: _role == r,
                        onTap: () => setState(() => _role = r),
                      ),
                    ),
                    if (r == 'mess_inspector') const SizedBox(width: 10),
                  ],
                ],
              ),
              if (_role == null && _tried)
                Padding(
                  padding: const EdgeInsets.only(left: 4, top: 6),
                  child: Text(context.tr('pickRole'),
                      style: const TextStyle(color: AppColors.fail)),
                ),
              SectionHeader(context.tr('whichMess')),
              for (final m in messes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _MessTile(
                    emoji: m.emoji,
                    name: m.name(lang),
                    selected: _messId == m.id,
                    onTap: () => setState(() => _messId = m.id),
                  ),
                ),
              if (_messId == null && _tried)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(context.tr('pickMess'),
                      style: const TextStyle(color: AppColors.fail)),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : Text(context.tr('continue')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessTile extends StatelessWidget {
  final String emoji;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  const _MessTile({
    required this.emoji,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.passBg : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 24)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(name,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _RoleTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 28, color: selected ? Colors.white : AppColors.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/app_user.dart';
import '../services/db.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'inspector/inspector_home.dart';
import 'login_screen.dart';
import 'profile_setup_screen.dart';
import 'warden/warden_home.dart';

/// Decides which screen to show:
/// not logged in -> Login, no profile -> Profile setup,
/// not approved -> Waiting, warden -> Dashboard, inspector -> Home.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: Db.authChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _Loading();
        }
        final user = authSnap.data;
        if (user == null) return const LoginScreen();

        return StreamBuilder<AppUser?>(
          key: ValueKey(user.uid),
          stream: Db.watchUser(user.uid),
          builder: (context, snap) {
            if (snap.hasError) {
              return _Message(
                icon: Icons.wifi_off_rounded,
                title: context.tr('somethingWrong'),
                body: '${snap.error}',
              );
            }
            if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
              return const _Loading();
            }
            final me = snap.data;
            if (me == null) return const ProfileSetupScreen();
            if (me.isWarden) return WardenHome(me: me);
            if (me.removed) {
              return _Message(
                icon: Icons.block_rounded,
                title: context.tr('removedTitle'),
                body: context.tr('removedBody'),
              );
            }
            if (!me.approved) {
              return _Message(
                icon: Icons.hourglass_top_rounded,
                title: context.tr('pendingTitle'),
                body: context.tr('pendingBody'),
              );
            }
            return InspectorHome(me: me);
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Message({required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(actions: const [LangToggle()]),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: const BoxDecoration(
                  color: AppColors.pendingBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 44, color: AppColors.pending),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15.5, color: AppColors.muted, height: 1.5),
              ),
              const SizedBox(height: 32),
              OutlinedButton.icon(
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout_rounded),
                label: Text(context.tr('logout')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

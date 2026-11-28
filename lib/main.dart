import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'firebase_options.dart';
import 'l10n/strings.dart';
import 'screens/auth_gate.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await LangController.instance.init();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MessCheckApp());
}

class MessCheckApp extends StatelessWidget {
  const MessCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return LangScope(
      child: MaterialApp(
        title: 'MessCheck',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        home: const AuthGate(),
      ),
    );
  }
}

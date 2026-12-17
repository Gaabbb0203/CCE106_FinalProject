import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/shell/app_shell.dart';
import 'services/system_providers.dart';
import 'services/system_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Falls back to local SharedPreferences if google-services.json is not yet added
  }
  final repo = SystemRepository();
  await repo.init();

  runApp(
    ProviderScope(
      overrides: [
        systemRepositoryProvider.overrideWith((ref) => repo),
      ],
      child: const DavaoGoldenEggsApp(),
    ),
  );
}

class DavaoGoldenEggsApp extends ConsumerWidget {
  const DavaoGoldenEggsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return MaterialApp(
      title: 'Davao Golden Eggs Ordering Management System',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: user == null ? const LoginScreen() : const AppShell(),
    );
  }
}

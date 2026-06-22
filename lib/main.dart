import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:window_manager/window_manager.dart';
import 'core/database/database_service.dart';
import 'features/vocabulary/data/repositories/vocab_repository_impl.dart';
import 'features/vocabulary/presentation/app_theme.dart';
import 'features/vocabulary/presentation/notifiers/vocab_app_notifier.dart';
import 'features/vocabulary/presentation/pages/vocab_app_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SQLite FFI for Windows/Linux/macOS
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // Initialize window for desktop platforms
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1200, 800),
      minimumSize: Size(900, 600),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
      title: 'Repe — Vocabulary Learning',
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }

  // Wire up dependencies
  final repository = VocabRepositoryImpl(DatabaseService.instance);
  final notifier = VocabAppNotifier(repository);
  await notifier.loadCollections();

  runApp(_RepeApp(notifier: notifier));
}

class _RepeApp extends StatelessWidget {
  final VocabAppNotifier notifier;
  const _RepeApp({required this.notifier});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Repe',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child,
        );
      },
      home: VocabAppScope(
        notifier: notifier,
        child: const VocabAppPage(),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/providers.dart';
import 'config/theme.dart';
import 'screens/home_screen.dart';
import 'screens/server_selection_screen.dart';

class InventoryMobileApp extends ConsumerWidget {
  const InventoryMobileApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final initialAuth = ref.watch(initialAuthProvider);
    return MaterialApp(
      title: 'Lagerdatenbank',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: initialAuth ? const HomeScreen() : const ServerSelectionScreen(),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final tokens = await storage.loadTokens();
  final hasServer = storage.loadServer() != null;
  final hasToken = tokens != null && tokens.access.isNotEmpty;

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialAuthProvider.overrideWithValue(hasToken && hasServer),
      ],
      child: const InventoryMobileApp(),
    ),
  );
}

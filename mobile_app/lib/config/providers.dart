import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/api_service.dart';
import '../services/health_service.dart';
import '../services/storage_service.dart';

const localServerUrl = 'http://192.168.178.69:18000';
const tailscaleServerUrl = 'http://inventory-tailscale.example:18000';

final initialAuthProvider = Provider<bool>((ref) => false);

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('SharedPreferences wurde noch nicht initialisiert'));

final storageServiceProvider = Provider<StorageService>((ref) => StorageService(ref.watch(sharedPreferencesProvider)));
final healthServiceProvider = Provider<HealthService>((ref) => HealthService());

final selectedServerProvider = StateNotifierProvider<SelectedServerNotifier, StoredServer?>((ref) {
  return SelectedServerNotifier(ref.watch(storageServiceProvider));
});

class SelectedServerNotifier extends StateNotifier<StoredServer?> {
  SelectedServerNotifier(this._storage) : super(_storage.loadServer());
  final StorageService _storage;
  Future<void> select(StoredServer server) async {
    state = server;
    await _storage.saveServer(server);
  }
}

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(storageServiceProvider));
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._storage) : super(_storage.loadThemeMode());
  final StorageService _storage;
  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await _storage.saveThemeMode(mode);
  }
}

final apiServiceProvider = Provider<ApiService>((ref) {
  final server = ref.watch(selectedServerProvider);
  if (server == null) throw StateError('Kein Server ausgewählt');
  return ApiService(baseUrl: server.baseUrl, storage: ref.watch(storageServiceProvider));
});

class AuthState {
  const AuthState({this.loading = false, this.authenticated = false, this.error});
  final bool loading;
  final bool authenticated;
  final String? error;
  AuthState copyWith({bool? loading, bool? authenticated, String? error}) => AuthState(
        loading: loading ?? this.loading,
        authenticated: authenticated ?? this.authenticated,
        error: error,
      );
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) => AuthController(ref));

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._ref) : super(const AuthState());
  final Ref _ref;

  Future<void> login(String username, String password, bool remember) async {
    state = const AuthState(loading: true);
    try {
      await _ref.read(apiServiceProvider).login(username, password, remember: remember);
      state = const AuthState(authenticated: true);
    } catch (e) {
      state = AuthState(error: e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> logout() async {
    await _ref.read(apiServiceProvider).logout();
    state = const AuthState();
  }
}

final itemsSearchProvider = StateProvider<String>((ref) => '');
final itemsProvider = FutureProvider.autoDispose<PaginatedResponse<InventoryItem>>((ref) async {
  final search = ref.watch(itemsSearchProvider);
  return ref.watch(apiServiceProvider).items(search: search);
});

final categoriesProvider = FutureProvider.autoDispose<List<Category>>((ref) => ref.watch(apiServiceProvider).categories());
final tagsProvider = FutureProvider.autoDispose<List<Tag>>((ref) => ref.watch(apiServiceProvider).tags());
final locationsProvider = FutureProvider.autoDispose<List<StorageLocation>>((ref) => ref.watch(apiServiceProvider).storageLocations());
final overviewsProvider = FutureProvider.autoDispose<List<Overview>>((ref) => ref.watch(apiServiceProvider).overviews());
final itemDetailProvider = FutureProvider.autoDispose.family<InventoryItem, int>((ref, id) => ref.watch(apiServiceProvider).item(id));

final rememberLoginProvider = StateProvider<bool>((ref) => ref.watch(storageServiceProvider).loadRememberLogin());

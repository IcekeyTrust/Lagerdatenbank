import 'package:dio/dio.dart';

import '../models/models.dart';
import 'storage_service.dart';

class ApiService {
  ApiService({required String baseUrl, required StorageService storage})
      : _storage = storage,
        dio = Dio(BaseOptions(
          baseUrl: '${baseUrl.replaceAll(RegExp(r'/+$'), '')}/api/',
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
          headers: const {'Content-Type': 'application/json'},
        )) {
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final tokens = await _storage.loadTokens();
        if (tokens?.access.isNotEmpty == true) {
          options.headers['Authorization'] = 'Bearer ${tokens!.access}';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final request = error.requestOptions;
        if (error.response?.statusCode == 401 && request.extra['retried'] != true) {
          final refreshed = await refreshToken();
          if (refreshed) {
            request.extra['retried'] = true;
            final tokens = await _storage.loadTokens();
            request.headers['Authorization'] = 'Bearer ${tokens!.access}';
            try {
              final response = await dio.fetch<dynamic>(request);
              return handler.resolve(response);
            } catch (_) {}
          }
        }
        handler.next(error);
      },
    ));
  }

  final Dio dio;
  final StorageService _storage;

  Future<void> login(String username, String password, {required bool remember}) async {
    final response = await dio.post<Map<String, dynamic>>('login/', data: {'username': username, 'password': password});
    final data = response.data ?? <String, dynamic>{};
    final access = (data['access'] ?? data['token'] ?? '').toString();
    final refresh = (data['refresh'] ?? '').toString();
    if (access.isEmpty || refresh.isEmpty) throw Exception('Login-Antwort enthält keine JWT-Tokens.');
    await _storage.saveTokens(AuthTokens(access: access, refresh: refresh));
    await _storage.saveRememberLogin(remember);
  }

  Future<bool> refreshToken() async {
    final tokens = await _storage.loadTokens();
    if (tokens == null || tokens.refresh.isEmpty) return false;
    try {
      final response = await Dio(dio.options).post<Map<String, dynamic>>('refresh/', data: {'refresh': tokens.refresh});
      final access = (response.data?['access'] ?? '').toString();
      if (access.isEmpty) return false;
      await _storage.saveTokens(AuthTokens(access: access, refresh: tokens.refresh));
      return true;
    } catch (_) {
      await _storage.clearTokens();
      return false;
    }
  }

  Future<void> logout() => _storage.clearTokens();

  Future<PaginatedResponse<InventoryItem>> items({String? search}) async {
    final response = await dio.get<Map<String, dynamic>>('items/', queryParameters: {if (search != null && search.isNotEmpty) 'search': search});
    return PaginatedResponse.fromJson(response.data ?? <String, dynamic>{}, InventoryItem.fromJson);
  }

  Future<InventoryItem> item(int id) async {
    final response = await dio.get<Map<String, dynamic>>('items/$id/');
    return InventoryItem.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<InventoryItem> saveItem(Map<String, dynamic> data, {int? id}) async {
    final response = id == null ? await dio.post<Map<String, dynamic>>('items/', data: data) : await dio.patch<Map<String, dynamic>>('items/$id/', data: data);
    return InventoryItem.fromJson(response.data ?? <String, dynamic>{});
  }

  Future<void> adjustQuantity(int id, int delta) => dio.post<void>('items/$id/adjust-quantity/', data: {'delta': delta});
  Future<void> toggleFavorite(int id) => dio.post<void>('items/$id/favorite/');
  Future<void> borrow(int id, String borrower) => dio.post<void>('items/$id/borrow/', data: {'borrower': borrower});
  Future<void> returnBorrowed(int borrowId) => dio.post<void>('borrow/$borrowId/return/');

  Future<List<Category>> categories() async => _list('categories/', Category.fromJson);
  Future<List<Tag>> tags() async => _list('tags/', Tag.fromJson);
  Future<List<StorageLocation>> storageLocations() async => _list('storage-locations/', StorageLocation.fromJson);
  Future<List<Overview>> overviews() async => _list('overviews/', Overview.fromJson);

  Future<List<T>> _list<T>(String path, T Function(Map<String, dynamic>) mapper) async {
    final response = await dio.get<dynamic>(path);
    final data = response.data;
    final list = data is Map<String, dynamic> ? (data['results'] as List? ?? const []) : (data as List? ?? const []);
    return list.whereType<Map>().map((e) => mapper(Map<String, dynamic>.from(e))).toList();
  }
}

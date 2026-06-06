import 'package:dio/dio.dart';

class ServerHealthResult {
  const ServerHealthResult({required this.url, required this.ok, this.message, this.duration});
  final String url;
  final bool ok;
  final String? message;
  final Duration? duration;
}

class HealthService {
  Future<ServerHealthResult> check(String baseUrl) async {
    final normalized = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final started = DateTime.now();
    final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 3), receiveTimeout: const Duration(seconds: 3)));
    try {
      final response = await dio.get<dynamic>('$normalized/api/health/system/');
      final ok = response.statusCode != null && response.statusCode! >= 200 && response.statusCode! < 300;
      return ServerHealthResult(
        url: normalized,
        ok: ok,
        message: ok ? 'Erreichbar' : 'HTTP ${response.statusCode}',
        duration: DateTime.now().difference(started),
      );
    } on DioException catch (e) {
      return ServerHealthResult(url: normalized, ok: false, message: e.message ?? e.type.name, duration: DateTime.now().difference(started));
    } catch (e) {
      return ServerHealthResult(url: normalized, ok: false, message: e.toString(), duration: DateTime.now().difference(started));
    }
  }

  Future<Map<String, ServerHealthResult>> checkMany(Iterable<String> urls) async {
    final unique = urls.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet();
    final results = await Future.wait(unique.map(check));
    return {for (final result in results) result.url: result};
  }
}

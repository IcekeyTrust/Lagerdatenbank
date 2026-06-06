import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class StoredServer {
  const StoredServer({required this.name, required this.baseUrl});
  final String name;
  final String baseUrl;
  Map<String, dynamic> toJson() => {'name': name, 'baseUrl': baseUrl};
  factory StoredServer.fromJson(Map<String, dynamic> json) => StoredServer(
        name: (json['name'] ?? 'Server').toString(),
        baseUrl: (json['baseUrl'] ?? '').toString(),
      );
}

class AuthTokens {
  const AuthTokens({required this.access, required this.refresh});
  final String access;
  final String refresh;
}

class StorageService {
  StorageService(this._prefs);
  final SharedPreferences _prefs;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  Database? _db;

  static const _serverKey = 'selected_server';
  static const _themeKey = 'theme_mode';
  static const _rememberKey = 'remember_login';
  static const _accessKey = 'jwt_access';
  static const _refreshKey = 'jwt_refresh';

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'inventory_mobile.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('CREATE TABLE cache (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at INTEGER NOT NULL)');
      },
    );
    return _db!;
  }

  StoredServer? loadServer() {
    final raw = _prefs.getString(_serverKey);
    if (raw == null) return null;
    return StoredServer.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
  }

  Future<void> saveServer(StoredServer server) => _prefs.setString(_serverKey, jsonEncode(server.toJson()));

  ThemeMode loadThemeMode() {
    switch (_prefs.getString(_themeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> saveThemeMode(ThemeMode mode) => _prefs.setString(_themeKey, mode.name);

  bool loadRememberLogin() => _prefs.getBool(_rememberKey) ?? true;
  Future<void> saveRememberLogin(bool value) => _prefs.setBool(_rememberKey, value);

  Future<AuthTokens?> loadTokens() async {
    final access = await _secure.read(key: _accessKey);
    final refresh = await _secure.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return AuthTokens(access: access, refresh: refresh);
  }

  Future<void> saveTokens(AuthTokens tokens) async {
    await _secure.write(key: _accessKey, value: tokens.access);
    await _secure.write(key: _refreshKey, value: tokens.refresh);
  }

  Future<void> clearTokens() async {
    await _secure.delete(key: _accessKey);
    await _secure.delete(key: _refreshKey);
  }

  Future<void> putCache(String key, String value) async {
    final db = await database;
    await db.insert('cache', {'key': key, 'value': value, 'updated_at': DateTime.now().millisecondsSinceEpoch}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> getCache(String key) async {
    final db = await database;
    final rows = await db.query('cache', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }
}

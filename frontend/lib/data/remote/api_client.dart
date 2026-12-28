import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Konfigurasi runtime koneksi ke Backend FastAPI.
/// Jalankan di Chrome:
/// `flutter run -d chrome --dart-define=USE_DEMO=false --dart-define=API_URL=http://localhost:8000/api/v1`
const bool useDemoMode = bool.fromEnvironment('USE_DEMO', defaultValue: true);
const String _envApiUrl = String.fromEnvironment('API_URL', defaultValue: '');

String get apiBaseUrl {
  if (_envApiUrl.isNotEmpty) return _envApiUrl;
  return kIsWeb
      ? 'http://localhost:8000/api/v1'
      : 'http://10.0.2.2:8000/api/v1';
}

class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  final int statusCode;
  final String code;
  final String message;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class BussnApiClient {
  BussnApiClient({String? baseUrl, http.Client? client})
      : baseUrl = (baseUrl ?? apiBaseUrl).replaceAll(RegExp(r'/+$'), ''),
        _client = client ?? http.Client();

  static const _accessKey = 'bussn_access_token';
  static const _refreshKey = 'bussn_refresh_token';

  final String baseUrl;
  final http.Client _client;

  String? _accessToken;
  String? _refreshToken;
  bool _loaded = false;

  Future<void> _ensureTokensLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    _accessToken = prefs.getString(_accessKey);
    _refreshToken = prefs.getString(_refreshKey);
    _loaded = true;
  }

  Future<bool> hasToken() async {
    await _ensureTokensLoaded();
    return _accessToken != null && _accessToken!.isNotEmpty;
  }

  Future<String?> get refreshToken async {
    await _ensureTokensLoaded();
    return _refreshToken;
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, accessToken);
    await prefs.setString(_refreshKey, refreshToken);
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      request('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      request('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      request('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      request('PATCH', path, body: body);

  Future<dynamic> delete(String path, {Object? body}) =>
      request('DELETE', path, body: body);

  Future<dynamic> postMultipart(
    String path, {
    required String fieldName,
    required List<int> bytes,
    required String filename,
    Map<String, String>? fields,
  }) async {
    await _ensureTokensLoaded();
    final uri = _buildUri(path, null);
    final req = http.MultipartRequest('POST', uri);
    req.headers['Accept'] = 'application/json';
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      req.headers['Authorization'] = 'Bearer $_accessToken';
    }
    if (fields != null) {
      req.fields.addAll(fields);
    }
    req.files.add(
      http.MultipartFile.fromBytes(fieldName, bytes, filename: filename),
    );
    final streamed = await _client.send(req);
    final res = await http.Response.fromStream(streamed);
    final decoded = res.body.isNotEmpty ? jsonDecode(res.body) : null;
    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;
    final err = decoded is Map<String, dynamic>
        ? (decoded['error'] as Map<String, dynamic>?)
        : null;
    throw ApiException(
      statusCode: res.statusCode,
      code: (err?['code'] as String?) ?? 'HTTP_${res.statusCode}',
      message: (err?['message'] as String?) ?? 'Unggah gagal (${res.statusCode}).',
    );
  }

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
    bool retryOn401 = true,
  }) async {
    await _ensureTokensLoaded();
    final uri = _buildUri(path, query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (_accessToken != null && _accessToken!.isNotEmpty)
        'Authorization': 'Bearer $_accessToken',
      if (body != null) 'Content-Type': 'application/json',
    };
    final encodedBody = body != null ? jsonEncode(body) : null;

    final http.Response res;
    switch (method) {
      case 'GET':
        res = await _client.get(uri, headers: headers);
      case 'POST':
        res = await _client.post(uri, headers: headers, body: encodedBody);
      case 'PUT':
        res = await _client.put(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        res = await _client.patch(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        res = await _client.delete(uri, headers: headers, body: encodedBody);
      default:
        throw UnsupportedError('HTTP method tidak didukung: $method');
    }

    if (res.statusCode == 401 &&
        retryOn401 &&
        !path.startsWith('/auth/') &&
        _refreshToken != null &&
        _refreshToken!.isNotEmpty) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return request(
          method,
          path,
          query: query,
          body: body,
          retryOn401: false,
        );
      }
    }

    dynamic decoded;
    if (res.body.isNotEmpty) {
      try {
        decoded = jsonDecode(res.body);
      } catch (_) {
        decoded = res.body;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }

    String code = 'HTTP_${res.statusCode}';
    String message = 'Permintaan gagal (${res.statusCode}).';
    if (decoded is Map<String, dynamic> &&
        decoded['error'] is Map<String, dynamic>) {
      final err = decoded['error'] as Map<String, dynamic>;
      code = (err['code'] as String?) ?? code;
      message = (err['message'] as String?) ?? message;
    }
    throw ApiException(statusCode: res.statusCode, code: code, message: message);
  }

  Future<bool> _tryRefresh() async {
    try {
      final res = await request(
        'POST',
        '/auth/refresh',
        body: {'refresh_token': _refreshToken},
        retryOn401: false,
      );
      if (res is Map<String, dynamic> &&
          res['access_token'] is String &&
          res['refresh_token'] is String) {
        await saveTokens(
          accessToken: res['access_token'] as String,
          refreshToken: res['refresh_token'] as String,
        );
        return true;
      }
    } catch (_) {
      await clearTokens();
    }
    return false;
  }

  Uri _buildUri(String path, Map<String, String>? query) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final base = Uri.parse('$baseUrl$normalizedPath');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }
}

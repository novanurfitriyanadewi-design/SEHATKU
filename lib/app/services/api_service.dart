import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

/// Exception yang dilempar ketika request ke REST API gagal.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Hasil respons autentikasi (login / register) dari REST API.
class AuthResponse {
  final String? token;
  final String? name;
  final String? email;
  final String? message;

  const AuthResponse({
    this.token,
    this.name,
    this.email,
    this.message,
  });
}

/// Model item catatan yang diambil / dikirim ke REST API.
class NoteItem {
  final String id;
  final String title;
  final String content;
  final String? createdAt;

  const NoteItem({
    required this.id,
    required this.title,
    required this.content,
    this.createdAt,
  });

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    return NoteItem(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      title: (json['title'] ?? json['judul'] ?? '').toString(),
      content: (json['content'] ?? json['isi'] ?? '').toString(),
      createdAt: json['createdAt']?.toString() ?? json['created_at']?.toString(),
    );
  }
}

/// Service REST API dengan penyimpanan JWT terenkripsi di [FlutterSecureStorage].
///
/// Setiap request ke endpoint terproteksi otomatis menyertakan header:
/// `Authorization: Bearer <token>`.
class ApiService {
  /// Base URL REST API (default sesuai modul Pertemuan 11: reqres.in).
  static const String defaultBaseUrl = 'https://reqres.in/api';
  static const String defaultApiKey = '';
  static const String tokenStorageKey = 'token';
  static const String userNameStorageKey = 'user_name';
  static const String userEmailStorageKey = 'user_email';

  final String baseUrl;
  final String apiKey;
  final http.Client _client;
  final FlutterSecureStorage _secureStorage;

  ApiService({
    this.baseUrl = defaultBaseUrl,
    this.apiKey = defaultApiKey,
    http.Client? client,
    FlutterSecureStorage? secureStorage,
  })  : _client = client ?? http.Client(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  Future<void> saveToken(String token) {
    return _secureStorage.write(key: tokenStorageKey, value: token);
  }

  Future<String?> readToken() {
    return _secureStorage.read(key: tokenStorageKey);
  }

  Future<void> deleteToken() {
    return _secureStorage.delete(key: tokenStorageKey);
  }

  Future<void> saveUserProfile({String? name, String? email}) async {
    if (name != null) {
      await _secureStorage.write(key: userNameStorageKey, value: name);
    }
    if (email != null) {
      await _secureStorage.write(key: userEmailStorageKey, value: email);
    }
  }

  Future<({String? name, String? email})> readUserProfile() async {
    final name = await _secureStorage.read(key: userNameStorageKey);
    final email = await _secureStorage.read(key: userEmailStorageKey);
    return (name: name, email: email);
  }

  Future<void> clearSession() async {
    await _secureStorage.delete(key: tokenStorageKey);
    await _secureStorage.delete(key: userNameStorageKey);
    await _secureStorage.delete(key: userEmailStorageKey);
  }

  Uri _uri(String path) {
    final cleanBase =
        baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$cleanBase$cleanPath');
  }

  Future<Map<String, String>> _buildHeaders({bool requiresAuth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (apiKey.isNotEmpty) 'x-api-key': apiKey,
    };

    if (requiresAuth) {
      final token = await readToken();
      if (token == null || token.isEmpty) {
        throw const ApiException(
          'Sesi login tidak ditemukan. Silakan login kembali.',
          statusCode: 401,
        );
      }
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  dynamic _decodeBody(http.Response response) {
    if (response.body.isEmpty) return null;
    try {
      return jsonDecode(response.body);
    } catch (_) {
      return response.body;
    }
  }

  String _extractErrorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final msg = decoded['message'] ?? decoded['error'] ?? decoded['msg'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
    }
    return 'Permintaan gagal (kode $statusCode).';
  }

  Future<dynamic> get(String path, {bool requiresAuth = true}) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final response = await _client
        .get(_uri(path), headers: headers)
        .timeout(const Duration(seconds: 15));
    return _handleResponse(response);
  }

  Future<dynamic> post(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final response = await _client
        .post(
          _uri(path),
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(const Duration(seconds: 15));
    return _handleResponse(response);
  }

  Future<dynamic> delete(String path, {bool requiresAuth = true}) async {
    final headers = await _buildHeaders(requiresAuth: requiresAuth);
    final response = await _client
        .delete(_uri(path), headers: headers)
        .timeout(const Duration(seconds: 15));
    return _handleResponse(response);
  }

  dynamic _handleResponse(http.Response response) {
    final decoded = _decodeBody(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }
    throw ApiException(
      _extractErrorMessage(decoded, response.statusCode),
      statusCode: response.statusCode,
    );
  }

  /// POST /login — server membalas dengan JWT jika email & password cocok.
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final decoded = await post(
      '/login',
      requiresAuth: false,
      body: {
        'email': email,
        'password': password,
      },
    );

    if (decoded is! Map<String, dynamic>) {
      throw const ApiException('Format respons login tidak valid.');
    }

    final nestedData = decoded['data'];
    final token = (decoded['token'] ??
            decoded['access_token'] ??
            decoded['jwt'] ??
            (nestedData is Map<String, dynamic>
                ? (nestedData['token'] ?? nestedData['access_token'])
                : null))
        ?.toString();

    if (token == null || token.isEmpty) {
      throw const ApiException('Token JWT tidak ditemukan pada respons server.');
    }

    final userMap = decoded['user'] is Map<String, dynamic>
        ? decoded['user'] as Map<String, dynamic>
        : (nestedData is Map<String, dynamic> &&
                nestedData['user'] is Map<String, dynamic>
            ? nestedData['user'] as Map<String, dynamic>
            : null);

    return AuthResponse(
      token: token,
      name: (userMap?['nama'] ?? userMap?['name'])?.toString(),
      email: (userMap?['email'] ?? email).toString(),
      message: decoded['message']?.toString(),
    );
  }

  /// POST /register — mendaftarkan pengguna baru ke REST API.
  Future<AuthResponse> register({
    required String nama,
    required String email,
    required String password,
  }) async {
    final decoded = await post(
      '/register',
      requiresAuth: false,
      body: {
        'nama': nama,
        'name': nama,
        'email': email,
        'password': password,
      },
    );

    if (decoded is! Map<String, dynamic>) {
      return AuthResponse(name: nama, email: email);
    }

    final nestedData = decoded['data'];
    final token = (decoded['token'] ??
            decoded['access_token'] ??
            (nestedData is Map<String, dynamic>
                ? (nestedData['token'] ?? nestedData['access_token'])
                : null))
        ?.toString();

    return AuthResponse(
      token: token != null && token.isNotEmpty ? token : null,
      name: nama,
      email: email,
      message: decoded['message']?.toString(),
    );
  }

  /// GET /catatan — mengambil daftar catatan milik pengguna (dengan header Authorization).
  Future<List<NoteItem>> getCatatan() async {
    final decoded = await get('/catatan', requiresAuth: true);
    final rawList = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded['notes'] ?? decoded['catatan'] ?? [])
            : []);

    if (rawList is! List) return [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(NoteItem.fromJson)
        .toList();
  }

  /// POST /catatan — membuat catatan baru (dengan header Authorization).
  Future<NoteItem> createCatatan({
    required String title,
    required String content,
  }) async {
    final decoded = await post(
      '/catatan',
      requiresAuth: true,
      body: {
        'title': title,
        'judul': title,
        'content': content,
        'isi': content,
      },
    );

    if (decoded is Map<String, dynamic>) {
      final data = decoded['data'] is Map<String, dynamic>
          ? decoded['data'] as Map<String, dynamic>
          : decoded;
      return NoteItem.fromJson(data);
    }
    return NoteItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      content: content,
    );
  }

  /// DELETE /catatan/:id — menghapus catatan berdasarkan ID (dengan header Authorization).
  Future<void> deleteCatatan(String id) async {
    await delete('/catatan/$id', requiresAuth: true);
  }
}

import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

const apiBaseUrl = String.fromEnvironment('SPORTAPP_API_URL',
    defaultValue: 'https://antibody-figure-anyplace.ngrok-free.dev/api');

class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);
  @override
  String toString() => message;
}

class SportApi {
  SportApi({http.Client? client, String baseUrl = apiBaseUrl})
      : _client = client ?? http.Client(),
        baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), '');
  final http.Client _client;
  final String baseUrl;
  String? _token;
  void Function()? onUnauthorized;
  void logout() => _token = null;
  void close() => _client.close();

  Future<Map<String, dynamic>> request(String method, String path,
      {Map<String, dynamic>? body, bool authenticated = true}) async {
    final token = _token;
    if (authenticated && token == null) {
      throw const ApiException('Silakan login kembali.', 401);
    }
    final req = http.Request(method, Uri.parse('$baseUrl$path'))
      ..followRedirects = false
      ..headers.addAll({
        'Accept': 'application/json',
        'ngrok-skip-browser-warning': 'true',
        if (authenticated) 'Authorization': 'Bearer $token',
      });
    if (body != null) {
      req.headers['Content-Type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    late http.Response res;
    try {
      res = await _client.send(req).then(http.Response.fromStream)
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw const ApiException('Waktu koneksi habis. Periksa Ngrok dan Express.');
    } on http.ClientException {
      throw const ApiException('Backend tidak dapat dihubungi. Periksa internet, Express dan Ngrok.');
    } on Exception {
      throw const ApiException('Koneksi API gagal. Periksa URL dan jaringan.');
    }
    if (res.statusCode == 401 && authenticated && _token == token) {
      logout();
      onUnauthorized?.call();
    }
    dynamic json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      throw ApiException('Respons bukan JSON (HTTP ${res.statusCode}). Periksa URL API dan Ngrok.', res.statusCode);
    }
    if (json is! Map<String, dynamic>) {
      throw ApiException('Format respons API tidak sesuai.', res.statusCode);
    }
    if (res.statusCode < 200 || res.statusCode >= 300 || json['success'] != true) {
      throw ApiException('${json['message'] ?? 'Request gagal'} (HTTP ${res.statusCode})', res.statusCode);
    }
    return json;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final result = await request('POST', '/auth/login', authenticated: false,
        body: {'email': email, 'password': password});
    final data = result['data'];
    if (data is! Map<String, dynamic> || data['token'] is! String ||
        (data['token'] as String).isEmpty || data['user'] is! Map<String, dynamic>) {
      throw const ApiException('Respons login tidak lengkap.');
    }
    _token = data['token'] as String;
    return Map<String, dynamic>.from(data['user'] as Map);
  }

  Future<void> register(String name, String email, String password) async {
    await request('POST', '/auth/register', authenticated: false,
        body: {'name': name, 'email': email, 'password': password});
  }

  Future<Map<String, dynamic>> me() async =>
      Map<String, dynamic>.from((await request('GET', '/auth/me'))['data'] as Map);

  Future<List<Court>> courts() async =>
      ((await request('GET', '/lapangan'))['data'] as List)
          .map((e) => Court.fromJson(Map<String, dynamic>.from(e as Map))).toList();

  Future<Court> detail(int id) async => Court.fromJson(
      Map<String, dynamic>.from((await request('GET', '/lapangan/$id'))['data'] as Map));

  Future<void> saveCourt(Map<String, dynamic> data, {int? id}) async {
    await request(id == null ? 'POST' : 'PUT',
        id == null ? '/lapangan' : '/lapangan/$id', body: data);
  }

  Future<void> deleteCourt(int id) async {
    await request('DELETE', '/lapangan/$id');
  }
}

class Court {
  const Court({required this.id, required this.name, required this.sportType,
    required this.location, required this.pricePerHour, required this.description,
    required this.isActive});
  final int id, pricePerHour;
  final String name, sportType, location;
  final String? description;
  final bool isActive;
  factory Court.fromJson(Map<String, dynamic> json) => Court(
    id: json['id'] as int, name: json['name'] as String,
    sportType: json['sportType'] as String, location: json['location'] as String,
    pricePerHour: json['pricePerHour'] as int,
    description: json['description'] as String?, isActive: json['isActive'] as bool,
  );
}

String rupiah(int value) => 'Rp${value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.')}';

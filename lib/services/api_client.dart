import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    String? baseUrl,
    String? Function()? tokenProvider,
    this.timeout = const Duration(seconds: 15),
  }) : baseUrl = baseUrl ?? ApiConfig.baseUrl,
       _tokenProvider = tokenProvider;

  final String baseUrl;
  final String? Function()? _tokenProvider;
  final Duration timeout;

  String get serverBaseUrl {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    if (cleanBase.toLowerCase().endsWith('/api')) {
      return cleanBase.substring(0, cleanBase.length - 4);
    }
    return cleanBase;
  }

  Uri uri(String path, [Map<String, dynamic>? query]) {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        params[key] = value.toString();
      }
    });
    return Uri.parse(
      '$cleanBase/$cleanPath',
    ).replace(queryParameters: params.isEmpty ? null : params);
  }

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) {
    return _send(() => http.get(uri(path, query), headers: _headers()));
  }

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) {
    return _send(
      () => http.post(uri(path), headers: _headers(), body: jsonEncode(body)),
    );
  }

  Future<dynamic> put(String path, [Map<String, dynamic>? body]) {
    return _send(
      () => http.put(uri(path), headers: _headers(), body: jsonEncode(body)),
    );
  }

  Future<dynamic> delete(String path) {
    return _send(() => http.delete(uri(path), headers: _headers()));
  }

  Future<dynamic> postMultipart(
    String path, {
    required String fieldName,
    required String fileName,
    required List<int> bytes,
    Map<String, String>? fields,
  }) {
    return _send(() async {
      final request = http.MultipartRequest('POST', uri(path));
      final token = _tokenProvider?.call();
      request.headers['Accept'] = 'application/json';
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.fields.addAll(fields ?? const {});
      request.files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName),
      );
      return http.Response.fromStream(await request.send());
    });
  }

  Map<String, String> _headers() {
    final token = _tokenProvider?.call();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(timeout);
      final body = utf8.decode(response.bodyBytes);
      final decoded = body.isEmpty ? null : _tryDecode(body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      throw ApiException(response.statusCode, _messageFrom(decoded, body));
    } on TimeoutException {
      throw const ApiException(
        408,
        'Kết nối quá thời gian. Hãy kiểm tra API đang chạy, địa chỉ IP và mạng LAN/Wi-Fi.',
      );
    } on SocketException {
      throw const ApiException(
        0,
        'Không thể kết nối máy chủ. Hãy kiểm tra Wi-Fi, địa chỉ API và bảo đảm điện thoại cùng mạng với máy tính.',
      );
    } on http.ClientException {
      throw const ApiException(
        0,
        'Mất kết nối đến API. Hãy kiểm tra lại mạng và thử lại.',
      );
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        0,
        'Không thể hoàn tất yêu cầu đến API. Hãy kiểm tra API đang chạy và thử lại. Chi tiết: $e',
      );
    }
  }

  dynamic _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return body;
    }
  }

  String _messageFrom(dynamic decoded, String fallback) {
    if (decoded is String) return decoded;
    if (decoded is Map<String, dynamic>) {
      return decoded['message']?.toString() ??
          decoded['title']?.toString() ??
          decoded['error']?.toString() ??
          fallback;
    }
    return fallback.isEmpty ? 'Lỗi kết nối API.' : fallback;
  }
}

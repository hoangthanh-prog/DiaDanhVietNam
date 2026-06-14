import 'package:flutter/foundation.dart';

import '../models/api_models.dart';
import 'api_client.dart';

class DiaDanhApiService {
  DiaDanhApiService(this._client);

  final ApiClient _client;

  String get baseUrl => _client.baseUrl;
  String get fileBaseUrl => _client.serverBaseUrl;

  Future<PagedResponse<DiaDanhDto>> getDiaDanhs({
    String? keyword,
    int? maTinh,
    int? maDanhMuc,
    String? sapXep,
    int page = 1,
    int pageSize = 100,
  }) async {
    final json = await _client.get('dia-danh', {
      'keyword': keyword,
      'maTinh': maTinh,
      'maDanhMuc': maDanhMuc,
      'sapXep': sapXep ?? 'moi-nhat',
      'page': page,
      'pageSize': pageSize,
    });
    return PagedResponse.fromJson(
      json as Map<String, dynamic>,
      DiaDanhDto.fromJson,
    );
  }

  Future<DiaDanhDto> getDiaDanh(int id) async {
    final json = await _client.get('dia-danh/$id');
    return DiaDanhDto.fromJson(json as Map<String, dynamic>);
  }

  Future<List<DiaDanhDto>> getDiaDanhsInBounds({
    required double minLat,
    required double maxLat,
    required double minLng,
    required double maxLng,
    int take = 30,
  }) async {
    final json = await _client.get('dia-danh/trong-khu-vuc', {
      'minLat': minLat,
      'maxLat': maxLat,
      'minLng': minLng,
      'maxLng': maxLng,
      'take': take,
    });
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(DiaDanhDto.fromJson)
        .toList();
  }

  Future<List<HinhAnhDto>> getHinhAnh(int maDiaDanh) async {
    final json = await _client.get('HinhAnh/dia-danh/$maDiaDanh');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(HinhAnhDto.fromJson)
        .toList();
  }

  Future<List<ProvinceDto>> getProvinces() async {
    final json = await _client.get('tinh-thanh');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(ProvinceDto.fromJson)
        .toList();
  }

  Future<List<CategoryDto>> getCategories() async {
    final json = await _client.get('danh-muc');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(CategoryDto.fromJson)
        .toList();
  }

  Future<int> createDiaDanh(DiaDanhDto dto) async {
    final json = await _client.post('dia-danh', dto.toRequestJson());
    if (json is Map<String, dynamic>) {
      final value = json['maDiaDanh'] ?? json['MaDiaDanh'];
      if (value is int) {
        debugPrint(
          '[DiaDanhApiService] createDiaDanh: Created landmark with ID=$value',
        );
        return value;
      }
      final parsed = int.tryParse(value?.toString() ?? '');
      if (parsed != null) {
        debugPrint(
          '[DiaDanhApiService] createDiaDanh: Created landmark with ID=$parsed (parsed)',
        );
        return parsed;
      }
      debugPrint(
        '[DiaDanhApiService] createDiaDanh: Invalid response format: $json',
      );
    } else {
      debugPrint(
        '[DiaDanhApiService] createDiaDanh: Expected Map response, got ${json.runtimeType}',
      );
    }
    throw const ApiException(
      500,
      'API đã thêm địa danh nhưng không trả về mã địa danh mới.',
    );
  }

  Future<void> updateDiaDanh(DiaDanhDto dto) async {
    await _client.put('dia-danh/${dto.maDiaDanh}', dto.toRequestJson());
  }

  Future<void> deleteDiaDanh(int id) async {
    await _client.delete('dia-danh/$id');
  }
}

class AuthApiService {
  AuthApiService(this._client);

  final ApiClient _client;

  Future<AuthSession> login({
    required String email,
    required String password,
    required bool admin,
  }) async {
    final json = await _client.post(admin ? 'auth/admin-login' : 'auth/login', {
      'email': email,
      'matKhau': password,
    });
    return AuthSession.fromJson(json as Map<String, dynamic>);
  }

  Future<void> register({
    required String hoTen,
    required String email,
    required String password,
  }) async {
    await _client.post('auth/register', {
      'hoTen': hoTen,
      'email': email,
      'matKhau': password,
    });
  }

  Future<AuthUser> getMe() async {
    final json = await _client.get('auth/me');
    return AuthUser.fromJson(json as Map<String, dynamic>);
  }

  Future<void> updateProfile(String hoTen) async {
    await _client.put('auth/update-profile', {'hoTen': hoTen});
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    await _client.put('auth/change-password', {
      'matKhauCu': oldPassword,
      'matKhauMoi': newPassword,
    });
  }

  Future<void> logout() async {
    await _client.post('auth/logout');
  }
}

import '../models/api_models.dart';
import 'api_client.dart';

class TimKiemApiService {
  TimKiemApiService(this._client);

  final ApiClient _client;

  Future<PagedResponse<TimKiemDiaDanhDto>> searchDiaDanh({
    String? keyword,
    int? maTinh,
    int? maDanhMuc,
    double? minGia,
    double? maxGia,
    String? sapXep,
    int page = 1,
    int pageSize = 10,
  }) async {
    final json = await _client.get('tim-kiem/dia-danh', {
      'keyword': keyword,
      'maTinh': maTinh,
      'maDanhMuc': maDanhMuc,
      'minGia': minGia,
      'maxGia': maxGia,
      'sapXep': sapXep,
      'page': page,
      'pageSize': pageSize,
    });
    return PagedResponse.fromJson(
      json as Map<String, dynamic>,
      TimKiemDiaDanhDto.fromJson,
    );
  }

  Future<List<TimKiemDiaDanhDto>> goiY({int take = 10}) async {
    final json = await _client.get('tim-kiem/goi-y', {'take': take});
    return _list(json);
  }

  Future<List<TimKiemDiaDanhDto>> noiBat({int take = 10}) async {
    final json = await _client.get('tim-kiem/noi-bat', {'take': take});
    return _list(json);
  }

  Future<List<TimKiemDiaDanhDto>> ganDay({
    required double viDo,
    required double kinhDo,
    int take = 10,
  }) async {
    final json = await _client.get('tim-kiem/gan-day', {
      'viDo': viDo,
      'kinhDo': kinhDo,
      'take': take,
    });
    return _list(json);
  }

  List<TimKiemDiaDanhDto> _list(dynamic json) {
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(TimKiemDiaDanhDto.fromJson)
        .toList();
  }
}

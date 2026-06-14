import 'api_client.dart';

class AdminApiService {
  AdminApiService(this.client);

  final ApiClient client;

  Future<List<Map<String, dynamic>>> categories() async =>
      _list(await client.get('danh-muc'));
  Future<void> createCategory(String name, String description) async {
    await client.post('danh-muc', {
      'tenDanhMuc': name,
      'moTa': description.trim().isEmpty ? null : description.trim(),
    });
  }

  Future<void> updateCategory(int id, String name, String description) async {
    await client.put('danh-muc/$id', {
      'tenDanhMuc': name,
      'moTa': description.trim().isEmpty ? null : description.trim(),
    });
  }

  Future<void> deleteCategory(int id) async {
    await client.delete('danh-muc/$id');
  }

  Future<Map<String, dynamic>> users({int page = 1}) async =>
      await client.get('nguoi-dung', {'page': page, 'pageSize': 50});
  Future<void> setUserLocked(int id, bool locked) async {
    await client.put('nguoi-dung/$id/${locked ? 'khoa' : 'mo-khoa'}');
  }

  Future<Map<String, dynamic>> overview() async =>
      await client.get('thong-ke/tong-quan');
  Future<List<Map<String, dynamic>>> topRated() async =>
      _list(await client.get('thong-ke/top-danh-gia'));
  Future<List<Map<String, dynamic>>> topFavorite() async =>
      _list(await client.get('thong-ke/top-yeu-thich'));
  Future<List<Map<String, dynamic>>> byProvince() async =>
      _list(await client.get('thong-ke/dia-danh-theo-tinh'));
  Future<List<Map<String, dynamic>>> byCategory() async =>
      _list(await client.get('thong-ke/dia-danh-theo-danh-muc'));

  Future<Map<String, dynamic>> logs() async =>
      await client.get('nhat-ky-quan-tri', {'pageSize': 100});

  Future<List<Map<String, dynamic>>> images(int landmarkId) async =>
      _list(await client.get('HinhAnh/dia-danh/$landmarkId'));
  Future<void> setCover(int imageId) async {
    await client.put('HinhAnh/$imageId/anh-dai-dien');
  }

  Future<void> deleteImage(int imageId) async {
    await client.delete('HinhAnh/$imageId');
  }

  Future<void> uploadImage({
    required int landmarkId,
    required String fileName,
    required List<int> bytes,
    required String description,
  }) async {
    await client.postMultipart(
      'HinhAnh/upload',
      fieldName: 'File',
      fileName: fileName,
      bytes: bytes,
      fields: {
        'MaDiaDanh': '$landmarkId',
        if (description.trim().isNotEmpty) 'MoTa': description.trim(),
      },
    );
  }

  Future<List<Map<String, dynamic>>> admins() async =>
      _list(await client.get('admin'));
  Future<void> createAdmin(Map<String, dynamic> data) async {
    await client.post('admin', data);
  }

  Future<void> updateAdmin(int id, Map<String, dynamic> data) async {
    await client.put('admin/$id', data);
  }

  Future<void> setAdminLocked(int id, bool locked) async {
    await client.put('admin/$id/${locked ? 'khoa' : 'mo-khoa'}');
  }

  Future<void> deleteAdmin(int id) async {
    await client.delete('admin/$id');
  }

  List<Map<String, dynamic>> _list(dynamic json) {
    if (json == null) return [];
    if (json is! List) return [];
    return (json as List).whereType<Map<String, dynamic>>().toList();
  }
}

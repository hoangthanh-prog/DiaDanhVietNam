import 'landmark.dart';

class PagedResponse<T> {
  final int total;
  final int page;
  final int pageSize;
  final List<T> data;

  const PagedResponse({
    required this.total,
    required this.page,
    required this.pageSize,
    required this.data,
  });

  factory PagedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) parser,
  ) {
    final items = (json['data'] ?? json['Data'] ?? []) as List;
    return PagedResponse(
      total: _asInt(json['total'] ?? json['Total']),
      page: _asInt(json['page'] ?? json['Page']),
      pageSize: _asInt(json['pageSize'] ?? json['PageSize']),
      data: items.whereType<Map<String, dynamic>>().map(parser).toList(),
    );
  }
}

class DiaDanhDto {
  final int maDiaDanh;
  final String tenDiaDanh;
  final int maTinh;
  final int maDanhMuc;
  final String tenTinh;
  final String tenDanhMuc;
  final String diaChi;
  final String moTaNgan;
  final String moTaChiTiet;
  final double? giaVe;
  final String gioMoCua;
  final String thoiDiemPhuHop;
  final double? kinhDo;
  final double? viDo;
  final double diemTrungBinh;
  final int soLuotDanhGia;
  final int soLuotYeuThich;
  final String anhDaiDien;
  final bool trangThai;

  const DiaDanhDto({
    required this.maDiaDanh,
    required this.tenDiaDanh,
    required this.maTinh,
    required this.maDanhMuc,
    required this.tenTinh,
    required this.tenDanhMuc,
    required this.diaChi,
    required this.moTaNgan,
    required this.moTaChiTiet,
    required this.giaVe,
    required this.gioMoCua,
    required this.thoiDiemPhuHop,
    required this.kinhDo,
    required this.viDo,
    required this.diemTrungBinh,
    required this.soLuotDanhGia,
    required this.soLuotYeuThich,
    required this.anhDaiDien,
    required this.trangThai,
  });

  DiaDanhDto copyWith({int? maDiaDanh}) {
    return DiaDanhDto(
      maDiaDanh: maDiaDanh ?? this.maDiaDanh,
      tenDiaDanh: tenDiaDanh,
      maTinh: maTinh,
      maDanhMuc: maDanhMuc,
      tenTinh: tenTinh,
      tenDanhMuc: tenDanhMuc,
      diaChi: diaChi,
      moTaNgan: moTaNgan,
      moTaChiTiet: moTaChiTiet,
      giaVe: giaVe,
      gioMoCua: gioMoCua,
      thoiDiemPhuHop: thoiDiemPhuHop,
      kinhDo: kinhDo,
      viDo: viDo,
      diemTrungBinh: diemTrungBinh,
      soLuotDanhGia: soLuotDanhGia,
      soLuotYeuThich: soLuotYeuThich,
      anhDaiDien: anhDaiDien,
      trangThai: trangThai,
    );
  }

  factory DiaDanhDto.fromJson(Map<String, dynamic> json) {
    return DiaDanhDto(
      maDiaDanh: _asInt(_pick(json, 'maDiaDanh', 'MaDiaDanh')),
      tenDiaDanh: _asString(_pick(json, 'tenDiaDanh', 'TenDiaDanh')),
      maTinh: _asInt(_pick(json, 'maTinh', 'MaTinh')),
      maDanhMuc: _asInt(_pick(json, 'maDanhMuc', 'MaDanhMuc')),
      tenTinh: _asString(_pick(json, 'tenTinh', 'TenTinh')),
      tenDanhMuc: _asString(_pick(json, 'tenDanhMuc', 'TenDanhMuc')),
      diaChi: _asString(_pick(json, 'diaChi', 'DiaChi')),
      moTaNgan: _asString(_pick(json, 'moTaNgan', 'MoTaNgan')),
      moTaChiTiet: _asString(_pick(json, 'moTaChiTiet', 'MoTaChiTiet')),
      giaVe: _asNullableDouble(_pick(json, 'giaVe', 'GiaVe')),
      gioMoCua: _asString(_pick(json, 'gioMoCua', 'GioMoCua')),
      thoiDiemPhuHop: _asString(
        _pick(json, 'thoiDiemPhuHop', 'ThoiDiemPhuHop'),
      ),
      kinhDo: _asNullableDouble(_pick(json, 'kinhDo', 'KinhDo')),
      viDo: _asNullableDouble(_pick(json, 'viDo', 'ViDo')),
      diemTrungBinh: _asDouble(_pick(json, 'diemTrungBinh', 'DiemTrungBinh')),
      soLuotDanhGia: _asInt(_pick(json, 'soLuotDanhGia', 'SoLuotDanhGia')),
      soLuotYeuThich: _asInt(_pick(json, 'soLuotYeuThich', 'SoLuotYeuThich')),
      anhDaiDien: _asString(_pick(json, 'anhDaiDien', 'AnhDaiDien')),
      trangThai: _asBool(_pick(json, 'trangThai', 'TrangThai'), fallback: true),
    );
  }

  Map<String, dynamic> toRequestJson() {
    return {
      'tenDiaDanh': tenDiaDanh,
      'maTinh': maTinh,
      'maDanhMuc': maDanhMuc,
      'diaChi': diaChi.trim().isEmpty ? null : diaChi.trim(),
      'moTaNgan': moTaNgan.trim().isEmpty ? null : moTaNgan.trim(),
      'moTaChiTiet': moTaChiTiet.trim().isEmpty ? null : moTaChiTiet.trim(),
      'giaVe': giaVe,
      'gioMoCua': gioMoCua.trim().isEmpty ? null : gioMoCua.trim(),
      'thoiDiemPhuHop': thoiDiemPhuHop.trim().isEmpty
          ? null
          : thoiDiemPhuHop.trim(),
      'kinhDo': kinhDo,
      'viDo': viDo,
    };
  }

  Landmark toLandmark(String baseUrl) {
    final category = _categoryFromMaDanhMuc(maDanhMuc);
    final short = moTaNgan.isNotEmpty ? moTaNgan : tenDanhMuc;
    final detail = moTaChiTiet.isNotEmpty ? moTaChiTiet : short;
    final image = _absoluteUrl(baseUrl, anhDaiDien);

    return Landmark(
      id: maDiaDanh.toString(),
      nameVi: tenDiaDanh,
      nameEn: tenDiaDanh,
      locationVi: tenTinh,
      locationEn: tenTinh,
      rating: soLuotDanhGia > 0 ? diemTrungBinh : 0,
      raterCount: soLuotDanhGia,
      category: category,
      coordinate: Coordinate(
        latitude: viDo ?? 16.0471,
        longitude: kinhDo ?? 108.2068,
      ),
      imageUrl: image,
      descriptionVi: detail,
      descriptionEn: detail,
      addressVi: diaChi.isNotEmpty ? diaChi : tenTinh,
      addressEn: diaChi.isNotEmpty ? diaChi : tenTinh,
      highlightsVi: [
        if (tenDanhMuc.isNotEmpty) tenDanhMuc,
        if (gioMoCua.isNotEmpty) 'Giờ mở cửa: $gioMoCua',
        if (giaVe != null) 'Giá vé: ${giaVe!.toStringAsFixed(0)} VND',
        if (thoiDiemPhuHop.isNotEmpty) thoiDiemPhuHop,
      ],
      highlightsEn: [
        if (tenDanhMuc.isNotEmpty) tenDanhMuc,
        if (gioMoCua.isNotEmpty) 'Giờ mở cửa: $gioMoCua',
        if (giaVe != null) 'Giá vé: ${giaVe!.toStringAsFixed(0)} VND',
        if (thoiDiemPhuHop.isNotEmpty) thoiDiemPhuHop,
      ],
    );
  }

  String get id => maDiaDanh.toString();
}

class TimKiemDiaDanhDto {
  final int maDiaDanh;
  final String tenDiaDanh;
  final int maTinh;
  final String tenTinh;
  final int maDanhMuc;
  final String tenDanhMuc;
  final String diaChi;
  final String moTaNgan;
  final double? giaVe;
  final double? kinhDo;
  final double? viDo;
  final String anhDaiDien;
  final double diemTrungBinh;
  final int soLuotDanhGia;
  final int soLuotYeuThich;

  const TimKiemDiaDanhDto({
    required this.maDiaDanh,
    required this.tenDiaDanh,
    required this.maTinh,
    required this.tenTinh,
    required this.maDanhMuc,
    required this.tenDanhMuc,
    required this.diaChi,
    required this.moTaNgan,
    required this.giaVe,
    required this.kinhDo,
    required this.viDo,
    required this.anhDaiDien,
    required this.diemTrungBinh,
    required this.soLuotDanhGia,
    required this.soLuotYeuThich,
  });

  factory TimKiemDiaDanhDto.fromJson(Map<String, dynamic> json) {
    return TimKiemDiaDanhDto(
      maDiaDanh: _asInt(_pick(json, 'maDiaDanh', 'MaDiaDanh')),
      tenDiaDanh: _asString(_pick(json, 'tenDiaDanh', 'TenDiaDanh')),
      maTinh: _asInt(_pick(json, 'maTinh', 'MaTinh')),
      tenTinh: _asString(_pick(json, 'tenTinh', 'TenTinh')),
      maDanhMuc: _asInt(_pick(json, 'maDanhMuc', 'MaDanhMuc')),
      tenDanhMuc: _asString(_pick(json, 'tenDanhMuc', 'TenDanhMuc')),
      diaChi: _asString(_pick(json, 'diaChi', 'DiaChi')),
      moTaNgan: _asString(_pick(json, 'moTaNgan', 'MoTaNgan')),
      giaVe: _asNullableDouble(_pick(json, 'giaVe', 'GiaVe')),
      kinhDo: _asNullableDouble(_pick(json, 'kinhDo', 'KinhDo')),
      viDo: _asNullableDouble(_pick(json, 'viDo', 'ViDo')),
      anhDaiDien: _asString(_pick(json, 'anhDaiDien', 'AnhDaiDien')),
      diemTrungBinh: _asDouble(_pick(json, 'diemTrungBinh', 'DiemTrungBinh')),
      soLuotDanhGia: _asInt(_pick(json, 'soLuotDanhGia', 'SoLuotDanhGia')),
      soLuotYeuThich: _asInt(_pick(json, 'soLuotYeuThich', 'SoLuotYeuThich')),
    );
  }

  Landmark toLandmark(String baseUrl) {
    final category = _categoryFromMaDanhMuc(maDanhMuc);
    final short = moTaNgan.isNotEmpty ? moTaNgan : tenDanhMuc;
    final image = _absoluteUrl(baseUrl, anhDaiDien);

    return Landmark(
      id: maDiaDanh.toString(),
      nameVi: tenDiaDanh,
      nameEn: tenDiaDanh,
      locationVi: tenTinh,
      locationEn: tenTinh,
      rating: soLuotDanhGia > 0 ? diemTrungBinh : 0,
      raterCount: soLuotDanhGia,
      category: category,
      coordinate: Coordinate(
        latitude: viDo ?? 16.0471,
        longitude: kinhDo ?? 108.2068,
      ),
      imageUrl: image,
      descriptionVi: short,
      descriptionEn: short,
      addressVi: diaChi.isNotEmpty ? diaChi : tenTinh,
      addressEn: diaChi.isNotEmpty ? diaChi : tenTinh,
      highlightsVi: [
        if (tenDanhMuc.isNotEmpty) tenDanhMuc,
        if (giaVe != null) 'Giá vé: ${giaVe!.toStringAsFixed(0)} VND',
      ],
      highlightsEn: [
        if (tenDanhMuc.isNotEmpty) tenDanhMuc,
        if (giaVe != null) 'Giá vé: ${giaVe!.toStringAsFixed(0)} VND',
      ],
    );
  }
}

class HinhAnhDto {
  final int maHinhAnh;
  final String duongDanAnh;
  final String moTa;
  final bool laAnhDaiDien;

  const HinhAnhDto({
    required this.maHinhAnh,
    required this.duongDanAnh,
    required this.moTa,
    required this.laAnhDaiDien,
  });

  factory HinhAnhDto.fromJson(Map<String, dynamic> json) {
    return HinhAnhDto(
      maHinhAnh: _asInt(_pick(json, 'maHinhAnh', 'MaHinhAnh')),
      duongDanAnh: _asString(_pick(json, 'duongDanAnh', 'DuongDanAnh')),
      moTa: _asString(_pick(json, 'moTa', 'MoTa')),
      laAnhDaiDien: _asBool(_pick(json, 'laAnhDaiDien', 'LaAnhDaiDien')),
    );
  }
}

class AuthSession {
  final String token;
  final AuthUser user;

  const AuthSession({required this.token, required this.user});

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final userJson =
        (json['user'] ?? json['User'] ?? {}) as Map<String, dynamic>;
    return AuthSession(
      token: _asString(json['token'] ?? json['Token']),
      user: AuthUser.fromJson(userJson),
    );
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'user': {
      'maTaiKhoan': user.id,
      'hoTen': user.hoTen,
      'email': user.email,
      'vaiTro': user.vaiTro,
    },
  };
}

class AuthUser {
  final int id;
  final String hoTen;
  final String email;
  final String vaiTro;

  const AuthUser({
    required this.id,
    required this.hoTen,
    required this.email,
    required this.vaiTro,
  });

  bool get isAdmin =>
      vaiTro == 'Admin' || vaiTro == 'SuperAdmin' || vaiTro == 'ContentManager';

  AuthUser copyWith({String? hoTen}) {
    return AuthUser(
      id: id,
      hoTen: hoTen ?? this.hoTen,
      email: email,
      vaiTro: vaiTro,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: _asInt(
        json['maNguoiDung'] ??
            json['MaNguoiDung'] ??
            json['maQuanTriVien'] ??
            json['MaQuanTriVien'] ??
            json['maTaiKhoan'] ??
            json['MaTaiKhoan'],
      ),
      hoTen: _asString(json['hoTen'] ?? json['HoTen']),
      email: _asString(json['email'] ?? json['Email']),
      vaiTro: _asString(json['vaiTro'] ?? json['VaiTro']),
    );
  }
}

class FavoriteDto {
  final int maDiaDanh;
  final String tenDiaDanh;
  final String tenTinh;
  final String anhDaiDien;
  final double diemTrungBinh;

  const FavoriteDto({
    required this.maDiaDanh,
    required this.tenDiaDanh,
    required this.tenTinh,
    required this.anhDaiDien,
    required this.diemTrungBinh,
  });

  factory FavoriteDto.fromJson(Map<String, dynamic> json) {
    return FavoriteDto(
      maDiaDanh: _asInt(_pick(json, 'maDiaDanh', 'MaDiaDanh')),
      tenDiaDanh: _asString(_pick(json, 'tenDiaDanh', 'TenDiaDanh')),
      tenTinh: _asString(_pick(json, 'tenTinh', 'TenTinh')),
      anhDaiDien: _asString(_pick(json, 'anhDaiDien', 'AnhDaiDien')),
      diemTrungBinh: _asDouble(_pick(json, 'diemTrungBinh', 'DiemTrungBinh')),
    );
  }
}

class ReviewDto {
  final int maDanhGia;
  final int maDiaDanh;
  final String tenDiaDanh;
  final String hoTen;
  final int soSao;
  final String noiDung;
  final DateTime? ngayDanhGia;

  const ReviewDto({
    required this.maDanhGia,
    required this.maDiaDanh,
    required this.tenDiaDanh,
    this.hoTen = '',
    required this.soSao,
    required this.noiDung,
    required this.ngayDanhGia,
  });

  factory ReviewDto.fromJson(Map<String, dynamic> json) {
    return ReviewDto(
      maDanhGia: _asInt(_pick(json, 'maDanhGia', 'MaDanhGia')),
      maDiaDanh: _asInt(_pick(json, 'maDiaDanh', 'MaDiaDanh')),
      tenDiaDanh: _asString(_pick(json, 'tenDiaDanh', 'TenDiaDanh')),
      hoTen: _asString(_pick(json, 'hoTen', 'HoTen')),
      soSao: _asInt(_pick(json, 'soSao', 'SoSao')),
      noiDung: _asString(_pick(json, 'noiDung', 'NoiDung')),
      ngayDanhGia: _asDateTime(_pick(json, 'ngayDanhGia', 'NgayDanhGia')),
    );
  }
}

class CommentDto {
  final int maBinhLuan;
  final int maDiaDanh;
  final String tenDiaDanh;
  final String hoTen;
  final String noiDung;
  final DateTime? ngayBinhLuan;

  const CommentDto({
    required this.maBinhLuan,
    required this.maDiaDanh,
    required this.tenDiaDanh,
    this.hoTen = '',
    required this.noiDung,
    required this.ngayBinhLuan,
  });

  factory CommentDto.fromJson(Map<String, dynamic> json) {
    return CommentDto(
      maBinhLuan: _asInt(_pick(json, 'maBinhLuan', 'MaBinhLuan')),
      maDiaDanh: _asInt(_pick(json, 'maDiaDanh', 'MaDiaDanh')),
      tenDiaDanh: _asString(_pick(json, 'tenDiaDanh', 'TenDiaDanh')),
      hoTen: _asString(_pick(json, 'hoTen', 'HoTen')),
      noiDung: _asString(_pick(json, 'noiDung', 'NoiDung')),
      ngayBinhLuan: _asDateTime(_pick(json, 'ngayBinhLuan', 'NgayBinhLuan')),
    );
  }
}

class ProvinceDto {
  final int maTinh;
  final String tenTinh;
  final String mien;

  const ProvinceDto({
    required this.maTinh,
    required this.tenTinh,
    required this.mien,
  });

  factory ProvinceDto.fromJson(Map<String, dynamic> json) {
    return ProvinceDto(
      maTinh: _asInt(_pick(json, 'maTinh', 'MaTinh')),
      tenTinh: _asString(_pick(json, 'tenTinh', 'TenTinh')),
      mien: _asString(_pick(json, 'mien', 'Mien')),
    );
  }
}

class CategoryDto {
  final int maDanhMuc;
  final String tenDanhMuc;
  final String moTa;

  const CategoryDto({
    required this.maDanhMuc,
    required this.tenDanhMuc,
    required this.moTa,
  });

  factory CategoryDto.fromJson(Map<String, dynamic> json) {
    return CategoryDto(
      maDanhMuc: _asInt(_pick(json, 'maDanhMuc', 'MaDanhMuc')),
      tenDanhMuc: _asString(_pick(json, 'tenDanhMuc', 'TenDanhMuc')),
      moTa: _asString(_pick(json, 'moTa', 'MoTa')),
    );
  }
}

LandmarkCategory _categoryFromMaDanhMuc(int maDanhMuc) {
  return switch (maDanhMuc) {
    1 => LandmarkCategory.heritage,
    2 => LandmarkCategory.nature,
    3 => LandmarkCategory.nature,
    4 => LandmarkCategory.culture,
    5 => LandmarkCategory.culture,
    _ => LandmarkCategory.culture,
  };
}

String _absoluteUrl(String baseUrl, String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return '';
  }
  if (trimmed.startsWith('//')) return '';
  final cleanBase = baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;
  final cleanValue = trimmed.startsWith('/') ? trimmed : '/$trimmed';
  return '$cleanBase$cleanValue';
}

dynamic _pick(Map<String, dynamic> json, String camel, String pascal) {
  return json[camel] ?? json[pascal];
}

String _asString(dynamic value) => value?.toString() ?? '';

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

double? _asNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

bool _asBool(dynamic value, {bool fallback = false}) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) return value.toLowerCase() == 'true';
  return fallback;
}

DateTime? _asDateTime(dynamic value) {
  if (value is DateTime) return value;
  return DateTime.tryParse(value?.toString() ?? '');
}

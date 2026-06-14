import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../models/api_models.dart';
import '../services/admin_api_service.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/search_matcher.dart';

abstract class _AdminListPageState<T extends StatefulWidget> extends State<T> {
  bool loading = true;
  String error = '';
  List<Map<String, dynamic>> items = [];
  final TextEditingController searchController = TextEditingController();
  String selectedFilter = '';
  late AdminApiService _api;
  AdminApiService get api => _api;
  Future<List<Map<String, dynamic>>> fetch();
  String? filterValue(Map<String, dynamic> item) => null;

  @override
  void initState() {
    super.initState();
    _api = AdminApiService(context.read<ApiClient>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      load();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final data = await fetch();
      if (mounted) setState(() => items = data);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget body(Widget Function(Map<String, dynamic>) tile) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error.isNotEmpty) return _Message(error, retry: load);
    if (items.isEmpty) return const _Message('Chưa có dữ liệu.');
    final query = searchController.text;
    final filterValues =
        items
            .map(filterValue)
            .whereType<String>()
            .where((value) => value.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final visibleItems = items.where((item) {
      final searchable = item.values.join(' ');
      return matchesFlexibleSearch(searchable, query) &&
          (selectedFilter.isEmpty || filterValue(item) == selectedFilter);
    }).toList();

    return RefreshIndicator(
      onRefresh: load,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Tìm kiếm...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Xóa tìm kiếm',
                                onPressed: () {
                                  searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                  ),
                  if (filterValues.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Bộ lọc',
                      initialValue: selectedFilter,
                      onSelected: (value) =>
                          setState(() => selectedFilter = value),
                      icon: Badge(
                        isLabelVisible: selectedFilter.isNotEmpty,
                        child: const Icon(Icons.filter_list),
                      ),
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: '', child: Text('Tất cả')),
                        ...filterValues.map(
                          (value) =>
                              PopupMenuItem(value: value, child: Text(value)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (visibleItems.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: _Message('Không có kết quả phù hợp.'),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.separated(
                itemCount: visibleItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 9),
                itemBuilder: (_, index) => tile(visibleItems[index]),
              ),
            ),
        ],
      ),
    );
  }

  Future<bool> confirm(String text) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Xác nhận'),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Đồng ý'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> run(Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      await load();
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}

class AdminCategoryPage extends StatefulWidget {
  const AdminCategoryPage({super.key});
  @override
  State<AdminCategoryPage> createState() => _AdminCategoryPageState();
}

class _AdminCategoryPageState extends _AdminListPageState<AdminCategoryPage> {
  @override
  Future<List<Map<String, dynamic>>> fetch() => api.categories();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Quản lý danh mục'),
      actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _edit(),
      child: const Icon(Icons.add),
    ),
    body: body(
      (x) => _AdminCard(
        title: '${x['tenDanhMuc'] ?? x['TenDanhMuc']}',
        subtitle: '${x['moTa'] ?? x['MoTa'] ?? ''}',
        menu: (value) async {
          final id = _int(x, 'maDanhMuc', 'MaDanhMuc');
          if (value == 'edit') await _edit(x);
          if (value == 'delete' && await confirm('Xóa danh mục này?')) {
            await run(() => api.deleteCategory(id));
          }
        },
      ),
    ),
  );

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final name = TextEditingController(
      text: '${item?['tenDanhMuc'] ?? item?['TenDanhMuc'] ?? ''}',
    );
    final desc = TextEditingController(
      text: '${item?['moTa'] ?? item?['MoTa'] ?? ''}',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(item == null ? 'Thêm danh mục' : 'Sửa danh mục'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Tên danh mục'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: desc,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Mô tả'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await run(
        () => item == null
            ? api.createCategory(name.text.trim(), desc.text)
            : api.updateCategory(
                _int(item, 'maDanhMuc', 'MaDanhMuc'),
                name.text.trim(),
                desc.text,
              ),
      );
    }
    name.dispose();
    desc.dispose();
  }
}

class AdminUserPage extends StatefulWidget {
  const AdminUserPage({super.key});
  @override
  State<AdminUserPage> createState() => _AdminUserPageState();
}

class _AdminUserPageState extends _AdminListPageState<AdminUserPage> {
  @override
  String filterValue(Map<String, dynamic> item) =>
      _bool(item, 'trangThai', 'TrangThai') ? 'Đang hoạt động' : 'Đã khóa';

  @override
  Future<List<Map<String, dynamic>>> fetch() async {
    final json = await api.users();
    return ((json['data'] ?? json['Data']) as List)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quản lý người dùng')),
    body: body((x) {
      final active = _bool(x, 'trangThai', 'TrangThai');
      final id = _int(x, 'maNguoiDung', 'MaNguoiDung');
      return _AdminCard(
        title: '${x['hoTen'] ?? x['HoTen']}',
        subtitle:
            '${x['email'] ?? x['Email']} • ${active ? 'Đang hoạt động' : 'Đã khóa'}',
        menu: (value) async {
          if (value == 'toggle') await run(() => api.setUserLocked(id, active));
        },
        labels: [active ? 'Khóa' : 'Mở khóa'],
        values: const ['toggle'],
      );
    }),
  );
}

class AdminStatsPage extends StatefulWidget {
  const AdminStatsPage({super.key});
  @override
  State<AdminStatsPage> createState() => _AdminStatsPageState();
}

class _AdminStatsPageState extends State<AdminStatsPage> {
  bool loading = true;
  String error = '';
  Map<String, dynamic> overview = {};
  List<Map<String, dynamic>> rated = [], favorite = [];
  List<Map<String, dynamic>> provinces = [], categories = [];
  late AdminApiService _api;

  @override
  void initState() {
    super.initState();
    _api = AdminApiService(context.read<ApiClient>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      load();
    });
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final r = await Future.wait([
        _api.overview(),
        _api.topRated(),
        _api.topFavorite(),
        _api.byProvince(),
        _api.byCategory(),
      ]);
      if (!mounted) return;
      setState(() {
        overview = r[0] as Map<String, dynamic>;
        rated = r[1] as List<Map<String, dynamic>>;
        favorite = r[2] as List<Map<String, dynamic>>;
        provinces = r[3] as List<Map<String, dynamic>>;
        categories = r[4] as List<Map<String, dynamic>>;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Thống kê'),
      actions: [IconButton(onPressed: load, icon: const Icon(Icons.refresh))],
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error.isNotEmpty
        ? _Message(error, retry: load)
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Stat(
                    'Người dùng',
                    _value(overview, 'tongNguoiDung', 'TongNguoiDung'),
                  ),
                  _Stat(
                    'Địa danh',
                    _value(overview, 'tongDiaDanh', 'TongDiaDanh'),
                  ),
                  _Stat(
                    'Đánh giá',
                    _value(overview, 'tongDanhGia', 'TongDanhGia'),
                  ),
                  _Stat(
                    'Bình luận',
                    _value(overview, 'tongBinhLuan', 'TongBinhLuan'),
                  ),
                  _Stat(
                    'Yêu thích',
                    _value(overview, 'tongYeuThich', 'TongYeuThich'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text(
                'Top đánh giá',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...rated.map(
                (x) => ListTile(
                  title: Text('${x['tenDiaDanh'] ?? x['TenDiaDanh']}'),
                  trailing: Text(
                    '${x['diemTrungBinh'] ?? x['DiemTrungBinh']} ★',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Top yêu thích',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...favorite.map(
                (x) => ListTile(
                  title: Text('${x['tenDiaDanh'] ?? x['TenDiaDanh']}'),
                  trailing: Text(
                    '${x['soLuotYeuThich'] ?? x['SoLuotYeuThich']}',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Địa danh theo tỉnh',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...provinces
                  .take(10)
                  .map(
                    (x) => ListTile(
                      title: Text('${x['tenTinh'] ?? x['TenTinh']}'),
                      trailing: Text('${x['soLuong'] ?? x['SoLuong']}'),
                    ),
                  ),
              const SizedBox(height: 12),
              const Text(
                'Địa danh theo danh mục',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              ...categories.map(
                (x) => ListTile(
                  title: Text('${x['tenDanhMuc'] ?? x['TenDanhMuc']}'),
                  trailing: Text('${x['soLuong'] ?? x['SoLuong']}'),
                ),
              ),
            ],
          ),
  );
}

class AdminAccountPage extends StatefulWidget {
  const AdminAccountPage({super.key});
  @override
  State<AdminAccountPage> createState() => _AdminAccountPageState();
}

class _AdminAccountPageState extends _AdminListPageState<AdminAccountPage> {
  @override
  String filterValue(Map<String, dynamic> item) =>
      '${item['vaiTro'] ?? item['VaiTro'] ?? 'Khác'}';

  @override
  Future<List<Map<String, dynamic>>> fetch() => api.admins();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tài khoản quản trị')),
    floatingActionButton: FloatingActionButton(
      onPressed: () => _edit(),
      child: const Icon(Icons.person_add_alt_1),
    ),
    body: body((x) {
      final active = _bool(x, 'trangThai', 'TrangThai');
      final id = _int(x, 'maQuanTriVien', 'MaQuanTriVien');
      return _AdminCard(
        title: '${x['hoTen'] ?? x['HoTen']}',
        subtitle:
            '${x['email'] ?? x['Email']} • ${x['vaiTro'] ?? x['VaiTro']} • ${active ? 'Hoạt động' : 'Đã khóa'}',
        menu: (value) async {
          if (value == 'edit') await _edit(x);
          if (value == 'toggle') {
            await run(() => api.setAdminLocked(id, active));
          }
          if (value == 'delete' &&
              await confirm('Xóa tài khoản quản trị này?')) {
            await run(() => api.deleteAdmin(id));
          }
        },
        labels: ['Sửa', active ? 'Khóa' : 'Mở khóa', 'Xóa'],
        values: const ['edit', 'toggle', 'delete'],
      );
    }),
  );

  Future<void> _edit([Map<String, dynamic>? item]) async {
    final name = TextEditingController(
      text: '${item?['hoTen'] ?? item?['HoTen'] ?? ''}',
    );
    final email = TextEditingController(
      text: '${item?['email'] ?? item?['Email'] ?? ''}',
    );
    final password = TextEditingController();
    const roleValues = ['Admin', 'ContentManager'];
    var role = '${item?['vaiTro'] ?? item?['VaiTro'] ?? 'ContentManager'}';
    if (!roleValues.contains(role)) role = 'ContentManager';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: Text(item == null ? 'Tạo quản trị viên' : 'Sửa quản trị viên'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Họ tên'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              if (item == null) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mật khẩu'),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Vai trò'),
                items: roleValues
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => role = value ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (ok == true &&
        name.text.trim().isNotEmpty &&
        email.text.trim().isNotEmpty &&
        (item != null || password.text.isNotEmpty)) {
      final data = {
        'hoTen': name.text.trim(),
        'email': email.text.trim(),
        'matKhau': item == null ? password.text : '',
        'vaiTro': role,
      };
      await run(
        () => item == null
            ? api.createAdmin(data)
            : api.updateAdmin(
                _int(item, 'maQuanTriVien', 'MaQuanTriVien'),
                data,
              ),
      );
    }
    name.dispose();
    email.dispose();
    password.dispose();
  }
}

class AdminLogPage extends StatefulWidget {
  const AdminLogPage({super.key});
  @override
  State<AdminLogPage> createState() => _AdminLogPageState();
}

class _AdminLogPageState extends _AdminListPageState<AdminLogPage> {
  @override
  String filterValue(Map<String, dynamic> item) =>
      '${item['tenBang'] ?? item['TenBang'] ?? 'Khác'}';

  @override
  Future<List<Map<String, dynamic>>> fetch() async {
    final json = await api.logs();
    return ((json['data'] ?? json['Data']) as List)
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nhật ký quản trị')),
    body: body(
      (x) => _AdminCard(
        title:
            '${x['hanhDong'] ?? x['HanhDong']} • ${x['tenBang'] ?? x['TenBang']}',
        subtitle:
            '${x['hoTenQuanTriVien'] ?? x['HoTenQuanTriVien']} • ${x['thoiGian'] ?? x['ThoiGian']}',
      ),
    ),
  );
}

class AdminImagePage extends StatefulWidget {
  const AdminImagePage({super.key, required this.landmark});

  final DiaDanhDto landmark;
  @override
  State<AdminImagePage> createState() => _AdminImagePageState();
}

class _AdminImagePageState extends State<AdminImagePage> {
  List<Map<String, dynamic>> images = [];
  bool loading = true;
  String error = '';
  final TextEditingController searchController = TextEditingController();
  String selectedFilter = '';
  late AdminApiService _api;
  AdminApiService get api => _api;
  @override
  void initState() {
    super.initState();
    _api = AdminApiService(context.read<ApiClient>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _init();
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      await _loadImages();
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadImages() async {
    final data = await api.images(widget.landmark.maDiaDanh);
    if (mounted) setState(() => images = data);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Hình ảnh: ${widget.landmark.tenDiaDanh}')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _upload,
      icon: const Icon(Icons.add_photo_alternate),
      label: const Text('Thêm ảnh'),
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error.isNotEmpty
        ? _Message(error)
        : images.isEmpty
        ? const _Message('Địa danh chưa có ảnh.')
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          hintText: 'Tìm mô tả ảnh...',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: 'Bộ lọc',
                      initialValue: selectedFilter,
                      onSelected: (value) =>
                          setState(() => selectedFilter = value),
                      icon: Badge(
                        isLabelVisible: selectedFilter.isNotEmpty,
                        child: const Icon(Icons.filter_list),
                      ),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: '', child: Text('Tất cả')),
                        PopupMenuItem(
                          value: 'cover',
                          child: Text('Ảnh đại diện'),
                        ),
                        PopupMenuItem(value: 'other', child: Text('Ảnh khác')),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: _visibleImages.length,
                  itemBuilder: (_, i) {
                    final x = _visibleImages[i];
                    final id = _int(x, 'maHinhAnh', 'MaHinhAnh');
                    final path = '${x['duongDanAnh'] ?? x['DuongDanAnh']}';
                    final imageUrl = _absoluteImageUrl(path);
                    final cover = _bool(x, 'laAnhDaiDien', 'LaAnhDaiDien');
                    final role = context.read<AuthController>().user?.vaiTro;
                    final canDelete = role == 'Admin' || role == 'SuperAdmin';
                    return _AdminCard(
                      leading: _ImageThumbnail(
                        imageUrl: imageUrl,
                        isCover: cover,
                        onTap: () => _showImagePreview(
                          imageUrl,
                          '${x['moTa'] ?? x['MoTa'] ?? ''}',
                        ),
                      ),
                      title: '${x['moTa'] ?? x['MoTa'] ?? 'Không có mô tả'}',
                      subtitle: '${cover ? 'Ảnh đại diện • ' : ''}$path',
                      menu: (v) async {
                        if (v == 'cover') {
                          await _runImageAction(() => api.setCover(id));
                        }
                        if (v == 'delete') {
                          await _runImageAction(() => api.deleteImage(id));
                        }
                      },
                      labels: canDelete
                          ? const ['Đặt đại diện', 'Xóa']
                          : const ['Đặt đại diện'],
                      values: canDelete
                          ? const ['cover', 'delete']
                          : const ['cover'],
                    );
                  },
                ),
              ),
            ],
          ),
  );

  List<Map<String, dynamic>> get _visibleImages {
    final query = searchController.text;
    return images.where((image) {
      final cover = _bool(image, 'laAnhDaiDien', 'LaAnhDaiDien');
      final searchable = image.values.join(' ');
      final matchesFilter =
          selectedFilter.isEmpty ||
          (selectedFilter == 'cover' && cover) ||
          (selectedFilter == 'other' && !cover);
      return matchesFlexibleSearch(searchable, query) && matchesFilter;
    }).toList();
  }

  String _absoluteImageUrl(String path) {
    final value = path.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final normalized = value.startsWith('/') ? value : '/$value';
    return '${api.client.serverBaseUrl}$normalized';
  }

  Future<void> _runImageAction(Future<void> Function() action) async {
    try {
      await action();
      if (!mounted) return;
      await _loadImages();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: Colors.red.shade700,
          showCloseIcon: true,
        ),
      );
    }
  }

  Future<void> _showImagePreview(String imageUrl, String description) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720, maxHeight: 720),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const SizedBox(
                            height: 280,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                    errorBuilder: (_, _, _) => const SizedBox(
                      height: 280,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 52),
                      ),
                    ),
                  ),
                ),
              ),
              if (description.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _upload() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    if (file == null) return;
    final desc = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Mô tả ảnh'),
        content: TextField(
          controller: desc,
          decoration: const InputDecoration(
            labelText: 'Mô tả (không bắt buộc)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await _runImageAction(
        () async => api.uploadImage(
          landmarkId: widget.landmark.maDiaDanh,
          fileName: file.name,
          bytes: await file.readAsBytes(),
          description: desc.text,
        ),
      );
    }
    desc.dispose();
  }
}

class _AdminCard extends StatelessWidget {
  const _AdminCard({
    required this.title,
    required this.subtitle,
    this.leading,
    this.menu,
    this.labels = const ['Sửa', 'Xóa'],
    this.values = const ['edit', 'delete'],
  });
  final String title, subtitle;
  final Widget? leading;
  final ValueChanged<String>? menu;
  final List<String> labels, values;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<AppThemeColors>()!;
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.outline),
      ),
      child: ListTile(
        leading: leading,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        trailing: menu == null
            ? null
            : PopupMenuButton<String>(
                onSelected: menu,
                itemBuilder: (_) => List.generate(
                  values.length,
                  (i) =>
                      PopupMenuItem(value: values[i], child: Text(labels[i])),
                ),
              ),
      ),
    );
  }
}

class _ImageThumbnail extends StatelessWidget {
  const _ImageThumbnail({
    required this.imageUrl,
    required this.isCover,
    required this.onTap,
  });

  final String imageUrl;
  final bool isCover;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: 72,
              height: 72,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : ColoredBox(
                        color: colors.surface,
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                errorBuilder: (_, _, _) => ColoredBox(
                  color: colors.surface,
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ),
            ),
          ),
          if (isCover)
            const Positioned(
              right: -5,
              top: -5,
              child: CircleAvatar(
                radius: 10,
                backgroundColor: Colors.amber,
                child: Icon(Icons.star, size: 13, color: Colors.black),
              ),
            ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.retry});
  final String text;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (retry != null)
            FilledButton(onPressed: retry, child: const Text('Thử lại')),
        ],
      ),
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 105,
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            Text(label, maxLines: 1),
          ],
        ),
      ),
    ),
  );
}

int _int(Map<String, dynamic> x, String a, String b) =>
    int.tryParse('${x[a] ?? x[b] ?? 0}') ?? 0;
bool _bool(Map<String, dynamic> x, String a, String b) =>
    x[a] == true || x[b] == true;
String _value(Map<String, dynamic> x, String a, String b) =>
    '${x[a] ?? x[b] ?? 0}';

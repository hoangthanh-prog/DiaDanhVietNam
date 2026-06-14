import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/landmark_controller.dart';
import '../models/api_models.dart';
import '../services/account_api_service.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../utils/search_matcher.dart';
import 'admin_dashboard_page.dart';
import 'login_page.dart';
import 'social_form_pages.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  bool _loading = false;
  String _error = '';
  int _favoriteCount = 0;
  int _reviewCount = 0;
  int _commentCount = 0;
  bool _showEditProfile = false;
  bool _showChangePassword = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthController>();
    if (auth.isLoggedIn &&
        !_loading &&
        _favoriteCount == 0 &&
        _reviewCount == 0 &&
        _commentCount == 0 &&
        _error.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _loadSummary();
      });
    }
  }

  Future<void> _loadSummary() async {
    if (!mounted || !context.read<AuthController>().isLoggedIn) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final service = AccountApiService(context.read<ApiClient>());
      final results = await Future.wait([
        service.getFavorites(),
        service.getMyReviews(),
        service.getMyComments(),
      ]);
      if (!mounted) return;
      setState(() {
        _favoriteCount = (results[0] as List).length;
        _reviewCount = (results[1] as List).length;
        _commentCount = (results[2] as List).length;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final app = context.watch<LandmarkController>();
    final isEn = app.isEnglish;

    return RefreshIndicator(
      onRefresh: _loadSummary,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          _profileHeader(auth, isEn),
          const SizedBox(height: 14),
          if (auth.isLoggedIn) ...[
            Row(
              children: [
                Expanded(
                  child: _stat(
                    Icons.bookmark,
                    _favoriteCount,
                    isEn ? 'Saved' : 'Đã lưu',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    Icons.star,
                    _reviewCount,
                    isEn ? 'Reviews' : 'Đánh giá',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _stat(
                    Icons.forum,
                    _commentCount,
                    isEn ? 'Comments' : 'Bình luận',
                  ),
                ),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
            ],
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 12),
              _errorBanner(_error),
            ],
            const SizedBox(height: 20),
            _section(isEn ? 'Your activity' : 'Hoạt động của bạn'),
            _action(
              icon: Icons.bookmark_outline,
              title: isEn ? 'Saved destinations' : 'Địa danh yêu thích',
              subtitle: isEn
                  ? 'View and remove saved destinations.'
                  : 'Xem và xóa địa danh khỏi danh sách đã lưu.',
              onTap: () => _openDataPage(AccountDataType.favorites),
            ),
            _action(
              icon: Icons.star_outline,
              title: isEn ? 'My reviews' : 'Đánh giá của tôi',
              subtitle: isEn
                  ? 'Edit ratings or delete reviews.'
                  : 'Sửa số sao, nội dung hoặc xóa đánh giá.',
              onTap: () => _openDataPage(AccountDataType.reviews),
            ),
            _action(
              icon: Icons.chat_bubble_outline,
              title: isEn ? 'My comments' : 'Bình luận của tôi',
              subtitle: isEn
                  ? 'Edit or delete your comments.'
                  : 'Sửa hoặc xóa các bình luận đã đăng.',
              onTap: () => _openDataPage(AccountDataType.comments),
            ),
            if (!auth.isAdmin) ...[
              const SizedBox(height: 10),
              _section(isEn ? 'Account security' : 'Tài khoản và bảo mật'),
              _action(
                icon: Icons.manage_accounts_outlined,
                title: isEn ? 'Edit profile' : 'Chỉnh sửa hồ sơ',
                subtitle: isEn
                    ? 'Update the name displayed in the app.'
                    : 'Cập nhật họ tên hiển thị trong ứng dụng.',
                onTap: _toggleEditProfile,
              ),
              if (_showEditProfile)
                EditProfileFormInline(
                  currentName: auth.user?.hoTen ?? '',
                  onCancel: () => setState(() => _showEditProfile = false),
                  onSubmit: _submitEditProfile,
                ),
              _action(
                icon: Icons.password,
                title: isEn ? 'Change password' : 'Đổi mật khẩu',
                subtitle: isEn
                    ? 'Confirm your current password first.'
                    : 'Xác nhận mật khẩu hiện tại trước khi đổi.',
                onTap: _toggleChangePassword,
              ),
              if (_showChangePassword)
                ChangePasswordFormInline(
                  onCancel: () => setState(() => _showChangePassword = false),
                  onSubmit: _submitChangePassword,
                ),
            ],
            if (auth.isAdmin) ...[
              const SizedBox(height: 10),
              _section(isEn ? 'Administration' : 'Quản trị'),
              _action(
                icon: Icons.dashboard_customize_outlined,
                title: isEn ? 'Admin dashboard' : 'Khu quản trị',
                subtitle: isEn
                    ? 'Manage destinations and system data.'
                    : 'Quản lý địa danh và dữ liệu hệ thống.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
                ),
              ),
            ],
            const SizedBox(height: 10),
            _action(
              icon: Icons.logout,
              title: isEn ? 'Sign out' : 'Đăng xuất',
              subtitle: isEn
                  ? 'End the current account session.'
                  : 'Kết thúc phiên đăng nhập hiện tại.',
              danger: true,
              onTap: _logout,
            ),
          ] else ...[
            const SizedBox(height: 18),
            _section(isEn ? 'Account' : 'Tài khoản'),
            _action(
              icon: Icons.login,
              title: isEn ? 'Sign in or register' : 'Đăng nhập hoặc đăng ký',
              subtitle: isEn
                  ? 'Only required when saving or posting data.'
                  : 'Chỉ cần khi lưu, đánh giá hoặc bình luận.',
              onTap: () => _openLogin(false),
            ),
            _action(
              icon: Icons.admin_panel_settings_outlined,
              title: isEn ? 'Administrator sign in' : 'Đăng nhập quản trị',
              subtitle: isEn
                  ? 'Open the system management area.'
                  : 'Truy cập khu vực quản lý hệ thống.',
              onTap: () => _openLogin(true),
            ),
          ],
          const SizedBox(height: 10),
          _section(isEn ? 'Preferences' : 'Tùy chọn'),
          _action(
            icon: Icons.language,
            title: isEn ? 'Language' : 'Ngôn ngữ',
            subtitle: isEn ? 'English' : 'Tiếng Việt',
            trailing: Switch.adaptive(
              value: isEn,
              onChanged: (_) => app.toggleLanguage(),
            ),
            onTap: app.toggleLanguage,
          ),
          _action(
            icon: Icons.palette_outlined,
            title: isEn ? 'App color' : 'Màu ứng dụng',
            subtitle: isEn ? app.palette.nameEn : app.palette.nameVi,
            onTap: () => _choosePalette(app, isEn),
          ),
        ],
      ),
    );
  }

  Widget _profileHeader(AuthController auth, bool isEn) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    final user = auth.user;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.22),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              auth.isAdmin ? Icons.admin_panel_settings : Icons.person,
              color: colors.accent,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.hoTen.isNotEmpty == true
                      ? user!.hoTen
                      : (isEn ? 'Guest traveler' : 'Khách du lịch'),
                  style: TextStyle(
                    color: colors.onSurface,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ??
                      (isEn
                          ? 'Explore freely, sign in when needed.'
                          : 'Tự do khám phá, đăng nhập khi cần.'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.onSurfaceMuted),
                ),
                if (user != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    user.vaiTro,
                    style: TextStyle(
                      color: colors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(IconData icon, int value, String label) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, color: colors.accent, size: 20),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: colors.onSurfaceMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _section(String title) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: TextStyle(
          color: colors.onSurface,
          fontSize: 15,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
    bool danger = false,
  }) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    final iconColor = danger ? Colors.redAccent : colors.accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 70),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: colors.outline),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(icon, color: iconColor, size: 21),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: danger ? Colors.redAccent : colors.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onSurfaceMuted,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                trailing ??
                    Icon(Icons.chevron_right, color: colors.onSurfaceMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
          IconButton(
            tooltip: 'Thử lại',
            onPressed: _loadSummary,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  Future<void> _openLogin(bool admin) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => LoginPage(adminMode: admin)));
    if (mounted && context.read<AuthController>().isLoggedIn) {
      await _loadSummary();
    }
  }

  Future<void> _openDataPage(AccountDataType type) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AccountDataPage(type: type)));
    if (mounted) await _loadSummary();
  }

  void _toggleEditProfile() {
    setState(() {
      _showEditProfile = !_showEditProfile;
      if (_showEditProfile) _showChangePassword = false;
    });
  }

  void _toggleChangePassword() {
    setState(() {
      _showChangePassword = !_showChangePassword;
      if (_showChangePassword) _showEditProfile = false;
    });
  }

  Future<bool> _submitEditProfile(String name) async {
    final auth = context.read<AuthController>();
    final ok = await auth.updateProfile(name);
    if (mounted) _showResult(ok, 'Đã cập nhật hồ sơ.', auth.errorMessage);
    return ok;
  }

  Future<bool> _submitChangePassword(
    String oldPassword,
    String newPassword,
  ) async {
    final auth = context.read<AuthController>();
    final ok = await auth.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
    );
    if (mounted) _showResult(ok, 'Đổi mật khẩu thành công.', auth.errorMessage);
    return ok;
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Đăng xuất?'),
        content: const Text('Phiên tài khoản hiện tại sẽ được kết thúc.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthController>().logout();
    if (mounted) {
      setState(() {
        _favoriteCount = 0;
        _reviewCount = 0;
        _commentCount = 0;
        _error = '';
      });
    }
  }

  Future<void> _choosePalette(LandmarkController app, bool isEn) async {
    final selected = await showModalBottomSheet<AppPalette>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: AppPalettes.all.map((palette) {
            return ListTile(
              leading: CircleAvatar(backgroundColor: palette.seed),
              title: Text(isEn ? palette.nameEn : palette.nameVi),
              trailing: palette.id == app.palette.id
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(sheetContext, palette),
            );
          }).toList(),
        ),
      ),
    );
    if (selected != null) app.updatePalette(selected);
  }

  void _showResult(bool ok, String success, String error) {
    _showMessage(ok ? success : error, error: !ok);
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red.shade700 : null,
      ),
    );
  }
}

enum AccountDataType { favorites, reviews, comments }

class AccountDataPage extends StatefulWidget {
  const AccountDataPage({super.key, required this.type});

  final AccountDataType type;

  @override
  State<AccountDataPage> createState() => _AccountDataPageState();
}

class _AccountDataPageState extends State<AccountDataPage> {
  bool _loading = true;
  String _error = '';
  List<dynamic> _items = [];
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = '';
  int? _editingReviewId;
  int? _editingCommentId;
  late AccountApiService _service;

  @override
  void initState() {
    super.initState();
    _service = AccountApiService(context.read<ApiClient>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _title => switch (widget.type) {
    AccountDataType.favorites => 'Địa danh yêu thích',
    AccountDataType.reviews => 'Đánh giá của tôi',
    AccountDataType.comments => 'Bình luận của tôi',
  };

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final data = switch (widget.type) {
        AccountDataType.favorites => await _service.getFavorites(),
        AccountDataType.reviews => await _service.getMyReviews(),
        AccountDataType.comments => await _service.getMyComments(),
      };
      if (mounted) setState(() => _items = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _searchText(dynamic item) => switch (item) {
    FavoriteDto value => '${value.tenDiaDanh} ${value.tenTinh}',
    ReviewDto value => '${value.tenDiaDanh} ${value.noiDung}',
    CommentDto value => '${value.tenDiaDanh} ${value.noiDung}',
    _ => '$item',
  };

  String _filterValue(dynamic item) => switch (item) {
    FavoriteDto value => value.tenTinh,
    ReviewDto value => '${value.soSao} sao',
    CommentDto value => value.tenDiaDanh,
    _ => '',
  };

  List<String> get _filterOptions =>
      (_items
          .map(_filterValue)
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList()
        ..sort());

  List<dynamic> get _visibleItems {
    final query = _searchController.text;
    return _items.where((item) {
      final matchesSearch = matchesFlexibleSearch(_searchText(item), query);
      final matchesFilter =
          _selectedFilter.isEmpty || _filterValue(item) == _selectedFilter;
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            tooltip: 'Tải lại',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Tìm kiếm...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Xóa tìm kiếm',
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                if (_filterOptions.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    tooltip: 'Bộ lọc',
                    initialValue: _selectedFilter,
                    onSelected: (value) =>
                        setState(() => _selectedFilter = value),
                    icon: Badge(
                      isLabelVisible: _selectedFilter.isNotEmpty,
                      child: const Icon(Icons.filter_list),
                    ),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: '', child: Text('Tất cả')),
                      ..._filterOptions.map(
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
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error.isNotEmpty
          ? _messageState(Icons.error_outline, _error, onRetry: _load)
          : _items.isEmpty
          ? _messageState(Icons.inbox_outlined, 'Chưa có dữ liệu.')
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _visibleItems.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  final item = _visibleItems[index];
                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colors.outline),
                    ),
                    child: switch (item) {
                      FavoriteDto value => _favoriteTile(value),
                      ReviewDto value => _reviewTile(value),
                      CommentDto value => _commentTile(value),
                      _ => const SizedBox.shrink(),
                    },
                  );
                },
              ),
            ),
    );
  }

  Widget _favoriteTile(FavoriteDto item) {
    return Row(
      children: [
        const Icon(Icons.place_outlined),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.tenDiaDanh,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(item.tenTinh),
              if (item.diemTrungBinh > 0)
                Text('${item.diemTrungBinh.toStringAsFixed(1)} / 5'),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Bỏ yêu thích',
          onPressed: () => _removeFavorite(item),
          icon: const Icon(Icons.bookmark_remove_outlined),
        ),
      ],
    );
  }

  Widget _reviewTile(ReviewDto item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.tenDiaDanh.isEmpty
                    ? 'Địa danh #${item.maDiaDanh}'
                    : item.tenDiaDanh,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) =>
                  value == 'edit' ? _editReview(item) : _deleteReview(item),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ],
        ),
        Row(
          children: List.generate(
            5,
            (index) => Icon(
              index < item.soSao ? Icons.star : Icons.star_border,
              color: Colors.amber,
              size: 18,
            ),
          ),
        ),
        if (item.noiDung.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(item.noiDung),
        ],
        _date(item.ngayDanhGia),
        if (_editingReviewId == item.maDanhGia)
          ReviewFormInline(
            api: _service,
            maDiaDanh: item.maDiaDanh,
            initial: item,
            onCancel: () => setState(() => _editingReviewId = null),
            onSaved: () {
              setState(() => _editingReviewId = null);
              _load();
            },
          ),
      ],
    );
  }

  Widget _commentTile(CommentDto item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.tenDiaDanh,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) =>
                  value == 'edit' ? _editComment(item) : _deleteComment(item),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                PopupMenuItem(value: 'delete', child: Text('Xóa')),
              ],
            ),
          ],
        ),
        Text(item.noiDung),
        _date(item.ngayBinhLuan),
        if (_editingCommentId == item.maBinhLuan)
          CommentFormInline(
            api: _service,
            maDiaDanh: item.maDiaDanh,
            initial: item,
            onCancel: () => setState(() => _editingCommentId = null),
            onSaved: () {
              setState(() => _editingCommentId = null);
              _load();
            },
          ),
      ],
    );
  }

  Widget _date(DateTime? value) {
    if (value == null) return const SizedBox.shrink();
    final date =
        '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(date, style: Theme.of(context).textTheme.bodySmall),
    );
  }

  Widget _messageState(IconData icon, String text, {VoidCallback? onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _removeFavorite(FavoriteDto item) async {
    if (!await _confirm('Bỏ "${item.tenDiaDanh}" khỏi yêu thích?')) return;
    await _run(() => _service.removeFavorite(item.maDiaDanh));
  }

  Future<void> _deleteReview(ReviewDto item) async {
    if (!await _confirm('Xóa đánh giá này?')) return;
    await _run(() => _service.deleteReview(item.maDanhGia));
  }

  Future<void> _deleteComment(CommentDto item) async {
    if (!await _confirm('Xóa bình luận này?')) return;
    await _run(() => _service.deleteComment(item.maBinhLuan));
  }

  void _editReview(ReviewDto item) {
    setState(() {
      _editingReviewId = _editingReviewId == item.maDanhGia
          ? null
          : item.maDanhGia;
      _editingCommentId = null;
    });
  }

  void _editComment(CommentDto item) {
    setState(() {
      _editingCommentId = _editingCommentId == item.maBinhLuan
          ? null
          : item.maBinhLuan;
      _editingReviewId = null;
    });
  }

  Future<bool> _confirm(String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Xác nhận'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Hủy'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Xác nhận'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _run(Future<void> Function() action) async {
    // Let the just-closed dialog/sheet finish detaching from the tree before
    // triggering a rebuild via the action below; otherwise Flutter can try to
    // rebuild a widget that is mid-deactivation ('_dependents.isEmpty').
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    try {
      await action();
      if (!mounted) return;
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }
}

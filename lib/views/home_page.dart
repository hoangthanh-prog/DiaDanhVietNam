import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/auth_controller.dart';
import '../controllers/landmark_controller.dart';
import '../models/landmark.dart';
import '../theme/app_theme.dart';
import 'admin_dashboard_page.dart';
import 'account_view.dart';
import 'landmark_detail_page.dart';
import 'landmark_list_view.dart';
import 'landmark_map_view.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tabIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = Provider.of<LandmarkController>(context);
    final isEn = controller.isEnglish;
    final showSearch = _tabIndex == 0 || _tabIndex == 1;
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeColors.surface,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sắc màu Việt',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 17,
                letterSpacing: 0.2,
                color: themeColors.onSurface,
              ),
            ),
            Text(
              _tabSubtitle(isEn),
              style: TextStyle(
                fontSize: 11,
                color: themeColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isEn ? 'Use current location' : 'Lấy vị trí hiện tại',
            icon: controller.isLocating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.my_location, color: colorScheme.secondary),
            onPressed: controller.isLocating
                ? null
                : () async {
                    final message = await controller.locateCurrentUser();
                    if (!context.mounted || message == null) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(message), showCloseIcon: true),
                    );
                  },
          ),
          TextButton.icon(
            onPressed: controller.toggleLanguage,
            icon: const Icon(Icons.language, size: 16),
            label: Text(isEn ? 'EN' : 'VI'),
            style: TextButton.styleFrom(foregroundColor: themeColors.onSurface),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          if (showSearch) _buildSearchBar(controller, isEn),
          if (showSearch && controller.apiStatus != ApiStatus.idle)
            _buildApiStatus(controller, isEn),
          Expanded(child: _buildCurrentTab(controller, isEn)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: isEn ? 'Explore' : 'Khám phá',
          ),
          NavigationDestination(
            icon: const Icon(Icons.near_me_outlined),
            selectedIcon: const Icon(Icons.near_me),
            label: isEn ? 'Nearby' : 'Gần tôi',
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            selectedIcon: const Icon(Icons.map),
            label: isEn ? 'Map' : 'Bản đồ',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: isEn ? 'Account' : 'Tài khoản',
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentTab(LandmarkController controller, bool isEn) {
    return switch (_tabIndex) {
      0 => LandmarkListView(
        showFilters: false,
        onOpenDetail: _openLandmarkDetail,
      ),
      1 => _buildNearbyTab(controller, isEn),
      2 => const LandmarkMapView(),
      _ => const AccountView(),
    };
  }

  void _openLandmarkDetail(Landmark landmark) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => LandmarkDetailPage(
          landmark: landmark,
          onShowOnMap: () => setState(() => _tabIndex = 2),
        ),
      ),
    );
  }

  String _tabSubtitle(bool isEn) {
    if (isEn) {
      return switch (_tabIndex) {
        0 => 'Discover Vietnam destinations',
        1 => 'Places sorted around your location',
        2 => 'View destinations on the map',
        _ => 'Manage your account and activity',
      };
    }

    return switch (_tabIndex) {
      0 => 'Khám phá địa danh Việt Nam',
      1 => 'Địa điểm phù hợp quanh bạn',
      2 => 'Xem địa danh trên bản đồ',
      _ => 'Quản lý tài khoản và hoạt động',
    };
  }

  Widget _buildSearchBar(LandmarkController controller, bool isEn) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: controller.updateSearchQuery,
              style: TextStyle(color: themeColors.onSurface),
              decoration: InputDecoration(
                hintText: isEn
                    ? 'Search destinations...'
                    : 'Tìm địa danh, tỉnh thành...',
                hintStyle: TextStyle(
                  color: themeColors.onSurfaceMuted.withOpacity(0.72),
                ),
                prefixIcon: Icon(Icons.search, color: themeColors.accent),
                suffixIcon: controller.searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: isEn ? 'Clear search' : 'Xóa tìm kiếm',
                        icon: Icon(
                          Icons.close,
                          color: themeColors.onSurfaceMuted,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          controller.updateSearchQuery('');
                        },
                      ),
                filled: true,
                fillColor: themeColors.surfaceAlt,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            tooltip: isEn ? 'Filters' : 'Bộ lọc',
            onPressed: () => _showDiscoveryFilters(controller),
            icon: Badge(
              isLabelVisible: controller.activeFilterCount > 0,
              label: Text('${controller.activeFilterCount}'),
              child: const Icon(Icons.tune),
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            tooltip: isEn
                ? 'Download Vietnam places to SQLite'
                : 'Tải địa danh Việt Nam vào SQLite',
            icon: controller.isDownloadingVietnamPlaces
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            onPressed: controller.isDownloadingVietnamPlaces
                ? null
                : controller.refreshDiaDanhFromApi,
          ),
          IconButton(
            tooltip: isEn ? 'Clear saved Google places' : 'Xóa cache Google',
            icon: const Icon(Icons.delete_sweep_outlined),
            color: themeColors.onSurfaceMuted,
            onPressed:
                controller.isDownloadingVietnamPlaces ||
                    controller.cachedGooglePlaceCount == 0
                ? null
                : controller.clearCachedGooglePlaces,
          ),
        ],
      ),
    );
  }

  Future<void> _showDiscoveryFilters(LandmarkController controller) async {
    var province = controller.provinceFilter;
    var category = controller.categoryFilter;
    var sort = controller.sortFilter;
    if (province != null &&
        !controller.provinces.any((item) => item.maTinh == province)) {
      province = null;
    }
    if (category != null &&
        !controller.categories.any((item) => item.maDanhMuc == category)) {
      category = null;
    }
    const sortValues = [
      'moi-nhat',
      'danh-gia-cao',
      'yeu-thich-nhieu',
      'ten-az',
    ];
    if (!sortValues.contains(sort)) sort = 'moi-nhat';
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (_, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              16 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Lọc địa danh',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int?>(
                  initialValue: province,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tỉnh/thành'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Tất cả')),
                    ...controller.provinces.map(
                      (x) => DropdownMenuItem(
                        value: x.maTinh,
                        child: Text(x.tenTinh),
                      ),
                    ),
                  ],
                  onChanged: (value) => setSheetState(() => province = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int?>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Tất cả')),
                    ...controller.categories.map(
                      (x) => DropdownMenuItem(
                        value: x.maDanhMuc,
                        child: Text(x.tenDanhMuc),
                      ),
                    ),
                  ],
                  onChanged: (value) => setSheetState(() => category = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: sort,
                  decoration: const InputDecoration(labelText: 'Sắp xếp'),
                  items: const [
                    DropdownMenuItem(
                      value: 'moi-nhat',
                      child: Text('Mới cập nhật'),
                    ),
                    DropdownMenuItem(
                      value: 'danh-gia-cao',
                      child: Text('Đánh giá cao'),
                    ),
                    DropdownMenuItem(
                      value: 'yeu-thich-nhieu',
                      child: Text('Được yêu thích'),
                    ),
                    DropdownMenuItem(value: 'ten-az', child: Text('Tên A-Z')),
                  ],
                  onChanged: (value) =>
                      setSheetState(() => sort = value ?? 'moi-nhat'),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        province = null;
                        category = null;
                        sort = 'moi-nhat';
                        Navigator.pop(sheetContext, true);
                      },
                      child: const Text('Xóa lọc'),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(sheetContext, true),
                      icon: const Icon(Icons.check),
                      label: const Text('Áp dụng'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (applied == true) {
      await controller.applyDiscoveryFilters(
        provinceId: province,
        categoryId: category,
        sort: sort,
      );
    }
  }

  Widget _buildApiStatus(LandmarkController controller, bool isEn) {
    final isError = controller.apiStatus == ApiStatus.error;
    final isLoading = controller.apiStatus == ApiStatus.loading;
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isError ? Colors.red.withOpacity(0.12) : themeColors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          if (isLoading)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? Colors.redAccent : colorScheme.secondary,
              size: 18,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isLoading
                  ? (isEn
                        ? 'Finding nearby places...'
                        : 'Đang tìm địa điểm gần bạn...')
                  : isError
                  ? controller.apiErrorMessage
                  : (isEn ? 'Nearby places loaded' : 'Đã tải địa điểm gần bạn'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isError ? Colors.redAccent : themeColors.onSurfaceMuted,
                fontSize: 12,
              ),
            ),
          ),
          if (!isLoading && !isError)
            TextButton(
              onPressed: controller.clearApiResults,
              child: Text(isEn ? 'Clear' : 'Xóa'),
            ),
        ],
      ),
    );
  }

  Widget _buildNearbyTab(LandmarkController controller, bool isEn) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEn ? 'Recommended near you' : 'Gợi ý gần tôi',
                style: TextStyle(
                  color: themeColors.onSurface,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                controller.hasUserLocation
                    ? (isEn
                          ? 'Sorted from your location: ${controller.userLocationName}'
                          : 'Sắp xếp theo vị trí: ${controller.userLocationName}')
                    : (isEn
                          ? 'Choose a simulated location or tap locate on the map.'
                          : 'Chọn vị trí giả lập hoặc bấm định vị trên bản đồ.'),
                style: TextStyle(
                  color: themeColors.onSurfaceMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: LandmarkListView(
            recommendedOnly: true,
            showFilters: false,
            onOpenDetail: _openLandmarkDetail,
          ),
        ),
      ],
    );
  }

  Widget _buildAccountTab(bool isEn) {
    final auth = Provider.of<AuthController>(context);
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: themeColors.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: themeColors.outline),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.24),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(Icons.person, color: themeColors.accent, size: 34),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEn ? 'Guest traveler' : 'Khách du lịch',
                      style: TextStyle(
                        color: themeColors.onSurface,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      isEn
                          ? 'Sign-in features will be added later.'
                          : 'Tính năng đăng nhập sẽ được phát triển sau.',
                      style: TextStyle(
                        color: themeColors.onSurfaceMuted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildAccountStat(
                icon: Icons.bookmark,
                value: '0',
                label: isEn ? 'Saved' : 'Đã lưu',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildAccountStat(
                icon: Icons.star,
                value: '0',
                label: isEn ? 'Reviews' : 'Đánh giá',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildAccountStat(
                icon: Icons.route,
                value: '0',
                label: isEn ? 'Trips' : 'Chuyến đi',
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (!auth.isLoggedIn) ...[
          _buildAccountAction(
            icon: Icons.login,
            title: isEn ? 'Sign in' : 'Đăng nhập',
            subtitle: isEn
                ? 'Use a traveler or admin account.'
                : 'Dùng tài khoản người dùng hoặc quản trị.',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const LoginPage())),
          ),
          _buildAccountAction(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Admin',
            subtitle: 'Đăng nhập admin để mở khu quản trị.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const LoginPage(adminMode: true),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (auth.isAdmin) ...[
          _buildAccountSectionTitle('Quản trị'),
          _buildAccountAction(
            icon: Icons.dashboard_customize_outlined,
            title: 'Khu quản trị',
            subtitle: 'Quản lý địa danh và dữ liệu hệ thống.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminDashboardPage()),
            ),
          ),
          const SizedBox(height: 8),
        ],
        _buildAccountSectionTitle(
          isEn ? 'Your travel space' : 'Không gian du lịch',
        ),
        _buildAccountAction(
          icon: Icons.bookmark_outline,
          title: isEn ? 'Saved destinations' : 'Địa điểm đã lưu',
          subtitle: isEn
              ? 'Places you want to visit will appear here.'
              : 'Các địa điểm bạn muốn ghé thăm sẽ nằm ở đây.',
        ),
        _buildAccountAction(
          icon: Icons.rate_review_outlined,
          title: isEn ? 'Reviews and comments' : 'Đánh giá và bình luận',
          subtitle: isEn
              ? 'Your ratings will be shown after review features are added.'
              : 'Đánh giá của bạn sẽ hiển thị khi tính năng này được thêm.',
        ),
        _buildAccountAction(
          icon: Icons.history,
          title: isEn ? 'Recent activity' : 'Hoạt động gần đây',
          subtitle: isEn
              ? 'Viewed destinations and route history will be tracked later.'
              : 'Lịch sử xem địa danh và chỉ đường sẽ được theo dõi sau.',
        ),
        const SizedBox(height: 18),
        _buildAccountSectionTitle(isEn ? 'Preferences' : 'Tùy chọn'),
        _buildThemeColorPicker(isEn),
        _buildAccountAction(
          icon: Icons.language,
          title: isEn ? 'Language' : 'Ngôn ngữ',
          subtitle: isEn ? 'Current: English' : 'Hiện tại: Tiếng Việt',
        ),
      ],
    );
  }

  Widget _buildThemeColorPicker(bool isEn) {
    final controller = Provider.of<LandmarkController>(context);
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: themeColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: themeColors.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: themeColors.onSurface.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.palette, color: themeColors.accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEn ? 'App color' : 'Màu ứng dụng',
                  style: TextStyle(
                    color: themeColors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: AppPalettes.all.map((palette) {
                    final selected = controller.palette.id == palette.id;
                    final label = isEn ? palette.nameEn : palette.nameVi;
                    return Tooltip(
                      message: label,
                      child: InkWell(
                        onTap: () => controller.updatePalette(palette),
                        borderRadius: BorderRadius.circular(12),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 42,
                          height: 34,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? themeColors.accent
                                  : themeColors.outline,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: _PaletteDot(color: palette.seed),
                              ),
                              Align(
                                alignment: Alignment.center,
                                child: _PaletteDot(color: palette.accent),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: _PaletteDot(color: palette.surfaceAlt),
                              ),
                              if (selected)
                                const Center(
                                  child: Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSectionTitle(String title) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          color: themeColors.onSurface,
          fontSize: 16,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildAccountStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: themeColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: themeColors.outline),
      ),
      child: Column(
        children: [
          Icon(icon, color: colorScheme.secondary, size: 20),
          const SizedBox(height: 7),
          Text(
            value,
            style: TextStyle(
              color: themeColors.onSurface,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: themeColors.onSurfaceMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountAction({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: themeColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: themeColors.outline),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: themeColors.onSurface.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: themeColors.accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: themeColors.onSurface,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: themeColors.onSurfaceMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: themeColors.onSurfaceMuted.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaletteDot extends StatelessWidget {
  final Color color;

  const _PaletteDot({required this.color});

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      width: 14,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: themeColors.outline, width: 0.6),
      ),
    );
  }
}

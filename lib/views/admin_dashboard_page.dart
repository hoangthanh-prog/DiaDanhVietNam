import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import 'package:provider/provider.dart';
import 'admin_landmark_page.dart';
import 'admin_tools_pages.dart';

class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final role = context.watch<AuthController>().user?.vaiTro ?? '';
    final canManageUsers = role == 'Admin' || role == 'SuperAdmin';

    return Scaffold(
      appBar: AppBar(title: const Text('Quản trị')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Text(
            'Khu quản trị',
            style: TextStyle(
              color: themeColors.onSurface,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Quản lý dữ liệu dùng trực tiếp bởi ứng dụng.',
            style: TextStyle(color: themeColors.onSurfaceMuted),
          ),
          const SizedBox(height: 16),
          _AdminTile(
            icon: Icons.place_outlined,
            title: 'Quản lý địa danh',
            subtitle: 'Thêm, sửa, xóa địa danh từ API.',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminLandmarkPage()),
            ),
          ),
          _AdminTile(
            icon: Icons.category_outlined,
            title: 'Quản lý danh mục',
            subtitle: 'Thêm, sửa và xóa danh mục.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminCategoryPage()),
            ),
          ),
          if (canManageUsers)
            _AdminTile(
              icon: Icons.people_outline,
              title: 'Quản lý người dùng',
              subtitle: 'Xem, khóa, mở khóa và xóa người dùng.',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminUserPage()),
              ),
            ),
          if (role == 'SuperAdmin')
            _AdminTile(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Tài khoản quản trị',
              subtitle: 'Tạo, sửa, khóa và phân quyền quản trị viên.',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminAccountPage()),
              ),
            ),
          _AdminTile(
            icon: Icons.bar_chart_outlined,
            title: 'Thống kê',
            subtitle: 'Tổng quan địa danh, đánh giá và bình luận.',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminStatsPage()),
            ),
          ),
          if (canManageUsers)
            _AdminTile(
              icon: Icons.history,
              title: 'Nhật ký quản trị',
              subtitle: 'Theo dõi hoạt động quản trị hệ thống.',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdminLogPage()),
              ),
            ),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: themeColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: themeColors.outline),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: themeColors.accent),
        title: Text(
          title,
          style: TextStyle(
            color: themeColors.onSurface,
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: themeColors.onSurfaceMuted),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: themeColors.onSurfaceMuted.withOpacity(0.5),
        ),
      ),
    );
  }
}

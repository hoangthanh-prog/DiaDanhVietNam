import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.adminMode = false});

  final bool adminMode;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late bool _adminMode = widget.adminMode;
  bool _registerMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final themeColors = Theme.of(context).extension<AppThemeColors>()!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_adminMode ? 'Đăng nhập quản trị' : 'Tài khoản'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: themeColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: themeColors.outline),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _adminMode
                              ? Icons.admin_panel_settings
                              : Icons.person,
                          color: themeColors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _adminMode
                                  ? 'Khu quản trị'
                                  : (_registerMode
                                        ? 'Tạo tài khoản'
                                        : 'Đăng nhập'),
                              style: TextStyle(
                                color: themeColors.onSurface,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _adminMode
                                  ? 'Dùng tài khoản Admin/SuperAdmin/ContentManager.'
                                  : 'Chỉ cần đăng nhập khi lưu, bình luận hoặc đánh giá.',
                              style: TextStyle(
                                color: themeColors.onSurfaceMuted,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_registerMode && !_adminMode)
                    _field(
                      controller: _nameController,
                      label: 'Họ tên',
                      icon: Icons.badge_outlined,
                    ),
                  _field(
                    controller: _emailController,
                    label: 'Email',
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  _field(
                    controller: _passwordController,
                    label: 'Mật khẩu',
                    icon: Icons.lock_outline,
                    obscureText: true,
                  ),
                  if (auth.errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      auth.errorMessage,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: auth.isLoading ? null : _submit,
                    icon: auth.isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: Text(_registerMode ? 'Đăng ký' : 'Đăng nhập'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    value: _adminMode,
                    onChanged: _registerMode
                        ? null
                        : (value) => setState(() => _adminMode = value),
                    title: Text(
                      'Đăng nhập admin',
                      style: TextStyle(
                        color: themeColors.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (!_adminMode)
                    TextButton(
                      onPressed: () =>
                          setState(() => _registerMode = !_registerMode),
                      child: Text(
                        _registerMode
                            ? 'Đã có tài khoản? Đăng nhập'
                            : 'Chưa có tài khoản? Đăng ký',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: (value) {
          if (value == null || value.trim().isEmpty) return 'Không được trống';
          return null;
        },
        decoration: InputDecoration(prefixIcon: Icon(icon), labelText: label),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthController>();
    final ok = _registerMode
        ? await auth.register(
            hoTen: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          )
        : await auth.login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            admin: _adminMode,
          );

    if (!mounted) return;
    if (_registerMode && ok) {
      setState(() => _registerMode = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng ký thành công, hãy đăng nhập.')),
      );
      return;
    }
    if (ok) Navigator.of(context).pop();
  }
}

import 'package:flutter/material.dart';

import '../models/api_models.dart';
import '../services/account_api_service.dart';

/// Inline form for creating or editing a comment.
///
/// Shown directly within the page (not as a dialog/route), so the API call
/// only runs when the user presses the submit button and there is no
/// dialog-close/focus race that can crash the framework
/// ('_dependents.isEmpty') when the API responds very fast (local backend).
class CommentFormInline extends StatefulWidget {
  const CommentFormInline({
    super.key,
    required this.api,
    required this.maDiaDanh,
    this.initial,
    required this.onCancel,
    required this.onSaved,
  });

  final AccountApiService api;
  final int maDiaDanh;
  final CommentDto? initial;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<CommentFormInline> createState() => _CommentFormInlineState();
}

class _CommentFormInlineState extends State<CommentFormInline> {
  final _formKey = GlobalKey<FormState>();
  late final _content = TextEditingController(
    text: widget.initial?.noiDung ?? '',
  );
  bool _saving = false;
  String _error = '';

  bool get _editing => widget.initial != null;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      if (_editing) {
        await widget.api.updateComment(
          CommentDto(
            maBinhLuan: widget.initial!.maBinhLuan,
            maDiaDanh: widget.initial!.maDiaDanh,
            tenDiaDanh: widget.initial!.tenDiaDanh,
            noiDung: _content.text.trim(),
            ngayBinhLuan: widget.initial!.ngayBinhLuan,
          ),
        );
      } else {
        await widget.api.createComment(
          maDiaDanh: widget.maDiaDanh,
          content: _content.text.trim(),
        );
      }
      if (!mounted) return;
      widget.onSaved();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _content,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: _editing
                      ? 'Chỉnh sửa bình luận'
                      : 'Viết bình luận',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Nội dung không được để trống'
                    : null,
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_error, style: TextStyle(color: Colors.red.shade700)),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_outlined),
                      label: Text(_editing ? 'Lưu' : 'Đăng'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline form for creating or editing a review (rating + comment).
class ReviewFormInline extends StatefulWidget {
  const ReviewFormInline({
    super.key,
    required this.api,
    required this.maDiaDanh,
    this.initial,
    required this.onCancel,
    required this.onSaved,
  });

  final AccountApiService api;
  final int maDiaDanh;
  final ReviewDto? initial;
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  @override
  State<ReviewFormInline> createState() => _ReviewFormInlineState();
}

class _ReviewFormInlineState extends State<ReviewFormInline> {
  final _formKey = GlobalKey<FormState>();
  late final _content = TextEditingController(
    text: widget.initial?.noiDung ?? '',
  );
  late int _stars = widget.initial?.soSao ?? 5;
  bool _saving = false;
  String _error = '';

  bool get _editing => widget.initial != null;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      if (_editing) {
        await widget.api.updateReview(
          ReviewDto(
            maDanhGia: widget.initial!.maDanhGia,
            maDiaDanh: widget.initial!.maDiaDanh,
            tenDiaDanh: widget.initial!.tenDiaDanh,
            soSao: _stars,
            noiDung: _content.text.trim(),
            ngayDanhGia: widget.initial!.ngayDanhGia,
          ),
        );
      } else {
        await widget.api.createReview(
          maDiaDanh: widget.maDiaDanh,
          stars: _stars,
          content: _content.text.trim(),
        );
      }
      if (!mounted) return;
      widget.onSaved();
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _editing ? 'Chỉnh sửa đánh giá' : 'Đánh giá địa danh',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  5,
                  (index) => IconButton(
                    onPressed: () => setState(() => _stars = index + 1),
                    icon: Icon(
                      index < _stars ? Icons.star : Icons.star_border,
                    ),
                    color: Colors.amber,
                  ),
                ),
              ),
              TextFormField(
                controller: _content,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Cảm nhận (không bắt buộc)',
                ),
              ),
              if (_error.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_error, style: TextStyle(color: Colors.red.shade700)),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_outlined),
                      label: Text(_editing ? 'Lưu' : 'Đăng'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline form for editing the signed-in user's profile name.
///
/// [onSubmit] performs the actual API call and returns whether it
/// succeeded; the form closes itself only on success.
class EditProfileFormInline extends StatefulWidget {
  const EditProfileFormInline({
    super.key,
    required this.currentName,
    required this.onCancel,
    required this.onSubmit,
  });

  final String currentName;
  final VoidCallback onCancel;
  final Future<bool> Function(String name) onSubmit;

  @override
  State<EditProfileFormInline> createState() => _EditProfileFormInlineState();
}

class _EditProfileFormInlineState extends State<EditProfileFormInline> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.currentName);
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await widget.onSubmit(_name.text.trim());
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Họ tên',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Họ tên không được để trống'
                    : null,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save_outlined),
                      label: const Text('Lưu'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Inline form for changing the signed-in user's password.
///
/// [onSubmit] performs the actual API call and returns whether it
/// succeeded; the form closes itself only on success.
class ChangePasswordFormInline extends StatefulWidget {
  const ChangePasswordFormInline({
    super.key,
    required this.onCancel,
    required this.onSubmit,
  });

  final VoidCallback onCancel;
  final Future<bool> Function(String oldPassword, String newPassword)
  onSubmit;

  @override
  State<ChangePasswordFormInline> createState() =>
      _ChangePasswordFormInlineState();
}

class _ChangePasswordFormInlineState extends State<ChangePasswordFormInline> {
  final _formKey = GlobalKey<FormState>();
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final ok = await widget.onSubmit(_old.text, _new.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _passwordField(
                _old,
                'Mật khẩu hiện tại',
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Không được để trống';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              _passwordField(
                _new,
                'Mật khẩu mới',
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Mật khẩu mới cần ít nhất 6 ký tự';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              _passwordField(
                _confirm,
                'Nhập lại mật khẩu mới',
                validator: (value) {
                  if (value != _new.text) {
                    return 'Mật khẩu nhập lại không khớp';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : widget.onCancel,
                      child: const Text('Hủy'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.lock_reset_outlined),
                      label: const Text('Đổi mật khẩu'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _passwordField(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline),
      ),
      validator: validator,
    );
  }
}

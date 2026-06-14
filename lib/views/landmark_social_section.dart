import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../models/api_models.dart';
import '../services/account_api_service.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'login_page.dart';
import 'social_form_pages.dart';

class LandmarkSocialSection extends StatefulWidget {
  const LandmarkSocialSection({super.key, required this.landmarkId});

  final int landmarkId;

  @override
  State<LandmarkSocialSection> createState() => _LandmarkSocialSectionState();
}

class _LandmarkSocialSectionState extends State<LandmarkSocialSection> {
  bool _loading = true;
  bool _favorite = false;
  String _error = '';
  List<ReviewDto> _reviews = [];
  List<CommentDto> _comments = [];
  bool _showReviewForm = false;
  bool _showCommentForm = false;
  late AccountApiService _api;

  @override
  void initState() {
    super.initState();
    _api = AccountApiService(context.read<ApiClient>());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await Future.wait([
        _api.isFavorite(widget.landmarkId),
        _api.getReviews(widget.landmarkId),
        _api.getComments(widget.landmarkId),
      ]);
      if (!mounted) return;
      setState(() {
        _favorite = result[0] as bool;
        _reviews = result[1] as List<ReviewDto>;
        _comments = result[2] as List<CommentDto>;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _ensureLogin() async {
    if (context.read<AuthController>().isLoggedIn) return true;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
    return mounted && context.read<AuthController>().isLoggedIn;
  }

  Future<void> _toggleFavorite() async {
    if (!await _ensureLogin()) return;
    try {
      if (_favorite) {
        await _api.removeFavorite(widget.landmarkId);
      } else {
        await _api.addFavorite(widget.landmarkId);
      }
      if (mounted) setState(() => _favorite = !_favorite);
    } catch (e) {
      _message('$e');
    }
  }

  Future<void> _review() async {
    if (!await _ensureLogin()) return;
    setState(() {
      _showReviewForm = !_showReviewForm;
      if (_showReviewForm) _showCommentForm = false;
    });
  }

  Future<void> _comment() async {
    if (!await _ensureLogin()) return;
    setState(() {
      _showCommentForm = !_showCommentForm;
      if (_showCommentForm) _showReviewForm = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeColors>()!;
    if (_loading) return const LinearProgressIndicator();
    if (_error.isNotEmpty) {
      return ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text(_error),
        trailing: IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _toggleFavorite,
                icon: Icon(_favorite ? Icons.bookmark : Icons.bookmark_border),
                label: Text(_favorite ? 'Đã yêu thích' : 'Yêu thích'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _review,
                icon: const Icon(Icons.star_outline),
                label: const Text('Đánh giá'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Bình luận',
              onPressed: _comment,
              icon: const Icon(Icons.chat_bubble_outline),
            ),
          ],
        ),
        if (_showReviewForm)
          ReviewFormInline(
            api: _api,
            maDiaDanh: widget.landmarkId,
            onCancel: () => setState(() => _showReviewForm = false),
            onSaved: () {
              setState(() => _showReviewForm = false);
              _load();
            },
          ),
        if (_showCommentForm)
          CommentFormInline(
            api: _api,
            maDiaDanh: widget.landmarkId,
            onCancel: () => setState(() => _showCommentForm = false),
            onSaved: () {
              setState(() => _showCommentForm = false);
              _load();
            },
          ),
        const SizedBox(height: 22),
        Text(
          'Đánh giá (${_reviews.length})',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        if (_reviews.isEmpty)
          Text(
            'Chưa có đánh giá.',
            style: TextStyle(color: colors.onSurfaceMuted),
          )
        else
          ..._reviews
              .take(5)
              .map(
                (review) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    review.hoTen.isEmpty ? 'Người dùng' : review.hoTen,
                  ),
                  subtitle: Text(
                    review.noiDung.isEmpty
                        ? 'Không có nội dung'
                        : review.noiDung,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('${review.soSao}'),
                      const Icon(Icons.star, color: Colors.amber, size: 17),
                    ],
                  ),
                ),
              ),
        const SizedBox(height: 16),
        Text(
          'Bình luận (${_comments.length})',
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        if (_comments.isEmpty)
          Text(
            'Chưa có bình luận.',
            style: TextStyle(color: colors.onSurfaceMuted),
          )
        else
          ..._comments
              .take(10)
              .map(
                (comment) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_circle_outlined),
                  title: Text(
                    comment.hoTen.isEmpty ? 'Người dùng' : comment.hoTen,
                  ),
                  subtitle: Text(comment.noiDung),
                ),
              ),
      ],
    );
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

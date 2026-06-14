import 'package:flutter/foundation.dart';

import '../models/api_models.dart';
import 'api_client.dart';

class AccountApiService {
  AccountApiService(this._client);

  final ApiClient _client;

  Future<List<FavoriteDto>> getFavorites() async {
    final json = await _client.get('yeu-thich');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(FavoriteDto.fromJson)
        .toList();
  }

  Future<void> removeFavorite(int maDiaDanh) async {
    await _client.delete('yeu-thich/$maDiaDanh');
  }

  Future<bool> isFavorite(int maDiaDanh) async {
    try {
      final json = await _client.get('yeu-thich/kiem-tra/$maDiaDanh');
      if (json == null) {
        debugPrint('[AccountApiService] isFavorite: API returned null');
        return false;
      }
      if (json is! Map<String, dynamic>) {
        debugPrint(
          '[AccountApiService] isFavorite: Unexpected response type: ${json.runtimeType}',
        );
        return false;
      }
      final map = json as Map<String, dynamic>;
      final result = map['isFavorite'] == true || map['IsFavorite'] == true;
      return result;
    } catch (e) {
      debugPrint('[AccountApiService] isFavorite error: $e');
      return false;
    }
  }

  Future<void> addFavorite(int maDiaDanh) async {
    await _client.post('yeu-thich/$maDiaDanh');
  }

  Future<List<ReviewDto>> getReviews(int maDiaDanh) async {
    final json = await _client.get('danh-gia/dia-danh/$maDiaDanh');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(ReviewDto.fromJson)
        .toList();
  }

  Future<void> createReview({
    required int maDiaDanh,
    required int stars,
    required String content,
  }) async {
    await _client.post('danh-gia', {
      'maDiaDanh': maDiaDanh,
      'soSao': stars,
      'noiDung': content.trim().isEmpty ? null : content.trim(),
    });
  }

  Future<List<ReviewDto>> getMyReviews() async {
    final json = await _client.get('danh-gia/cua-toi');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(ReviewDto.fromJson)
        .toList();
  }

  Future<void> updateReview(ReviewDto review) async {
    await _client.put('danh-gia/${review.maDanhGia}', {
      'maDiaDanh': review.maDiaDanh,
      'soSao': review.soSao,
      'noiDung': review.noiDung,
    });
  }

  Future<void> deleteReview(int id) async {
    await _client.delete('danh-gia/$id');
  }

  Future<List<CommentDto>> getMyComments() async {
    final json = await _client.get('binh-luan/cua-toi');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(CommentDto.fromJson)
        .toList();
  }

  Future<List<CommentDto>> getComments(int maDiaDanh) async {
    final json = await _client.get('binh-luan/dia-danh/$maDiaDanh');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(CommentDto.fromJson)
        .toList();
  }

  Future<void> createComment({
    required int maDiaDanh,
    required String content,
  }) async {
    await _client.post('binh-luan', {
      'maDiaDanh': maDiaDanh,
      'noiDung': content.trim(),
    });
  }

  Future<void> updateComment(CommentDto comment) async {
    await _client.put('binh-luan/${comment.maBinhLuan}', {
      'maDiaDanh': comment.maDiaDanh,
      'noiDung': comment.noiDung,
    });
  }

  Future<void> deleteComment(int id) async {
    await _client.delete('binh-luan/$id');
  }
}

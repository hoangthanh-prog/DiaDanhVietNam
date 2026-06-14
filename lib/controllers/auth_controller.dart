import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/api_models.dart';
import '../services/api_client.dart';
import '../services/dia_danh_api_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthApiService? service}) : _service = service;

  AuthApiService? _service;
  AuthSession? _session;
  bool _isLoading = false;
  String _errorMessage = '';

  AuthSession? get session => _session;
  AuthUser? get user => _session?.user;
  String? get token => _session?.token;
  bool get isLoggedIn => _session != null;
  bool get isAdmin => _session?.user.isAdmin ?? false;
  bool get isLoading => _isLoading;
  String get errorMessage => _errorMessage;
  static const _sessionKey = 'auth_session';

  void attachClient(ApiClient client) {
    _service = AuthApiService(client);
  }

  Future<bool> login({
    required String email,
    required String password,
    bool admin = false,
  }) async {
    final service = _service;
    if (service == null) return false;

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      _session = await service.login(
        email: email,
        password: password,
        admin: admin,
      );
      await _saveSession();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String hoTen,
    required String email,
    required String password,
  }) async {
    final service = _service;
    if (service == null) return false;

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      await service.register(hoTen: hoTen, email: email, password: password);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile(String hoTen) async {
    final service = _service;
    final current = _session;
    if (service == null || current == null) return false;

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();
    try {
      await service.updateProfile(hoTen);
      _session = AuthSession(
        token: current.token,
        user: current.user.copyWith(hoTen: hoTen),
      );
      await _saveSession();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final service = _service;
    if (service == null || _session == null) return false;

    _isLoading = true;
    _errorMessage = '';
    notifyListeners();
    try {
      await service.changePassword(
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await _service?.logout();
    } catch (_) {
      // JWT logout is local; clear the session even if the API is unavailable.
    }
    _session = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
    } catch (_) {
      // Native plugins may be unavailable during a hot restart.
    }
    _errorMessage = '';
    notifyListeners();
  }

  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_sessionKey);
      if (value == null || value.isEmpty) return;
      _session = AuthSession.fromJson(
        jsonDecode(value) as Map<String, dynamic>,
      );
      notifyListeners();
    } catch (_) {
      // Start as a guest if the stored value or native channel is unavailable.
    }

    await _validateSession();
  }

  // Confirms the stored JWT is still accepted by the server; an expired or
  // revoked token must not leave the user stuck in a logged-in state.
  Future<void> _validateSession() async {
    final service = _service;
    if (service == null || _session == null) return;

    try {
      await service.getMe();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await logout();
      }
    } catch (_) {
      // Keep the session if the API is unreachable; retry on next request.
    }
  }

  Future<void> _saveSession() async {
    final session = _session;
    if (session == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
    } catch (_) {
      // Keep the in-memory session when persistence is temporarily unavailable.
    }
  }
}

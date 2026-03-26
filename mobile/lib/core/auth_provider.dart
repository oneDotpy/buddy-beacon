import 'package:flutter/material.dart';
import 'api_client.dart';

class AuthProvider extends ChangeNotifier {
  Map<String, dynamic>? _user;
  bool _loading = true;

  Map<String, dynamic>? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;

  String get firstName => _user?['first_name'] ?? '';
  int get userId => _user?['id'] ?? 0;

  Future<void> init() async {
    final token = await ApiClient.getToken();
    if (token != null) {
      _user = await ApiClient.getMe();
    }
    _loading = false;
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    try {
      final result = await ApiClient.login(email: email, password: password);
      if (result['status'] == 200) {
        _user = await ApiClient.getMe();
        notifyListeners();
        return null; // success
      }
      final data = result['data'] as Map<String, dynamic>;
      return data['detail'] ?? 'Invalid credentials.';
    } catch (_) {
      return 'Could not connect to server. Is it running?';
    }
  }

  Future<String?> register({
    required String email,
    required String firstName,
    required String lastName,
    required String password,
    required String password2,
  }) async {
    try {
      final result = await ApiClient.register(
        email: email,
        firstName: firstName,
        lastName: lastName,
        password: password,
        password2: password2,
      );
      if (result['status'] == 201) {
        _user = (result['data'] as Map<String, dynamic>)['user'];
        notifyListeners();
        return null;
      }
      final data = result['data'] as Map<String, dynamic>;
      // Return first error message
      for (final v in data.values) {
        if (v is List && v.isNotEmpty) return v.first.toString();
      }
      return 'Registration failed.';
    } catch (_) {
      return 'Could not connect to server. Is it running?';
    }
  }

  Future<void> logout() async {
    await ApiClient.clearTokens();
    _user = null;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    _user = await ApiClient.getMe();
    notifyListeners();
  }
}

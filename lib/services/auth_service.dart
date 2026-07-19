import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthService {
  // update to your actual API base URL
  // Android emulator -> http://10.0.2.2:8000/api
  // iOS simulator    -> http://127.0.0.1:8000/api
  // Real device       -> http://<your-machine-lan-ip>:8000/api
  // Production        -> https://your-domain.com/api
  static const String baseUrl = "https://billing.solankiparth.info/api";
  // static const String baseUrl = "http://laravel.solankiparth.info/api";

  static final _storage = const FlutterSecureStorage();
  static const _tokenKey = "auth_token";

  // ---------- Token helpers ----------
  static Future<void> _saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> _clearToken() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null;
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      "Accept": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

  // ---------- Register ----------
  static Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/register"),
        headers: {"Accept": "application/json"},
        body: {
          "name": name,
          "email": email,
          "password": password,
          "password_confirmation": passwordConfirmation,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        await _saveToken(data["token"]);
        return AuthResult(success: true, user: data["user"]);
      }

      return AuthResult(success: false, message: _extractError(data));
    } catch (e) {
      return AuthResult(success: false, message: "Network error: $e");
    }
  }

  // ---------- Login ----------
  static Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/login"),
        headers: {"Accept": "application/json"},
        body: {"email": email, "password": password},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await _saveToken(data["token"]);
        return AuthResult(success: true, user: data["user"]);
      }

      return AuthResult(success: false, message: _extractError(data));
    } catch (e) {
      return AuthResult(success: false, message: "Network error: $e");
    }
  }

  // ---------- Get current user ----------
  static Future<Map<String, dynamic>?> getCurrentUser() async {
    final token = await getToken();
    if (token == null) return null;

    try {
      final response = await http.get(
        Uri.parse("$baseUrl/user"),
        headers: await _authHeaders(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      // token invalid/expired -> clear it
      if (response.statusCode == 401) {
        await _clearToken();
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ---------- Logout (this device only) ----------
  static Future<void> logout() async {
    try {
      await http.post(
        Uri.parse("$baseUrl/logout"),
        headers: await _authHeaders(),
      );
    } catch (_) {
      // ignore network errors, clear local token regardless
    }
    await _clearToken();
  }

  // ---------- Logout everywhere ----------
  static Future<void> logoutAll() async {
    try {
      await http.post(
        Uri.parse("$baseUrl/logout-all"),
        headers: await _authHeaders(),
      );
    } catch (_) {}
    await _clearToken();
  }

  static String _extractError(Map<String, dynamic> data) {
    if (data["errors"] != null) {
      final errors = data["errors"] as Map<String, dynamic>;
      return errors.values.first[0];
    }
    if (data["message"] != null) return data["message"];
    return "Something went wrong";
  }
}

class AuthResult {
  final bool success;
  final String? message;
  final dynamic user;

  AuthResult({required this.success, this.message, this.user});
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_app/services/auth_service.dart';

class ProductService {
  static const String baseUrl = "https://billing.solankiparth.info/api";

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getToken();
    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

  // ---------- Get all products ----------
  static Future<ProductResult> getProducts() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/products"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List list = data['data'] ?? [];
        return ProductResult(success: true, products: list);
      }

      return ProductResult(success: false, message: _extractError(response));
    } catch (e) {
      return ProductResult(success: false, message: "Network error: $e");
    }
  }

  // ---------- Create ----------
  static Future<ProductResult> addProduct({
    required String name,
    required String price,
    String? description,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/products"),
        headers: await _headers(),
        body: jsonEncode({
          "name": name,
          "price": price,
          "description": description,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return ProductResult(success: true);
      }

      return ProductResult(success: false, message: _extractError(response));
    } catch (e) {
      return ProductResult(success: false, message: "Network error: $e");
    }
  }

  // ---------- Update ----------
  static Future<ProductResult> updateProduct({
    required dynamic id,
    required String name,
    required String price,
    String? description,
  }) async {
    try {
      final response = await http.put(
        Uri.parse("$baseUrl/products/$id"),
        headers: await _headers(),
        body: jsonEncode({
          "name": name,
          "price": price,
          "description": description,
        }),
      );

      if (response.statusCode == 200) {
        return ProductResult(success: true);
      }

      return ProductResult(success: false, message: _extractError(response));
    } catch (e) {
      return ProductResult(success: false, message: "Network error: $e");
    }
  }

  // ---------- Delete ----------
  static Future<ProductResult> deleteProduct(dynamic id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/products/$id"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        return ProductResult(success: true);
      }

      return ProductResult(success: false, message: _extractError(response));
    } catch (e) {
      return ProductResult(success: false, message: "Network error: $e");
    }
  }

  static String _extractError(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (data["message"] != null) return data["message"];
      if (data["errors"] != null) {
        final errors = data["errors"] as Map<String, dynamic>;
        return errors.values.first[0];
      }
    } catch (_) {}
    return "Something went wrong (${response.statusCode})";
  }
}

class ProductResult {
  final bool success;
  final String? message;
  final List? products;

  ProductResult({required this.success, this.message, this.products});
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_app/services/auth_service.dart';

class BillService {
  static const String baseUrl = "https://billing.solankiparth.info/api";

  static Future<Map<String, String>> _headers() async {
    final token = await AuthService.getToken();
    return {
      "Accept": "application/json",
      "Content-Type": "application/json",
      if (token != null) "Authorization": "Bearer $token",
    };
  }

  // ---------- Get all bills ----------
  static Future<BillResult> getBills() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/bills"),
        headers: await _headers(),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List list = data['data'] ?? [];
        return BillResult(success: true, bills: list);
      }

      return BillResult(success: false, message: _extractError(response));
    } catch (e) {
      return BillResult(success: false, message: "Network error: $e");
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

class BillResult {
  final bool success;
  final String? message;
  final List? bills;

  BillResult({required this.success, this.message, this.bills});
}

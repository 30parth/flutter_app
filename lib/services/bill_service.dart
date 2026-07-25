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

  static Future<BillResult> getBills() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/bills"),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return BillResult(success: true, bills: data['data'] ?? []);
      }
      return BillResult(success: false, message: _extractError(response));
    } catch (e) {
      return BillResult(success: false, message: "Network error: $e");
    }
  }

  static Future<BillResult> saveBill({
    int? id, // null = create, non-null = update
    required String date,
    required String billNo,
    required String customerName,
    String? contactNumber,
    String? notes,
    required List<Map<String, dynamic>> products,
  }) async {
    try {
      final body = jsonEncode({
        "date": date,
        "bill_no": billNo,
        "customer_name": customerName,
        "contact_number": contactNumber,
        "notes": notes,
        "products": products,
      });

      final response = id == null
          ? await http.post(
              Uri.parse("$baseUrl/bills"),
              headers: await _headers(),
              body: body,
            )
          : await http.put(
              Uri.parse("$baseUrl/bills/$id"),
              headers: await _headers(),
              body: body,
            );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return BillResult(success: true);
      }
      return BillResult(success: false, message: _extractError(response));
    } catch (e) {
      return BillResult(success: false, message: "Network error: $e");
    }
  }

  static Future<BillResult> deleteBill(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/bills/$id"),
        headers: await _headers(),
      );
      if (response.statusCode == 200) {
        return BillResult(success: true);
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

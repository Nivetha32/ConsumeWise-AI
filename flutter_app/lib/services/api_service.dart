import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class ApiService {
  static String get baseUrl => kIsWeb ? "http://127.0.0.1:8000" : "http://10.0.2.2:8000";

  static Future<Map<String, dynamic>?> predictRisk(int userId, double sugar, double fat, double salt, double energy) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/predict'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "user_id": userId,
          "sugar_100g": sugar,
          "fat_100g": fat,
          "salt_100g": salt,
          "energy_100g": energy,
        }),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("API Error: $e");
      return null;
    }
  }

  static Future<Map<String, dynamic>?> scanBarcode(int userId, String barcode) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/scan/$userId/$barcode'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print("API Error: $e");
      return null;
    }
  }
}

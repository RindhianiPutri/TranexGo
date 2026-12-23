import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class PaymentService {
  static const baseUrl = String.fromEnvironment('TRANEX_API', defaultValue: 'http://127.0.0.1:3000/api');

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic> body = const {}]) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Silakan login kembali.');
    final token = await user.getIdToken();
    final response = await http.post(Uri.parse('$baseUrl$path'),
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode(body)).timeout(const Duration(seconds: 90));
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) throw Exception('Respons backend tidak valid.');
    if (response.statusCode != 200 || decoded['success'] != true) {
      throw Exception(decoded['message'] ?? 'Permintaan gagal.');
    }
    return decoded;
  }
}

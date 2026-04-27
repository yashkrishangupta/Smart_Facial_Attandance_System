// lib/services/api_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ApiService {
  // For real phone on same WiFi:
  // static const String baseUrl = 'http://10.166.81.210:5000';
  static const String baseUrl = 'https://smuggler-epidermal-disburse.ngrok-free.dev';

  // // For Android emulator:
  // static const String baseUrl = 'http://10.0.2.2:5000';


  static const Duration shortTimeout  = Duration(seconds: 10);
  static const Duration normalTimeout = Duration(seconds: 60);
  static const Duration trainTimeout  = Duration(minutes: 5);

  // ── Health check ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(shortTimeout);
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'Connected'};
      }
      return {'success': false, 'message': 'Server error: ${response.statusCode}'};
    } on SocketException catch (e) {
      return {'success': false, 'message': 'Cannot reach server: $e'};
    } catch (e) {
      return {'success': false, 'message': 'Connection failed: $e'};
    }
  }

  // ── POST /register ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> registerStudent({
    required String sapid,
    required String name,
    required List<File> images,
  }) async {
    try {
      final uri     = Uri.parse('$baseUrl/register');
      final request = http.MultipartRequest('POST', uri);
      request.fields['sapid'] = sapid;
      request.fields['name']  = name;
      for (int i = 0; i < images.length; i++) {
        request.files.add(await http.MultipartFile.fromPath(
          'image', images[i].path, filename: 'photo_$i.jpg'));
      }
      final streamed = await request.send().timeout(normalTimeout);
      final response = await http.Response.fromStream(streamed);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      return {'success': false, 'message': 'No connection. Check backend.'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ── POST /train ───────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> trainAll() async {
    try {
      final response = await http
          .post(Uri.parse('$baseUrl/train'))
          .timeout(trainTimeout);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      return {'success': false, 'message': 'No connection. Check backend.'};
    } catch (e) {
      return {'success': false, 'message': 'Training error: $e'};
    }
  }

  // ── POST /recognize ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> recognizeFace(File imageFile) async {
    try {
      final uri     = Uri.parse('$baseUrl/recognize');
      final request = http.MultipartRequest('POST', uri);
      request.files.add(await http.MultipartFile.fromPath(
        'image', imageFile.path, filename: 'capture.jpg'));
      final streamed = await request.send().timeout(normalTimeout);
      final response = await http.Response.fromStream(streamed);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      return {'success': false, 'message': 'No connection. Check backend.'};
    } catch (e) {
      return {'success': false, 'message': 'Recognition error: $e'};
    }
  }

  // ── GET /attendance ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getAttendance({String? date}) async {
    try {
      final uri = Uri.parse('$baseUrl/attendance').replace(
        queryParameters: date != null ? {'date': date} : null,
      );
      final response = await http.get(uri).timeout(normalTimeout);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      return {'success': false, 'message': 'No connection. Check backend.'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // ── GET /attendance/download URL ──────────────────────────────────────────
  static String getDownloadUrl({String format = 'csv', String? date}) {
    final params = {'format': format, if (date != null) 'date': date};
    return Uri.parse('$baseUrl/attendance/download')
        .replace(queryParameters: params)
        .toString();
  }

  // ── GET /students ─────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStudents() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/students'))
          .timeout(normalTimeout);
      return jsonDecode(response.body) as Map<String, dynamic>;
    } on SocketException {
      return {'success': false, 'message': 'No connection. Check backend.'};
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }
}


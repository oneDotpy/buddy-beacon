import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Change this to your machine's IP when testing on a real device.
// For iOS Simulator, localhost works fine.
const kBaseUrl = 'http://127.0.0.1:8000';
const kWsBase  = 'ws://127.0.0.1:8000';

class ApiClient {
  static final _storage = FlutterSecureStorage();

  // ── Token helpers ────────────────────────────────────────────────────────────

  static Future<String?> getToken() => _storage.read(key: 'access_token');
  static Future<String> wsUrl(String path) async {
    final token = await getToken();
    return '$kWsBase$path${token != null ? '?token=$token' : ''}';
  }
  static Future<void> saveTokens(String access, String refresh) async {
    await _storage.write(key: 'access_token', value: access);
    await _storage.write(key: 'refresh_token', value: refresh);
  }
  static Future<void> clearTokens() async {
    await _storage.deleteAll();
  }

  // ── Base request ─────────────────────────────────────────────────────────────

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final h = {'Content-Type': 'application/json'};
    if (auth) {
      final token = await getToken();
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  static Future<http.Response> get(String path) async {
    final resp = await http.get(
      Uri.parse('$kBaseUrl$path'),
      headers: await _headers(),
    );
    return resp;
  }

  static Future<http.Response> post(String path, Map<String, dynamic> body,
      {bool auth = true}) async {
    final resp = await http.post(
      Uri.parse('$kBaseUrl$path'),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    );
    return resp;
  }

  static Future<http.Response> patch(String path, Map<String, dynamic> body) async {
    final resp = await http.patch(
      Uri.parse('$kBaseUrl$path'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return resp;
  }

  // ── Auth ─────────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> register({
    required String email,
    required String firstName,
    required String lastName,
    required String password,
    required String password2,
  }) async {
    final resp = await post('/api/register/', {
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'password': password,
      'password2': password2,
    }, auth: false);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 201) {
      await saveTokens(data['access'], data['refresh']);
    }
    return {'status': resp.statusCode, 'data': data};
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final resp = await post('/api/token/', {
      'email': email,
      'password': password,
    }, auth: false);
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode == 200) {
      await saveTokens(data['access'], data['refresh']);
    }
    return {'status': resp.statusCode, 'data': data};
  }

  // ── Users ────────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getMe() async {
    final resp = await get('/api/me/');
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return null;
  }

  static Future<List<dynamic>> getAvailableBuddies() async {
    final resp = await get('/api/buddies/available/');
    if (resp.statusCode == 200) return jsonDecode(resp.body) as List;
    return [];
  }

  static Future<Map<String, dynamic>?> getUserProfile(int userId) async {
    final resp = await get('/api/users/$userId/');
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return null;
  }

  // ── Buddy requests ───────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>> createBuddyRequest({
    required int buddyId,
    required String destination,
    required String requestedTime,
  }) async {
    final resp = await post('/buddies/api/requests/', {
      'buddy_id': buddyId,
      'destination': destination,
      'requested_time': requestedTime,
    });
    return {'status': resp.statusCode, 'data': jsonDecode(resp.body)};
  }

  static Future<List<dynamic>> getIncomingRequests() async {
    final resp = await get('/buddies/api/requests/incoming/');
    if (resp.statusCode == 200) return jsonDecode(resp.body) as List;
    return [];
  }

  static Future<Map<String, dynamic>> respondToRequest(int pk, String action) async {
    final resp = await post('/buddies/api/requests/$pk/respond/', {'action': action});
    return {'status': resp.statusCode, 'data': jsonDecode(resp.body)};
  }

  // ── Sessions ─────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getSession(int pk) async {
    final resp = await get('/buddies/api/sessions/$pk/');
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return null;
  }

  static Future<bool> endSession(int pk) async {
    final resp = await post('/buddies/api/sessions/$pk/end/', {});
    return resp.statusCode == 200;
  }

  // ── Reviews ──────────────────────────────────────────────────────────────────

  static Future<bool> submitReview({
    required int sessionId,
    required int overall,
    required int friendliness,
    required int helpfulness,
    required String text,
  }) async {
    final resp = await post('/reviews/api/reviews/', {
      'session': sessionId,
      'overall_rating': overall,
      'friendliness_rating': friendliness,
      'helpfulness_rating': helpfulness,
      'written_review': text,
    });
    return resp.statusCode == 201;
  }

  // ── Emergency ────────────────────────────────────────────────────────────────

  static Future<bool> triggerEmergency({
    required String alertType,
    double? lat,
    double? lon,
    int? sessionId,
  }) async {
    final body = <String, dynamic>{'alert_type': alertType};
    if (lat != null) body['latitude'] = lat;
    if (lon != null) body['longitude'] = lon;
    if (sessionId != null) body['session'] = sessionId;
    final resp = await post('/emergency/api/emergency/', body);
    return resp.statusCode == 201;
  }
}

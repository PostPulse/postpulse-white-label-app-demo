import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PostPulseService {
  static const String baseUrl = 'https://api.post-pulse.com/v1';
  static const String _authUrl = 'https://auth.post-pulse.com/oauth/token';
  static const String _audience = 'https://api.post-pulse.com';

  // Demo credentials (client credentials grant)
  static const String clientId = 'YOUR_CLIENT_ID';
  static const String _clientSecret = 'YOUR_CLIENT_SECRET';

  // In-memory token cache
  String? _accessToken;
  DateTime? _tokenExpiry;

  /// Fetches or reuses a valid M2M access token via the client_credentials grant.
  Future<String> _ensureAccessToken() async {
    // Reuse cached token if still valid (with 60s safety margin)
    if (_accessToken != null &&
        _tokenExpiry != null &&
        DateTime.now().isBefore(_tokenExpiry!.subtract(const Duration(seconds: 60)))) {
      return _accessToken!;
    }

    final response = await http.post(
      Uri.parse(_authUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'client_id': clientId,
        'client_secret': _clientSecret,
        'grant_type': 'client_credentials',
        'audience': _audience,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _accessToken = data['access_token'] as String;
      final expiresIn = data['expires_in'] as int;
      _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn));
      print('[PostPulse] Access token obtained, expires in ${expiresIn}s');
      return _accessToken!;
    } else {
      throw Exception('Failed to obtain M2M token: ${response.statusCode} ${response.body}');
    }
  }

  Future<String?> getOrCreateUser(String externalUserId, String name, String email) async {
    final prefs = await SharedPreferences.getInstance();

    // Check if we already have the UUID stored
    final storedUuid = prefs.getString('post_pulse_user_uuid');
    if (storedUuid != null) return storedUuid;

    final token = await _ensureAccessToken();

    final response = await http.post(
      Uri.parse('$baseUrl/connect/users'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'externalUserId': externalUserId,
        'name': name,
        'email': email,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final uuid = data['uuid'];
      await prefs.setString('post_pulse_user_uuid', uuid);
      return uuid;
    } else {
      print('Failed to provision user: ${response.body}');
      return null;
    }
  }

  Future<String?> getConnectUrl(String platform, String redirectUri) async {
    final prefs = await SharedPreferences.getInstance();
    final userUuid = prefs.getString('post_pulse_user_uuid');

    if (userUuid == null) return null;

    final token = await _ensureAccessToken();

    final response = await http.post(
      Uri.parse('$baseUrl/connect/authorize-url'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'X-Connect-User-Id': userUuid,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'platform': platform.toUpperCase(),
        'redirectUri': redirectUri,
      }),
    );

    if (response.statusCode == 200) {
      return response.body; // Returns the app.post-pulse.com link
    } else {
      print('Failed to get connect URL: ${response.body}');
      return null;
    }
  }

  Future<List<dynamic>> getAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final userUuid = prefs.getString('post_pulse_user_uuid');

    if (userUuid == null) return [];

    final token = await _ensureAccessToken();

    final response = await http.get(
      Uri.parse('$baseUrl/accounts'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'X-Connect-User-Id': userUuid,
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return [];
  }

  Future<Map<String, dynamic>?> importMedia(String url, String filename) async {
    final prefs = await SharedPreferences.getInstance();
    final userUuid = prefs.getString('post_pulse_user_uuid');
    if (userUuid == null) return null;

    final token = await _ensureAccessToken();
    final response = await http.post(
      Uri.parse('$baseUrl/media/upload/import'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'X-Connect-User-Id': userUuid,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'url': url,
        'filenameHint': filename,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return jsonDecode(response.body);
    } else {
      print('Failed to trigger media import: ${response.body}');
      return null;
    }
  }

  Future<Map<String, dynamic>?> getImportStatus(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final userUuid = prefs.getString('post_pulse_user_uuid');
    if (userUuid == null) return null;

    final token = await _ensureAccessToken();
    final response = await http.get(
      Uri.parse('$baseUrl/media/upload/import/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'X-Connect-User-Id': userUuid,
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  Future<bool> schedulePost(Map<String, dynamic> payload) async {
    final prefs = await SharedPreferences.getInstance();
    final userUuid = prefs.getString('post_pulse_user_uuid');
    if (userUuid == null) return false;

    final token = await _ensureAccessToken();
    final response = await http.post(
      Uri.parse('$baseUrl/posts'),
      headers: {
        'Authorization': 'Bearer $token',
        'x-api-key': clientId,
        'X-Connect-User-Id': userUuid,
        'Content-Type': 'application/json',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return true;
    } else {
      print('Failed to schedule post: ${response.body}');
      return false;
    }
  }
}

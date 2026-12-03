import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_text.dart';

class ConnectionController extends ChangeNotifier {
  static final instance = ConnectionController();
  static const preferenceKey = 'direct_api_address';
  final http.Client _client;
  ConnectionController({http.Client? client})
    : _client = client ?? http.Client();
  String? address;
  bool busy = false;
  String? error;
  String get baseUrl => address == null
      ? const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'http://localhost:8000/api/v1',
        )
      : 'http://$address/api/v1';

  static String? validate(String? value) {
    final match = RegExp(
      r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3}):(\d{1,5})$',
    ).firstMatch((value ?? '').trim());
    if (match == null) return T.invalidServerAddress;
    for (var i = 1; i <= 4; i++) {
      if (int.parse(match.group(i)!) > 255) return T.invalidServerAddress;
    }
    final port = int.parse(match.group(5)!);
    return port >= 1 && port <= 65535 ? null : T.invalidServerAddress;
  }

  static String normalize(String value) {
    final parts = value.trim().split(':');
    return '${parts[0].split('.').map(int.parse).join('.')}:${int.parse(parts[1])}';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(preferenceKey);
    if (saved != null && validate(saved) == null) address = normalize(saved);
  }

  Future<bool> connect(String value) async {
    if (busy) return false;
    error = validate(value);
    if (error != null) {
      notifyListeners();
      return false;
    }
    final candidate = normalize(value);
    busy = true;
    error = null;
    notifyListeners();
    try {
      // Probe without a user token. Never persist an unverified endpoint.
      final response = await _client
          .get(Uri.parse('http://$candidate/api/v1/health'))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 ||
          jsonDecode(response.body) is! Map ||
          jsonDecode(response.body)['status'] != 'ok') {
        error = T.serverCheckFailed;
        return false;
      }
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(preferenceKey, candidate)) {
        error = T.serverSaveFailed;
        return false;
      }
      address = candidate;
      return true;
    } catch (_) {
      error = T.serverCheckFailed;
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _client.close();
    super.dispose();
  }
}

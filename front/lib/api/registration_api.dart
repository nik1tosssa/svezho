import 'dart:convert';
import 'package:http/http.dart' as http;
import '../l10n/app_text.dart';
import 'api_client.dart';
import '../controllers/connection_controller.dart';

class RegistrationApi {
  final String? _baseUrl;
  String get baseUrl => _baseUrl ?? ConnectionController.instance.baseUrl;
  final http.Client _client;
  RegistrationApi({String? baseUrl, http.Client? client})
    : _baseUrl = baseUrl,
      _client = client ?? http.Client();
  Future<http.Response> _request(
    String path, {
    Map<String, dynamic>? body,
    String? login,
  }) async {
    final uri = Uri.parse(
      '${baseUrl.replaceAll(RegExp(r'/$'), '')}/users/$path',
    ).replace(queryParameters: login == null ? null : {'login': login});
    try {
      final response = body == null
          ? await _client.get(uri).timeout(const Duration(seconds: 25))
          : await _client
                .post(
                  uri,
                  headers: {'Content-Type': 'application/json'},
                  body: jsonEncode(body),
                )
                .timeout(const Duration(seconds: 25));
      if (response.statusCode >= 400) {
        throw ApiException(switch (response.statusCode) {
          409 => T.loginTaken,
          422 => body == null ? T.usernameRules : T.authPasswordMinimum,
          503 => T.networkError,
          _ => T.registrationError,
        }, response.statusCode);
      }
      return response;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(T.networkError);
    }
  }

  Future<bool> available(String login) async =>
      jsonDecode(
            (await _request('login-availability', login: login)).body,
          )['available']
          as bool;
  Future<void> register(
    String login,
    String password,
    String confirmation,
  ) async {
    await _request(
      'register',
      body: {
        'login': login,
        'password': password,
        'password_confirm': confirmation,
      },
    );
  }

  void close() => _client.close();
}

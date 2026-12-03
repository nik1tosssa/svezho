import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../l10n/app_text.dart';
import '../controllers/connection_controller.dart';

class ApiException implements Exception {
  final String message;
  final int? status;
  const ApiException(this.message, [this.status]);
}

class ApiClient {
  final String? _baseUrl;
  String get baseUrl => _baseUrl ?? ConnectionController.instance.baseUrl;
  final String? Function() token;
  final http.Client _client;
  ApiClient({String? baseUrl, required this.token, http.Client? client})
    : _baseUrl = baseUrl,
      _client = client ?? http.Client();

  Future<dynamic> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final accessToken = token();
    if (accessToken == null) throw const ApiException(T.sessionExpired, 401);
    final uri = Uri.parse(
      '${baseUrl.replaceAll(RegExp(r'/$'), '')}$path',
    ).replace(queryParameters: query);
    final request = http.Request(method, uri)
      ..headers.addAll({
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/json',
      });
    if (body != null) request.body = jsonEncode(body);
    try {
      final response = await http.Response.fromStream(
        await _client.send(request),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode >= 400) {
        final message = switch (response.statusCode) {
          401 => T.sessionExpired,
          404 => T.notFound,
          409 => T.conflict,
          422 => T.invalidData,
          503 => T.networkError,
          _ => T.genericError,
        };
        throw ApiException(message, response.statusCode);
      }
      return response.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes));
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(T.networkError);
    }
  }

  void close() => _client.close();
}

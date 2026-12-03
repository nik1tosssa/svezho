import 'dart:async';
import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../api/registration_api.dart';
import '../l10n/app_text.dart';

class RegistrationController extends ChangeNotifier {
  final RegistrationApi api;
  RegistrationController(this.api);
  String login = '';
  String? error;
  bool? available;
  bool checking = false, busy = false, _disposed = false;
  Timer? _timer;
  int _revision = 0;
  static String? validateLogin(String? value) =>
      RegExp(
        r'^[a-zA-Z0-9][a-zA-Z0-9_.-]{2,31}$',
      ).hasMatch((value ?? '').trim())
      ? null
      : T.usernameRules;
  static String? confirmPassword(String? value, String password) =>
      value == null || value.isEmpty
      ? T.requiredError
      : value != password
      ? T.passwordsMismatch
      : null;

  void setLogin(String value) {
    login = value.trim().toLowerCase();
    available = null;
    error = null;
    _timer?.cancel();
    final revision = ++_revision;
    checking = validateLogin(login) == null;
    notifyListeners();
    if (checking) {
      _timer = Timer(
        const Duration(milliseconds: 400),
        () => _check(revision, login),
      );
    }
  }

  Future<void> _check(int revision, String value) async {
    try {
      final result = await api.available(value);
      if (!_disposed && revision == _revision) available = result;
    } catch (e) {
      if (!_disposed && revision == _revision) {
        error = e is ApiException ? e.message : T.networkError;
      }
    } finally {
      if (!_disposed && revision == _revision) {
        checking = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submit(String password, String confirmation) async {
    if (busy) return false;
    error = validateLogin(login) ?? confirmPassword(confirmation, password);
    if (password.isEmpty) error = T.requiredError;
    if (error != null) {
      notifyListeners();
      return false;
    }
    _timer?.cancel();
    ++_revision;
    busy = true;
    checking = false;
    error = null;
    notifyListeners();
    try {
      if (!await api.available(login)) {
        available = false;
        error = T.loginTaken;
        return false;
      }
      await api.register(login, password, confirmation);
      return true;
    } catch (e) {
      error = e is ApiException ? e.message : T.registrationError;
      return false;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    api.close();
    super.dispose();
  }
}

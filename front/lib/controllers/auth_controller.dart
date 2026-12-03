import 'dart:async';
import 'package:flutter/foundation.dart';
import '../api/auth_api.dart';
import '../l10n/app_text.dart';

class AuthController extends ChangeNotifier {
  final AuthApi api;
  late final StreamSubscription<dynamic> _subscription;
  bool busy = false;
  String? error;
  bool get signedIn => api.signedIn;
  AuthController(this.api) {
    _subscription = api.changes.listen(
      (_) => notifyListeners(),
      onError: (Object _) {
        error = T.networkError;
        notifyListeners();
      },
    );
  }
  Future<void> signIn(String email, String password) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await api.signIn(email, password);
    } catch (_) {
      error = T.loginError;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await api.signOut();
    } catch (_) {
      error = T.networkError;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

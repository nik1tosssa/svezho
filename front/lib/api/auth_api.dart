import 'package:supabase_flutter/supabase_flutter.dart';

class AuthApi {
  final SupabaseClient client;
  AuthApi(this.client);
  String? get accessToken => client.auth.currentSession?.accessToken;
  bool get signedIn => client.auth.currentSession != null;
  Stream<AuthState> get changes => client.auth.onAuthStateChange;
  Future<void> signIn(String email, String password) async =>
      await client.auth.signInWithPassword(
        email: email.contains('@')
            ? email.trim()
            : '${email.trim().toLowerCase()}@users.svezho.invalid',
        password: password,
      );
  Future<void> signOut() => client.auth.signOut(scope: SignOutScope.local);
}

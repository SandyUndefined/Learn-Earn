import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseClientProvider));
});

final authStateProvider = StreamProvider<AuthUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

class AuthUser {
  const AuthUser({required this.id, required this.email});

  final String id;
  final String? email;
}

class AuthRepository {
  AuthRepository(this._client);

  final SupabaseClient? _client;

  bool get isConfigured => _client != null;

  AuthUser? get currentUser {
    final user = _client?.auth.currentUser;
    if (user == null) {
      return null;
    }

    return AuthUser(id: user.id, email: user.email);
  }

  Stream<AuthUser?> authStateChanges() {
    final client = _client;

    if (client == null) {
      return Stream<AuthUser?>.value(null);
    }

    return client.auth.onAuthStateChange.map((event) {
      final user = event.session?.user;
      if (user == null) {
        return null;
      }

      return AuthUser(id: user.id, email: user.email);
    });
  }

  Future<AuthUser?> signIn({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      return null;
    }

    return AuthUser(id: user.id, email: user.email);
  }

  Future<AuthUser?> signUp({
    required String email,
    required String password,
    required String role,
  }) async {
    final client = _requireClient();
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {'role': role, 'age_band': role == 'child' ? 'under_13' : 'adult'},
    );

    final user = response.user;
    if (user == null) {
      return null;
    }

    return AuthUser(id: user.id, email: user.email);
  }

  Future<void> saveChildProfile({
    required String displayName,
    required String avatarKey,
  }) async {
    final client = _requireClient();
    final user = client.auth.currentUser;

    if (user == null) {
      throw const AuthException('Sign in before creating a child profile.');
    }

    await client.from('users').upsert({
      'id': user.id,
      'display_name': displayName,
      'avatar_key': avatarKey,
    });
  }

  Future<void> signOut() async {
    await _requireClient().auth.signOut();
  }

  SupabaseClient _requireClient() {
    final client = _client;

    if (client == null) {
      throw const AuthException(
        'Supabase is not configured. Start the app with SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
    }

    return client;
  }
}

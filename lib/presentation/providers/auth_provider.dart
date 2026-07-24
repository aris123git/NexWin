import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/env.dart';
import '../../data/datasources/demo_data.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthSession {
  const AuthSession({
    required this.status,
    this.profile,
  });

  final AuthStatus status;
  final UserProfile? profile;

  bool get isAuthenticated => status == AuthStatus.authenticated;
}

class AuthController extends StateNotifier<AuthSession> {
  AuthController(this._auth) : super(const AuthSession(status: AuthStatus.unknown)) {
    _init();
  }

  final AuthRepository _auth;
  StreamSubscription<AuthState>? _sub;

  Future<void> _init() async {
    if (Env.demoMode) {
      state = AuthSession(
        status: DemoData.sessionActive
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated,
        profile: DemoData.sessionActive ? DemoData.user : null,
      );
      return;
    }

    _sub = _auth.authStateChanges.listen((event) async {
      if (event.session != null) {
        final profile = await _auth.ensureProfile();
        state = AuthSession(
          status: AuthStatus.authenticated,
          profile: profile,
        );
      } else {
        state = const AuthSession(status: AuthStatus.unauthenticated);
      }
    });

    if (_auth.isSignedIn) {
      try {
        final profile = await _auth.ensureProfile();
        state = AuthSession(
          status: AuthStatus.authenticated,
          profile: profile,
        );
      } catch (e, st) {
        debugPrint('Auth restore failed: $e\n$st');
        state = const AuthSession(status: AuthStatus.unauthenticated);
      }
    } else {
      state = const AuthSession(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> markAuthenticated(UserProfile profile) async {
    if (Env.demoMode) DemoData.sessionActive = true;
    state = AuthSession(status: AuthStatus.authenticated, profile: profile);
  }

  Future<void> refreshProfile() async {
    final profile = await _auth.currentProfile();
    if (profile != null) {
      state = AuthSession(status: AuthStatus.authenticated, profile: profile);
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const AuthSession(status: AuthStatus.unauthenticated);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthSession>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

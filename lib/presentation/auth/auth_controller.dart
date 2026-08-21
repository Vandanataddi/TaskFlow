import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/session.dart';
import 'package:flutter_application/domain/repositories/auth_repository.dart';
import 'package:flutter_application/presentation/auth/auth_state.dart';

/// Owns the authenticated session end-to-end: session restore on launch,
/// login/register, silent token refresh, and logout. Screens only ever
/// read [AuthState] and call these methods — no widget talks to
/// [AuthRepository] directly.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository) : super(const AuthInitial()) {
    _restoreSession();
  }

  final AuthRepository _repository;
  Timer? _expiryWatcher;

  List<Organization> availableOrganizations() => _repository.availableOrganizations();

  Future<void> _restoreSession() async {
    state = const AuthCheckingSession();
    final session = await _repository.restoreSession();
    if (session == null) {
      state = const AuthUnauthenticated();
      return;
    }
    if (session.isAccessTokenExpired) {
      await _refresh(session);
      return;
    }
    state = AuthAuthenticated(session);
    _startExpiryWatcher();
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    final result = await _repository.login(email: email, password: password);
    result.when(
      ok: (session) {
        state = AuthAuthenticated(session);
        _startExpiryWatcher();
      },
      err: (failure) => state = AuthUnauthenticated(failure.message),
    );
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String orgId,
  }) async {
    state = const AuthLoading();
    final result = await _repository.register(name: name, email: email, password: password, orgId: orgId);
    final session = await _repository.restoreSession();
    if (result.isOk && session != null) {
      state = AuthAuthenticated(session);
      _startExpiryWatcher();
      return true;
    }
    state = AuthUnauthenticated(result.failureOrNull?.message);
    return false;
  }

  Future<void> logout() async {
    _expiryWatcher?.cancel();
    await _repository.logout();
    state = const AuthUnauthenticated();
  }

  /// Called by the periodic watcher, and can also be triggered manually
  /// (e.g. from Settings) to demonstrate the refresh flow on demand.
  Future<void> refreshIfNeeded() async {
    final current = state;
    if (current is! AuthAuthenticated) return;
    if (!current.session.isAccessTokenExpired) return;
    await _refresh(current.session);
  }

  Future<void> _refresh(Session expired) async {
    final result = await _repository.refreshSession(expired);
    result.when(
      ok: (session) {
        state = AuthAuthenticated(session);
        _startExpiryWatcher();
      },
      err: (failure) {
        _expiryWatcher?.cancel();
        state = AuthUnauthenticated(failure.message);
      },
    );
  }

  void _startExpiryWatcher() {
    _expiryWatcher?.cancel();
    _expiryWatcher = Timer.periodic(const Duration(seconds: 15), (_) => refreshIfNeeded());
  }

  Future<void> debugExpireAccessTokenNow() async {
    await _repository.debugExpireAccessToken();
    await refreshIfNeeded();
  }

  @override
  void dispose() {
    _expiryWatcher?.cancel();
    super.dispose();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/session.dart';

abstract class AuthRepository {
  /// Organizations available to pick from on the register screen. Local
  /// data only, so this is synchronous.
  List<Organization> availableOrganizations();

  Future<Result<Session>> login({required String email, required String password});

  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required String orgId,
  });

  /// Reads any persisted session from secure storage without hitting the
  /// mock "network" — used by the splash screen.
  Future<Session?> restoreSession();

  /// Simulates a refresh-token exchange, returning a new access token.
  Future<Result<Session>> refreshSession(Session expired);

  Future<void> logout();

  /// Debug-only helper (surfaced in Settings) that forces the persisted
  /// access token to look expired, so the mock refresh flow can be
  /// demonstrated without waiting 15 real minutes.
  Future<void> debugExpireAccessToken();
}

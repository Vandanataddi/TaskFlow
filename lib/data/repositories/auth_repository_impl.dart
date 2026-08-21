import 'dart:convert';

import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/storage/secure_storage_service.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/mappers/entity_mappers.dart';
import 'package:flutter_application/data/models/auth_models.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/session.dart';
import 'package:flutter_application/domain/repositories/auth_repository.dart';

/// Persists the mock access/refresh token pair alongside the org/role
/// needed to reconstruct a [Session] on app restart. Never persists a
/// password, and never logs a token.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({required this.dataSource, required this.secureStorage});

  final MockDataSource dataSource;
  final SecureStorageService secureStorage;

  static const _sessionKey = 'taskflow.session.v1';

  @override
  List<Organization> availableOrganizations() =>
      dataSource.getOrganizations().map((e) => e.toEntity()).toList();

  @override
  Future<Result<Session>> login({required String email, required String password}) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateAuthNetwork();

      final credential = dataSource.getTestCredentials().where(
            (c) => c.email.toLowerCase() == email.trim().toLowerCase() && c.password == password,
          );
      if (credential.isEmpty) {
        return const Err(AuthenticationFailure('Invalid email or password.'));
      }
      final matched = credential.first;

      final user = dataSource.getUsers().where((u) => u.email.toLowerCase() == matched.email.toLowerCase());
      if (user.isEmpty) {
        return const Err(AuthenticationFailure('Account not found.'));
      }

      final session = await _issueSession(userId: user.first.id, orgId: matched.orgId, role: matched.role);
      return Ok(session);
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on ValidationException catch (e) {
      return Err(ValidationFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required String orgId,
  }) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateAuthNetwork();

      final alreadyExists = dataSource.getUsers().any((u) => u.email.toLowerCase() == email.toLowerCase());
      if (alreadyExists) {
        return const Err(ValidationFailure('An account with that email already exists.'));
      }

      final user = dataSource.registerUser(name: name, email: email, orgId: orgId);
      await _issueSession(userId: user.id, orgId: orgId, role: OrgRole.member);
      return Ok(user.toEntity());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on ValidationException catch (e) {
      return Err(ValidationFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  Future<Session> _issueSession({required String userId, required String orgId, required OrgRole role}) async {
    final template = dataSource.getLoginResponseTemplate();
    final now = DateTime.now();
    final tokens = SessionTokens(
      userId: userId,
      accessToken: template.accessToken,
      refreshToken: template.refreshToken,
      accessTokenExpiresAt: now.add(Duration(seconds: template.accessTokenExpiresInSeconds)),
      refreshTokenExpiresAt: now.add(Duration(seconds: template.refreshTokenExpiresInSeconds)),
    );
    await _persist(tokens: tokens, orgId: orgId, role: role);
    return Session(
      userId: tokens.userId,
      orgId: orgId,
      role: role,
      accessToken: tokens.accessToken,
      accessTokenExpiresAt: tokens.accessTokenExpiresAt,
    );
  }

  Future<void> _persist({required SessionTokens tokens, required String orgId, required OrgRole role}) async {
    final envelope = {
      'tokens': tokens.toJson(),
      'org_id': orgId,
      'role': orgRoleToString(role),
    };
    await secureStorage.write(_sessionKey, jsonEncode(envelope));
  }

  @override
  Future<Session?> restoreSession() async {
    final raw = await secureStorage.read(_sessionKey);
    if (raw == null) return null;
    try {
      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      final tokens = SessionTokens.fromJson(envelope['tokens'] as Map<String, dynamic>);
      if (tokens.isRefreshTokenExpired) {
        await logout();
        return null;
      }
      return Session(
        userId: tokens.userId,
        orgId: envelope['org_id'] as String,
        role: orgRoleFromString(envelope['role'] as String),
        accessToken: tokens.accessToken,
        accessTokenExpiresAt: tokens.accessTokenExpiresAt,
      );
    } catch (_) {
      await logout();
      return null;
    }
  }

  @override
  Future<Result<Session>> refreshSession(Session expired) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateAuthNetwork();

      final raw = await secureStorage.read(_sessionKey);
      if (raw == null) return const Err(AuthenticationFailure('Session no longer exists.'));
      final envelope = jsonDecode(raw) as Map<String, dynamic>;
      final currentTokens = SessionTokens.fromJson(envelope['tokens'] as Map<String, dynamic>);

      if (currentTokens.isRefreshTokenExpired) {
        await logout();
        return const Err(AuthenticationFailure('Session expired. Please log in again.'));
      }

      final template = dataSource.getLoginResponseTemplate();
      final refreshed = currentTokens.copyWith(
        accessToken: '${template.accessToken}.refreshed.${DateTime.now().microsecondsSinceEpoch}',
        accessTokenExpiresAt: DateTime.now().add(Duration(seconds: template.accessTokenExpiresInSeconds)),
      );
      final newEnvelope = {
        'tokens': refreshed.toJson(),
        'org_id': envelope['org_id'],
        'role': envelope['role'],
      };
      await secureStorage.write(_sessionKey, jsonEncode(newEnvelope));

      return Ok(Session(
        userId: refreshed.userId,
        orgId: envelope['org_id'] as String,
        role: orgRoleFromString(envelope['role'] as String),
        accessToken: refreshed.accessToken,
        accessTokenExpiresAt: refreshed.accessTokenExpiresAt,
      ));
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<void> logout() => secureStorage.delete(_sessionKey);

  @override
  Future<void> debugExpireAccessToken() async {
    final raw = await secureStorage.read(_sessionKey);
    if (raw == null) return;
    final envelope = jsonDecode(raw) as Map<String, dynamic>;
    final tokens = SessionTokens.fromJson(envelope['tokens'] as Map<String, dynamic>);
    final expired = tokens.copyWith(accessTokenExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)));
    final newEnvelope = {
      'tokens': expired.toJson(),
      'org_id': envelope['org_id'],
      'role': envelope['role'],
    };
    await secureStorage.write(_sessionKey, jsonEncode(newEnvelope));
  }
}

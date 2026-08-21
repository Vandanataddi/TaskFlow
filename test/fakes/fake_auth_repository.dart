import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/session.dart';
import 'package:flutter_application/domain/repositories/auth_repository.dart';

/// A deterministic in-memory [AuthRepository] used by widget/integration
/// tests so they don't depend on secure-storage plugins or asset loading.
class FakeAuthRepository implements AuthRepository {
  Session? _session;
  bool failNextLogin = false;

  static final _org = Organization(id: 'org_test', name: 'Test Org', createdAt: DateTime(2026, 1, 1));

  @override
  List<Organization> availableOrganizations() => [_org];

  @override
  Future<Result<Session>> login({required String email, required String password}) async {
    if (failNextLogin || password != 'Password123!') {
      return const Err(AuthenticationFailure('Invalid email or password.'));
    }
    _session = Session(
      userId: 'user_test',
      orgId: _org.id,
      role: OrgRole.orgAdmin,
      accessToken: 'fake.access.token',
      accessTokenExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
    return Ok(_session!);
  }

  @override
  Future<Result<AppUser>> register({
    required String name,
    required String email,
    required String password,
    required String orgId,
  }) async {
    _session = Session(
      userId: 'user_new',
      orgId: orgId,
      role: OrgRole.member,
      accessToken: 'fake.access.token',
      accessTokenExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
    return Ok(AppUser(id: 'user_new', name: name, email: email, avatarUrl: ''));
  }

  @override
  Future<Session?> restoreSession() async => _session;

  @override
  Future<Result<Session>> refreshSession(Session expired) async {
    _session = Session(
      userId: expired.userId,
      orgId: expired.orgId,
      role: expired.role,
      accessToken: 'fake.access.token.refreshed',
      accessTokenExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
    return Ok(_session!);
  }

  @override
  Future<void> logout() async => _session = null;

  @override
  Future<void> debugExpireAccessToken() async {
    final current = _session;
    if (current == null) return;
    _session = Session(
      userId: current.userId,
      orgId: current.orgId,
      role: current.role,
      accessToken: current.accessToken,
      accessTokenExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
    );
  }
}

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/core/storage/secure_storage_service.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/repositories/auth_repository_impl.dart';
import 'package:flutter_application/domain/entities/enums.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocalDataSource dataSource;
  late InMemorySecureStorageService storage;
  late AuthRepositoryImpl repository;

  setUp(() {
    NetworkSimulator.instance.isOffline = false;
    NetworkSimulator.instance.errorMode = SimulatedErrorMode.none;
    dataSource = MockLocalDataSource();
    storage = InMemorySecureStorageService();
    repository = AuthRepositoryImpl(dataSource: dataSource, secureStorage: storage);
  });

  test('login with valid mock credentials succeeds and persists the session', () async {
    final result = await repository.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!');

    expect(result.isOk, isTrue);
    final session = result.dataOrNull!;
    expect(session.orgId, 'org_a1b2c3');
    expect(session.role, OrgRole.orgAdmin);
    expect(session.isAccessTokenExpired, isFalse);

    final restored = await repository.restoreSession();
    expect(restored, isNotNull);
    expect(restored!.userId, session.userId);
  });

  test('login with an invalid password fails without creating a session', () async {
    final result = await repository.login(email: 'ava.admin@nimbusdigital.test', password: 'wrong-password');

    expect(result.isOk, isFalse);
    expect(await repository.restoreSession(), isNull);
  });

  test('login with an unknown email fails', () async {
    final result = await repository.login(email: 'nobody@nowhere.test', password: 'Password123!');
    expect(result.isOk, isFalse);
  });

  test('register creates a new member-role session for the chosen org', () async {
    final result = await repository.register(
      name: 'New Person',
      email: 'new.person@nimbusdigital.test',
      password: 'Password123!',
      orgId: 'org_a1b2c3',
    );

    expect(result.isOk, isTrue);
    final restored = await repository.restoreSession();
    expect(restored, isNotNull);
    expect(restored!.orgId, 'org_a1b2c3');
    expect(restored.role, OrgRole.member);
  });

  test('registering an email that already exists fails validation', () async {
    final result = await repository.register(
      name: 'Duplicate',
      email: 'ava.admin@nimbusdigital.test',
      password: 'Password123!',
      orgId: 'org_a1b2c3',
    );
    expect(result.isOk, isFalse);
  });

  test('debug-expiring the access token triggers a working refresh flow', () async {
    final loginResult = await repository.login(email: 'marcus.member@nimbusdigital.test', password: 'Password123!');
    final original = loginResult.dataOrNull!;

    await repository.debugExpireAccessToken();
    final expired = await repository.restoreSession();
    expect(expired!.isAccessTokenExpired, isTrue);

    final refreshResult = await repository.refreshSession(expired);
    expect(refreshResult.isOk, isTrue);
    final refreshed = refreshResult.dataOrNull!;
    expect(refreshed.isAccessTokenExpired, isFalse);
    expect(refreshed.accessToken, isNot(original.accessToken));
    expect(refreshed.userId, original.userId);
  });

  test('logout clears the persisted session', () async {
    await repository.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!');
    await repository.logout();
    expect(await repository.restoreSession(), isNull);
  });
}

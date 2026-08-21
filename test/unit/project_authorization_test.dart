import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/core/storage/local_cache_service.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/repositories/project_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Covers the assignment's explicit requirement: "the UI should not rely
/// solely on hiding buttons — a non-admin attempting an admin action ...
/// should still be blocked in the business-logic layer." These tests call
/// the repository directly, bypassing any UI, exactly like a hostile
/// deep link would.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocalDataSource dataSource;
  late ProjectRepositoryImpl repository;

  setUp(() async {
    NetworkSimulator.instance.isOffline = false;
    NetworkSimulator.instance.errorMode = SimulatedErrorMode.none;
    SharedPreferences.setMockInitialValues({});
    dataSource = MockLocalDataSource();
    final cache = LocalCacheService(await SharedPreferences.getInstance());
    repository = ProjectRepositoryImpl(dataSource: dataSource, cache: cache);
  });

  test('an org_admin can delete a project in their org', () async {
    final result = await repository.deleteProject(projectId: 'proj_1001', requestingUserId: 'user_001');
    expect(result.isOk, isTrue);
    expect(await repository.getProjectById('proj_1001').then((r) => r.isOk), isFalse);
  });

  test('a member is rejected by the repository even without going through the UI', () async {
    final result = await repository.deleteProject(projectId: 'proj_1001', requestingUserId: 'user_002');
    expect(result.isOk, isFalse);
    expect(result.failureOrNull, isA<UnauthorizedFailure>());
  });

  test('an admin from a different org cannot delete a project they do not own', () async {
    // user_004 is org_admin, but for org_d4e5f6, not org_a1b2c3.
    final result = await repository.deleteProject(projectId: 'proj_1001', requestingUserId: 'user_004');
    expect(result.isOk, isFalse);
    expect(result.failureOrNull, isA<UnauthorizedFailure>());
  });
}

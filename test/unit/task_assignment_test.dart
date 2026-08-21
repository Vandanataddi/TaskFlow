import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/core/storage/local_cache_service.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/repositories/task_repository_impl.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Covers: "Prevent assigning a user who does not belong to the current
/// org (validate this in the business-logic layer, not just by filtering
/// the picker list)."
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockLocalDataSource dataSource;
  late TaskRepositoryImpl repository;

  setUp(() async {
    NetworkSimulator.instance.isOffline = false;
    NetworkSimulator.instance.errorMode = SimulatedErrorMode.none;
    SharedPreferences.setMockInitialValues({});
    dataSource = MockLocalDataSource();
    final cache = LocalCacheService(await SharedPreferences.getInstance());
    repository = TaskRepositoryImpl(dataSource: dataSource, cache: cache);
  });

  test('assigning a user who belongs to the org succeeds', () async {
    // task_2001 is in proj_1001, org_a1b2c3. user_003 is a member of org_a1b2c3.
    final result = await repository.assignUser(
      taskId: 'task_2001',
      userId: 'user_003',
      requestingOrgId: 'org_a1b2c3',
    );
    expect(result.isOk, isTrue);
    expect(result.dataOrNull!.assigneeId, 'user_003');
  });

  test('assigning a user from a different org is rejected by the repository', () async {
    // user_005 belongs to org_d4e5f6, not org_a1b2c3.
    final result = await repository.assignUser(
      taskId: 'task_2001',
      userId: 'user_005',
      requestingOrgId: 'org_a1b2c3',
    );
    expect(result.isOk, isFalse);
    expect(result.failureOrNull, isA<ValidationFailure>());

    final task = await repository.getTaskById('task_2001');
    expect(task.dataOrNull!.assigneeId, isNot('user_005'));
  });

  test('unassigning clears the assignee', () async {
    await repository.assignUser(taskId: 'task_2005', userId: 'user_002', requestingOrgId: 'org_a1b2c3');
    final result = await repository.unassignUser('task_2005');
    expect(result.isOk, isTrue);
    expect(result.dataOrNull!.assigneeId, isNull);
  });
}

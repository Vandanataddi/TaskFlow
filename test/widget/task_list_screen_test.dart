import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/presentation/tasks/task_list_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_task_repository.dart';
import '../fakes/fake_user_repository.dart';

Task _task(String id, {TaskStatus status = TaskStatus.todo}) => Task(
      id: id,
      projectId: 'proj_1',
      title: 'Task $id',
      description: '',
      status: status,
      priority: TaskPriority.medium,
      assigneeId: null,
      dueDate: DateTime(2026, 3, 1),
      createdAt: DateTime(2026, 1, 1),
    );

Future<FakeAuthRepository> _loggedInAuthRepo() async {
  final repo = FakeAuthRepository();
  await repo.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!');
  return repo;
}

Widget _wrap(FakeAuthRepository authRepo, FakeTaskRepository taskRepo) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(authRepo),
      taskRepositoryProvider.overrideWithValue(taskRepo),
      userRepositoryProvider.overrideWithValue(FakeUserRepository()),
    ],
    child: const MaterialApp(home: TaskListScreen(projectId: 'proj_1')),
  );
}

void main() {
  testWidgets('shows a loading indicator while tasks are being fetched', (tester) async {
    final authRepo = await _loggedInAuthRepo();
    final taskRepo = FakeTaskRepository(seedTasks: [_task('t1')]);

    await tester.pumpWidget(_wrap(authRepo, taskRepo));
    // Deliberately don't settle: the fake resolves after a short artificial
    // delay, so the very first frame should show the loading state.
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Let the fake's delayed future resolve so the test doesn't leave a
    // pending timer behind.
    await tester.pumpAndSettle();
  });

  testWidgets('renders the task list on success', (tester) async {
    final authRepo = await _loggedInAuthRepo();
    final taskRepo = FakeTaskRepository(seedTasks: [_task('t1'), _task('t2', status: TaskStatus.done)]);

    await tester.pumpWidget(_wrap(authRepo, taskRepo));
    await tester.pumpAndSettle();

    expect(find.text('Task t1'), findsOneWidget);
    expect(find.text('Task t2'), findsOneWidget);
  });

  testWidgets('shows an empty state when the project has no tasks', (tester) async {
    final authRepo = await _loggedInAuthRepo();
    final taskRepo = FakeTaskRepository(seedTasks: const []);

    await tester.pumpWidget(_wrap(authRepo, taskRepo));
    await tester.pumpAndSettle();

    expect(find.text('No tasks yet. Tap + to create one.'), findsOneWidget);
  });

  testWidgets('shows an error state with a retry button on failure', (tester) async {
    final authRepo = await _loggedInAuthRepo();
    final taskRepo = FakeTaskRepository(seedTasks: [_task('t1')])
      ..nextListFailure = const NetworkTimeoutFailure('Simulated network timeout.');

    await tester.pumpWidget(_wrap(authRepo, taskRepo));
    await tester.pumpAndSettle();

    expect(find.text('Simulated network timeout.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Task t1'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/presentation/tasks/task_detail_screen.dart';

import '../fakes/fake_auth_repository.dart';
import '../fakes/fake_task_repository.dart';
import '../fakes/fake_user_repository.dart';

void main() {
  testWidgets('tapping a status chip updates the task status', (tester) async {
    final authRepo = FakeAuthRepository();
    await authRepo.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!');

    final task = Task(
      id: 'task_x',
      projectId: 'proj_1',
      title: 'Ship the release',
      description: 'Final checks before go-live.',
      status: TaskStatus.todo,
      priority: TaskPriority.high,
      assigneeId: null,
      dueDate: DateTime(2026, 4, 1),
      createdAt: DateTime(2026, 1, 1),
    );
    final taskRepo = FakeTaskRepository(seedTasks: [task]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          taskRepositoryProvider.overrideWithValue(taskRepo),
          userRepositoryProvider.overrideWithValue(FakeUserRepository()),
        ],
        child: const MaterialApp(home: TaskDetailScreen(taskId: 'task_x', projectId: 'proj_1')),
      ),
    );
    await tester.pumpAndSettle();

    // The "To do" chip should start selected; "Done" should not be.
    final doneChipFinder = find.widgetWithText(ChoiceChip, 'done');
    expect(doneChipFinder, findsOneWidget);

    await tester.tap(doneChipFinder);
    await tester.pumpAndSettle();

    expect(taskRepo.tasks.first.status, TaskStatus.done);

    final updatedDoneChip = tester.widget<ChoiceChip>(doneChipFinder);
    expect(updatedDoneChip.selected, isTrue);
  });
}

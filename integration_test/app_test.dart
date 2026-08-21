// Integration tests covering the assignment's required flows: login,
// project listing, task listing, create/update task, and task assignment.
//
// These run against fake repositories (see test/fakes) instead of the real
// mock-JSON data source, so they're fast, deterministic, and independent
// of execution order or platform plugins — per the assignment's testing
// requirements.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:flutter_application/app.dart';
import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/entities/task.dart';

import '../test/fakes/fake_auth_repository.dart';
import '../test/fakes/fake_notification_repository.dart';
import '../test/fakes/fake_project_repository.dart';
import '../test/fakes/fake_task_repository.dart';
import '../test/fakes/fake_user_repository.dart';

const _orgId = 'org_test';
const _projectId = 'proj_1';

Project _seedProject() => Project(
      id: _projectId,
      orgId: _orgId,
      name: 'Website Relaunch',
      description: 'Redesign the marketing site.',
      taskCount: 1,
      status: 'active',
      createdAt: DateTime(2026, 1, 1),
    );

Task _seedTask() => Task(
      id: 'task_1',
      projectId: _projectId,
      title: 'Fix broken contact form',
      description: 'Form submissions fail on Safari.',
      status: TaskStatus.todo,
      priority: TaskPriority.high,
      assigneeId: null,
      dueDate: DateTime(2026, 3, 1),
      createdAt: DateTime(2026, 1, 1),
    );

OrgMemberUser _seedMember() => OrgMemberUser(
      user: const AppUser(id: 'user_teammate', name: 'Jamie Rivera', email: 'jamie@test.dev', avatarUrl: ''),
      role: OrgRole.member,
    );

class _Harness {
  _Harness({required this.authRepo, required this.projectRepo, required this.taskRepo, required this.userRepo});

  final FakeAuthRepository authRepo;
  final FakeProjectRepository projectRepo;
  final FakeTaskRepository taskRepo;
  final FakeUserRepository userRepo;

  Widget build() => ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          projectRepositoryProvider.overrideWithValue(projectRepo),
          taskRepositoryProvider.overrideWithValue(taskRepo),
          userRepositoryProvider.overrideWithValue(userRepo),
          notificationRepositoryProvider.overrideWithValue(FakeNotificationRepository()),
        ],
        child: const TaskFlowApp(),
      );
}

_Harness _harness({List<Task>? tasks}) {
  final authRepo = FakeAuthRepository();
  final harness = _Harness(
    authRepo: authRepo,
    projectRepo: FakeProjectRepository(seedProjects: [_seedProject()]),
    taskRepo: FakeTaskRepository(seedTasks: tasks ?? [_seedTask()]),
    userRepo: FakeUserRepository(members: [_seedMember()]),
  );
  return harness;
}

Future<void> _login(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('login_email_field')), 'ava.admin@nimbusdigital.test');
  await tester.enterText(find.byKey(const Key('login_password_field')), 'Password123!');
  await tester.tap(find.byKey(const Key('login_submit_button')));
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login flow: valid mock credentials sign the user in', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);

    await _login(tester);

    expect(find.widgetWithText(AppBar, 'Dashboard'), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsNothing);
  });

  testWidgets('login flow: invalid credentials show an error and stay on the login screen', (tester) async {
    final harness = _harness()..authRepo.failNextLogin = true;
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();

    await _login(tester);

    expect(find.text('Invalid email or password.'), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
  });

  testWidgets('project listing: shows seeded projects for the current org', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await _login(tester);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();

    expect(find.text('Website Relaunch'), findsOneWidget);
  });

  testWidgets('task listing: shows seeded tasks for a project', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await _login(tester);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('View all'));
    await tester.pumpAndSettle();

    expect(find.text('Fix broken contact form'), findsOneWidget);
  });

  testWidgets('create task: a new task appears in the list after saving', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await _login(tester);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('View all'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_task_fab')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task_title_field')), 'Write release notes');
    await tester.tap(find.byKey(const Key('task_form_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Write release notes'), findsOneWidget);
    expect(harness.taskRepo.tasks.any((t) => t.title == 'Write release notes'), isTrue);
  });

  testWidgets('update task: editing a task persists the new title', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await _login(tester);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('View all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix broken contact form'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('task_title_field')), 'Fix contact form (Safari + Firefox)');
    await tester.tap(find.byKey(const Key('task_form_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Fix contact form (Safari + Firefox)'), findsOneWidget);
  });

  testWidgets('task assignment: assigning an org member updates the assignee', (tester) async {
    final harness = _harness();
    await tester.pumpWidget(harness.build());
    await tester.pumpAndSettle();
    await _login(tester);

    await tester.tap(find.text('Projects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('View all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fix broken contact form'));
    await tester.pumpAndSettle();

    expect(find.text('Unassigned'), findsOneWidget);

    await tester.tap(find.text('Unassigned'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Jamie Rivera'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Jamie Rivera'), findsOneWidget);
    expect(harness.taskRepo.lastAssignedUserId, 'user_teammate');
  });
}

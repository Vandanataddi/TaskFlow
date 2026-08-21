import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:uuid/uuid.dart';

import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/data/models/auth_models.dart';
import 'package:flutter_application/data/models/comment_model.dart';
import 'package:flutter_application/data/models/notification_model.dart';
import 'package:flutter_application/data/models/org_member_model.dart';
import 'package:flutter_application/data/models/organization_model.dart';
import 'package:flutter_application/data/models/project_model.dart';
import 'package:flutter_application/data/models/task_model.dart';
import 'package:flutter_application/data/models/user_model.dart';

/// Reads/writes the bundled mock JSON asset and holds it as in-memory
/// mutable state for the lifetime of the app process. This is the *only*
/// class that knows the data lives in a JSON asset — everything above it
/// (repositories) talks to this through a plain method-call interface that
/// would look identical for a real HTTP client.
abstract class MockDataSource {
  Future<void> ensureLoaded();

  /// Applies artificial delay + offline/error simulation, then throws if
  /// the simulator is configured to fail. Call before every read/write.
  Future<void> simulateNetwork();

  /// Same as [simulateNetwork] but ignores the offline toggle.
  Future<void> simulateAuthNetwork();

  List<OrganizationModel> getOrganizations();
  List<UserModel> getUsers();
  List<OrgMemberModel> getOrgMembers();

  List<ProjectModel> getProjects(String orgId);
  ProjectModel getProjectById(String id);
  ProjectModel createProject(ProjectModel project);
  ProjectModel updateProject(ProjectModel project);
  void deleteProject(String id);

  List<TaskModel> getTasksByProject(String projectId);
  TaskModel getTaskById(String id);
  TaskModel createTask(TaskModel task);
  TaskModel updateTask(TaskModel task);
  void deleteTask(String id);

  List<CommentModel> getCommentsForTask(String taskId);

  List<NotificationModel> getNotificationsForUser(String userId);
  NotificationModel markNotificationRead(String id);

  List<TestCredentialModel> getTestCredentials();
  MockLoginResponseTemplate getLoginResponseTemplate();
  UserModel registerUser({required String name, required String email, required String orgId});
}

class MockLocalDataSource implements MockDataSource {
  MockLocalDataSource({this.assetPath = 'assets/mock_data/TaskFlow-MockData.json'});

  final String assetPath;
  final _uuid = const Uuid();
  final NetworkSimulator _net = NetworkSimulator.instance;

  bool _loaded = false;
  late List<OrganizationModel> _organizations;
  late List<UserModel> _users;
  late List<OrgMemberModel> _orgMembers;
  late List<ProjectModel> _projects;
  late List<TaskModel> _tasks;
  late List<CommentModel> _comments;
  late List<NotificationModel> _notifications;
  late List<TestCredentialModel> _testCredentials;
  late MockLoginResponseTemplate _loginTemplate;

  @override
  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString(assetPath);
    final Map<String, dynamic> json = jsonDecode(raw) as Map<String, dynamic>;

    _organizations = (json['organizations'] as List)
        .map((e) => OrganizationModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _users = (json['users'] as List).map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
    _orgMembers =
        (json['org_members'] as List).map((e) => OrgMemberModel.fromJson(e as Map<String, dynamic>)).toList();
    _projects =
        (json['projects'] as List).map((e) => ProjectModel.fromJson(e as Map<String, dynamic>)).toList();
    _tasks = (json['tasks'] as List).map((e) => TaskModel.fromJson(e as Map<String, dynamic>)).toList();
    _comments =
        (json['comments'] as List).map((e) => CommentModel.fromJson(e as Map<String, dynamic>)).toList();
    _notifications = (json['notifications'] as List)
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final authMock = json['auth_mock'] as Map<String, dynamic>;
    _testCredentials = (authMock['test_credentials'] as List)
        .map((e) => TestCredentialModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _loginTemplate =
        MockLoginResponseTemplate.fromJson(authMock['mock_login_response'] as Map<String, dynamic>);

    _loaded = true;
  }

  Future<void> _simulateCall() async {
    _net.throwIfOffline();
    await _net.simulateDelay();
    _net.maybeThrowSimulatedError();
  }

  /// Auth calls ignore the offline toggle (a real login screen would be
  /// the one place still reachable without connectivity) but still honour
  /// artificial delay and forced-error simulation.
  Future<void> _simulateAuthCall() async {
    await _net.simulateDelay();
    _net.maybeThrowSimulatedError();
  }

  @override
  List<OrganizationModel> getOrganizations() => List.unmodifiable(_organizations);

  @override
  List<UserModel> getUsers() => List.unmodifiable(_users);

  @override
  List<OrgMemberModel> getOrgMembers() => List.unmodifiable(_orgMembers);

  @override
  List<ProjectModel> getProjects(String orgId) =>
      _projects.where((p) => p.orgId == orgId).toList(growable: false);

  @override
  ProjectModel getProjectById(String id) =>
      _projects.firstWhere((p) => p.id == id, orElse: () => throw const NotFoundException('Project not found.'));

  @override
  ProjectModel createProject(ProjectModel project) {
    final created = ProjectModel(
      id: 'proj_${_uuid.v4().substring(0, 8)}',
      orgId: project.orgId,
      name: project.name,
      description: project.description,
      taskCount: 0,
      status: project.status,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    _projects.add(created);
    return created;
  }

  @override
  ProjectModel updateProject(ProjectModel project) {
    final index = _projects.indexWhere((p) => p.id == project.id);
    if (index == -1) throw const NotFoundException('Project not found.');
    _projects[index] = project;
    return project;
  }

  @override
  void deleteProject(String id) {
    final existed = _projects.any((p) => p.id == id);
    if (!existed) throw const NotFoundException('Project not found.');
    _projects.removeWhere((p) => p.id == id);
    _tasks.removeWhere((t) => t.projectId == id);
  }

  @override
  List<TaskModel> getTasksByProject(String projectId) =>
      _tasks.where((t) => t.projectId == projectId).toList(growable: false);

  @override
  TaskModel getTaskById(String id) =>
      _tasks.firstWhere((t) => t.id == id, orElse: () => throw const NotFoundException('Task not found.'));

  @override
  TaskModel createTask(TaskModel task) {
    final created = TaskModel(
      id: 'task_${_uuid.v4().substring(0, 8)}',
      projectId: task.projectId,
      title: task.title,
      description: task.description,
      status: task.status,
      priority: task.priority,
      assigneeId: task.assigneeId,
      dueDate: task.dueDate,
      createdAt: DateTime.now().toUtc().toIso8601String(),
    );
    _tasks.add(created);
    _bumpProjectTaskCount(task.projectId, 1);
    return created;
  }

  @override
  TaskModel updateTask(TaskModel task) {
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) throw const NotFoundException('Task not found.');
    _tasks[index] = task;
    return task;
  }

  @override
  void deleteTask(String id) {
    final existing = _tasks.firstWhere(
      (t) => t.id == id,
      orElse: () => throw const NotFoundException('Task not found.'),
    );
    _tasks.removeWhere((t) => t.id == id);
    _bumpProjectTaskCount(existing.projectId, -1);
  }

  void _bumpProjectTaskCount(String projectId, int delta) {
    final index = _projects.indexWhere((p) => p.id == projectId);
    if (index == -1) return;
    final p = _projects[index];
    _projects[index] = p.copyWith(taskCount: (p.taskCount + delta).clamp(0, 1 << 30));
  }

  @override
  List<CommentModel> getCommentsForTask(String taskId) =>
      _comments.where((c) => c.taskId == taskId).toList(growable: false);

  @override
  List<NotificationModel> getNotificationsForUser(String userId) =>
      _notifications.where((n) => n.userId == userId).toList(growable: false);

  @override
  NotificationModel markNotificationRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1) throw const NotFoundException('Notification not found.');
    final updated = _notifications[index].copyWith(read: true);
    _notifications[index] = updated;
    return updated;
  }

  @override
  List<TestCredentialModel> getTestCredentials() => List.unmodifiable(_testCredentials);

  @override
  MockLoginResponseTemplate getLoginResponseTemplate() => _loginTemplate;

  @override
  UserModel registerUser({required String name, required String email, required String orgId}) {
    final id = 'user_${_uuid.v4().substring(0, 8)}';
    final user = UserModel(
      id: id,
      name: name,
      email: email,
      avatarUrl: 'https://i.pravatar.cc/150?u=$id',
    );
    _users.add(user);
    _orgMembers.add(OrgMemberModel(orgId: orgId, userId: id, role: OrgRole.member));
    return user;
  }

  /// Exposed so repositories can gate reads/writes on the shared
  /// delay/offline/error-injection behaviour without depending on
  /// [NetworkSimulator] directly.
  @override
  Future<void> simulateNetwork() => _simulateCall();

  /// Same as [simulateNetwork] but ignores the offline toggle — used for
  /// auth calls, which should remain reachable while "offline".
  @override
  Future<void> simulateAuthNetwork() => _simulateAuthCall();
}

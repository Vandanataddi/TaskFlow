import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';
import 'package:flutter_application/domain/repositories/task_repository.dart';
import 'package:flutter_application/domain/services/task_filter_service.dart';

/// Deterministic in-memory [TaskRepository] for widget tests. Lets a test
/// force the next `getTasksByProject` call to return a specific outcome
/// (success/empty/error) without depending on the mock JSON asset,
/// artificial delay, or the network simulator singleton.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({List<Task> seedTasks = const []}) : tasks = List.of(seedTasks);

  final List<Task> tasks;
  Failure? nextListFailure;
  final _filterService = const TaskFilterService();

  int getTasksCallCount = 0;
  String? lastAssignedUserId;
  String? lastAssignedOrgId;

  @override
  Future<Result<OfflineAware<List<Task>>>> getTasksByProject(String projectId, {TaskFilter filter = const TaskFilter()}) async {
    getTasksCallCount++;
    // A tiny artificial gap so widget tests can observe the loading state
    // deterministically instead of racing a same-microtask resolution.
    await Future<void>.delayed(const Duration(milliseconds: 20));
    if (nextListFailure != null) {
      final failure = nextListFailure!;
      nextListFailure = null;
      return Err(failure);
    }
    final scoped = tasks.where((t) => t.projectId == projectId).toList();
    return Ok(OfflineAware(_filterService.apply(scoped, filter)));
  }

  @override
  Future<Result<Task>> getTaskById(String id) async {
    final match = tasks.where((t) => t.id == id);
    if (match.isEmpty) return const Err(NotFoundFailure());
    return Ok(match.first);
  }

  @override
  Future<Result<Task>> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
    String? assigneeId,
  }) async {
    final task = Task(
      id: 'task_new_${tasks.length}',
      projectId: projectId,
      title: title,
      description: description,
      status: TaskStatus.todo,
      priority: priority,
      assigneeId: assigneeId,
      dueDate: dueDate,
      createdAt: DateTime.now(),
    );
    tasks.add(task);
    return Ok(task);
  }

  @override
  Future<Result<Task>> updateTask({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
  }) async {
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return const Err(NotFoundFailure());
    final existing = tasks[index];
    final updated = Task(
      id: existing.id,
      projectId: existing.projectId,
      title: title ?? existing.title,
      description: description ?? existing.description,
      status: status ?? existing.status,
      priority: priority ?? existing.priority,
      assigneeId: existing.assigneeId,
      dueDate: dueDate ?? existing.dueDate,
      createdAt: existing.createdAt,
    );
    tasks[index] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void>> deleteTask(String id) async {
    tasks.removeWhere((t) => t.id == id);
    return const Ok(null);
  }

  @override
  Future<Result<Task>> assignUser({required String taskId, required String userId, required String requestingOrgId}) async {
    lastAssignedUserId = userId;
    lastAssignedOrgId = requestingOrgId;
    return updateTask(taskId: taskId).then((r) async {
      final index = tasks.indexWhere((t) => t.id == taskId);
      if (index == -1) return const Err(NotFoundFailure());
      final existing = tasks[index];
      final updated = Task(
        id: existing.id,
        projectId: existing.projectId,
        title: existing.title,
        description: existing.description,
        status: existing.status,
        priority: existing.priority,
        assigneeId: userId,
        dueDate: existing.dueDate,
        createdAt: existing.createdAt,
      );
      tasks[index] = updated;
      return Ok(updated);
    });
  }

  @override
  Future<Result<Task>> unassignUser(String taskId) async {
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return const Err(NotFoundFailure());
    final existing = tasks[index];
    final updated = Task(
      id: existing.id,
      projectId: existing.projectId,
      title: existing.title,
      description: existing.description,
      status: existing.status,
      priority: existing.priority,
      assigneeId: null,
      dueDate: existing.dueDate,
      createdAt: existing.createdAt,
    );
    tasks[index] = updated;
    return Ok(updated);
  }
}

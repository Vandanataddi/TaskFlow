import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';

abstract class TaskRepository {
  Future<Result<OfflineAware<List<Task>>>> getTasksByProject(String projectId, {TaskFilter filter = const TaskFilter()});

  Future<Result<Task>> getTaskById(String id);

  Future<Result<Task>> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
    String? assigneeId,
  });

  Future<Result<Task>> updateTask({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
  });

  Future<Result<void>> deleteTask(String id);

  /// [requestingOrgId] is the current user's org — the assignee must be a
  /// member of the same org as the task's project, checked here (not just
  /// by filtering the picker list in the UI).
  Future<Result<Task>> assignUser({
    required String taskId,
    required String userId,
    required String requestingOrgId,
  });

  Future<Result<Task>> unassignUser(String taskId);
}

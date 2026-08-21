import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';
import 'package:flutter_application/domain/repositories/task_repository.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class TaskListController extends StateNotifier<ViewState<List<Task>>> {
  TaskListController(this._repository, this.projectId) : super(const ViewInitial()) {
    load();
  }

  final TaskRepository _repository;
  final String projectId;

  TaskFilter _filter = const TaskFilter();
  TaskFilter get filter => _filter;

  Future<void> load() async {
    state = const ViewLoading();
    final result = await _repository.getTasksByProject(projectId, filter: _filter);
    result.when(
      ok: (offlineAware) {
        state = offlineAware.data.isEmpty
            ? const ViewEmpty()
            : ViewSuccess(offlineAware.data, isStale: offlineAware.isStale);
      },
      err: (failure) => state = ViewError(failure.message),
    );
  }

  Future<void> refresh() => load();

  Future<void> applyFilter(TaskFilter filter) async {
    _filter = filter;
    await load();
  }

  Future<void> clearFilter() => applyFilter(const TaskFilter());

  Future<Result<Task>> createTask({
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
    String? assigneeId,
  }) async {
    final result = await _repository.createTask(
      projectId: projectId,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
      assigneeId: assigneeId,
    );
    if (result.isOk) await load();
    return result;
  }

  Future<Result<Task>> updateStatus(String taskId, TaskStatus status) async {
    final result = await _repository.updateTask(taskId: taskId, status: status);
    if (result.isOk) await load();
    return result;
  }

  Future<Result<Task>> updatePriority(String taskId, TaskPriority priority) async {
    final result = await _repository.updateTask(taskId: taskId, priority: priority);
    if (result.isOk) await load();
    return result;
  }

  Future<Result<void>> deleteTask(String taskId) async {
    final result = await _repository.deleteTask(taskId);
    if (result.isOk) await load();
    return result;
  }
}

final taskListControllerProvider =
    StateNotifierProvider.family<TaskListController, ViewState<List<Task>>, String>((ref, projectId) {
  return TaskListController(ref.watch(taskRepositoryProvider), projectId);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/repositories/task_repository.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class TaskDetailController extends StateNotifier<ViewState<Task>> {
  TaskDetailController(this._repository, this.taskId) : super(const ViewInitial()) {
    load();
  }

  final TaskRepository _repository;
  final String taskId;

  Future<void> load() async {
    state = const ViewLoading();
    final result = await _repository.getTaskById(taskId);
    result.when(
      ok: (task) => state = ViewSuccess(task),
      err: (failure) => state = ViewError(failure.message),
    );
  }

  Future<void> refresh() => load();

  Future<Result<Task>> updateDetails({
    String? title,
    String? description,
    TaskPriority? priority,
    DateTime? dueDate,
  }) async {
    final result = await _repository.updateTask(
      taskId: taskId,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
    );
    if (result.isOk) state = ViewSuccess(result.dataOrNull!);
    return result;
  }

  Future<Result<Task>> updateStatus(TaskStatus status) async {
    final result = await _repository.updateTask(taskId: taskId, status: status);
    if (result.isOk) state = ViewSuccess(result.dataOrNull!);
    return result;
  }

  Future<Result<Task>> assignUser(String userId, String requestingOrgId) async {
    final result =
        await _repository.assignUser(taskId: taskId, userId: userId, requestingOrgId: requestingOrgId);
    if (result.isOk) state = ViewSuccess(result.dataOrNull!);
    return result;
  }

  Future<Result<Task>> unassignUser() async {
    final result = await _repository.unassignUser(taskId);
    if (result.isOk) state = ViewSuccess(result.dataOrNull!);
    return result;
  }

  Future<Result<void>> deleteTask() => _repository.deleteTask(taskId);
}

final taskDetailControllerProvider =
    StateNotifierProvider.family<TaskDetailController, ViewState<Task>, String>((ref, taskId) {
  return TaskDetailController(ref.watch(taskRepositoryProvider), taskId);
});

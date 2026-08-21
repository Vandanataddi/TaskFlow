import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';

/// Pure filtering logic, kept out of widgets/state-notifiers so it can be
/// unit-tested directly.
class TaskFilterService {
  const TaskFilterService();

  List<Task> apply(List<Task> tasks, TaskFilter filter) {
    if (filter.isEmpty) return tasks;
    return tasks.where((task) {
      if (filter.status != null && task.status != filter.status) return false;
      if (filter.priority != null && task.priority != filter.priority) return false;
      if (filter.assigneeId != null && task.assigneeId != filter.assigneeId) return false;
      if (filter.dueAfter != null && task.dueDate.isBefore(filter.dueAfter!)) return false;
      if (filter.dueBefore != null && task.dueDate.isAfter(filter.dueBefore!)) return false;
      return true;
    }).toList();
  }
}

import 'package:flutter_application/domain/entities/enums.dart';

/// Immutable filter criteria for the task list screen.
class TaskFilter {
  final TaskStatus? status;
  final TaskPriority? priority;
  final String? assigneeId;
  final DateTime? dueAfter;
  final DateTime? dueBefore;

  const TaskFilter({
    this.status,
    this.priority,
    this.assigneeId,
    this.dueAfter,
    this.dueBefore,
  });

  bool get isEmpty =>
      status == null && priority == null && assigneeId == null && dueAfter == null && dueBefore == null;

  TaskFilter copyWith({
    Object? status = _unset,
    Object? priority = _unset,
    Object? assigneeId = _unset,
    Object? dueAfter = _unset,
    Object? dueBefore = _unset,
  }) =>
      TaskFilter(
        status: identical(status, _unset) ? this.status : status as TaskStatus?,
        priority: identical(priority, _unset) ? this.priority : priority as TaskPriority?,
        assigneeId: identical(assigneeId, _unset) ? this.assigneeId : assigneeId as String?,
        dueAfter: identical(dueAfter, _unset) ? this.dueAfter : dueAfter as DateTime?,
        dueBefore: identical(dueBefore, _unset) ? this.dueBefore : dueBefore as DateTime?,
      );
}

const _unset = Object();

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';
import 'package:flutter_application/domain/services/task_filter_service.dart';

Task _task({
  required String id,
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  String? assigneeId,
  required DateTime dueDate,
}) {
  return Task(
    id: id,
    projectId: 'proj_1',
    title: 'Task $id',
    description: '',
    status: status,
    priority: priority,
    assigneeId: assigneeId,
    dueDate: dueDate,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  final service = TaskFilterService();

  final tasks = [
    _task(id: '1', status: TaskStatus.todo, priority: TaskPriority.low, assigneeId: 'user_1', dueDate: DateTime(2026, 1, 10)),
    _task(id: '2', status: TaskStatus.inProgress, priority: TaskPriority.high, assigneeId: 'user_2', dueDate: DateTime(2026, 2, 5)),
    _task(id: '3', status: TaskStatus.done, priority: TaskPriority.urgent, assigneeId: null, dueDate: DateTime(2026, 3, 1)),
  ];

  test('returns all tasks when the filter is empty', () {
    expect(service.apply(tasks, const TaskFilter()), hasLength(3));
  });

  test('filters by status', () {
    final result = service.apply(tasks, const TaskFilter(status: TaskStatus.done));
    expect(result.map((t) => t.id), ['3']);
  });

  test('filters by priority', () {
    final result = service.apply(tasks, const TaskFilter(priority: TaskPriority.high));
    expect(result.map((t) => t.id), ['2']);
  });

  test('filters by assignee, excluding unassigned tasks', () {
    final result = service.apply(tasks, const TaskFilter(assigneeId: 'user_1'));
    expect(result.map((t) => t.id), ['1']);
  });

  test('filters by due-date range (inclusive of both bounds)', () {
    final result = service.apply(
      tasks,
      TaskFilter(dueAfter: DateTime(2026, 1, 15), dueBefore: DateTime(2026, 2, 28)),
    );
    expect(result.map((t) => t.id), ['2']);
  });

  test('combines multiple criteria with AND semantics', () {
    final result = service.apply(
      tasks,
      const TaskFilter(status: TaskStatus.inProgress, priority: TaskPriority.high),
    );
    expect(result.map((t) => t.id), ['2']);
  });

  test('returns an empty list when nothing matches', () {
    final result = service.apply(tasks, const TaskFilter(status: TaskStatus.review));
    expect(result, isEmpty);
  });
}

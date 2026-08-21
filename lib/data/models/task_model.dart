import 'package:flutter_application/domain/entities/enums.dart';

export 'package:flutter_application/domain/entities/enums.dart' show TaskStatus, TaskPriority;

class TaskModel {
  final String id;
  final String projectId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final String? assigneeId;
  final String dueDate;
  final String createdAt;

  const TaskModel({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.assigneeId,
    required this.dueDate,
    required this.createdAt,
  });

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
        id: json['id'] as String,
        projectId: json['project_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        status: taskStatusFromString(json['status'] as String),
        priority: taskPriorityFromString(json['priority'] as String),
        assigneeId: json['assignee_id'] as String?,
        dueDate: json['due_date'] as String,
        createdAt: json['created_at'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'project_id': projectId,
        'title': title,
        'description': description,
        'status': taskStatusToString(status),
        'priority': taskPriorityToString(priority),
        'assignee_id': assigneeId,
        'due_date': dueDate,
        'created_at': createdAt,
      };

  TaskModel copyWith({
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    String? dueDate,
    Object? assigneeId = _unset,
  }) =>
      TaskModel(
        id: id,
        projectId: projectId,
        title: title ?? this.title,
        description: description ?? this.description,
        status: status ?? this.status,
        priority: priority ?? this.priority,
        assigneeId: identical(assigneeId, _unset) ? this.assigneeId : assigneeId as String?,
        dueDate: dueDate ?? this.dueDate,
        createdAt: createdAt,
      );
}

const _unset = Object();

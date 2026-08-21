import 'package:flutter_application/data/models/comment_model.dart';
import 'package:flutter_application/data/models/notification_model.dart';
import 'package:flutter_application/data/models/organization_model.dart';
import 'package:flutter_application/data/models/project_model.dart';
import 'package:flutter_application/data/models/task_model.dart';
import 'package:flutter_application/data/models/user_model.dart';
import 'package:flutter_application/domain/entities/app_notification.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/comment.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/entities/task.dart';

/// Maps data-layer DTOs (which know about JSON) onto plain domain entities
/// (which don't). Kept as extensions so repositories can map with a
/// one-line `.toEntity()` call.
extension OrganizationMapper on OrganizationModel {
  Organization toEntity() => Organization(id: id, name: name, createdAt: DateTime.parse(createdAt));
}

extension UserMapper on UserModel {
  AppUser toEntity() => AppUser(id: id, name: name, email: email, avatarUrl: avatarUrl);
}

extension ProjectMapper on ProjectModel {
  Project toEntity() => Project(
        id: id,
        orgId: orgId,
        name: name,
        description: description,
        taskCount: taskCount,
        status: status,
        createdAt: DateTime.parse(createdAt),
      );
}

extension TaskMapper on TaskModel {
  Task toEntity() => Task(
        id: id,
        projectId: projectId,
        title: title,
        description: description,
        status: status,
        priority: priority,
        assigneeId: assigneeId,
        dueDate: DateTime.parse(dueDate),
        createdAt: DateTime.parse(createdAt),
      );
}

extension CommentMapper on CommentModel {
  Comment toEntity() =>
      Comment(id: id, taskId: taskId, authorId: authorId, body: body, createdAt: DateTime.parse(createdAt));
}

extension NotificationMapper on NotificationModel {
  AppNotification toEntity() => AppNotification(
        id: id,
        userId: userId,
        type: type,
        taskId: taskId,
        message: message,
        read: read,
        createdAt: DateTime.parse(createdAt),
      );
}

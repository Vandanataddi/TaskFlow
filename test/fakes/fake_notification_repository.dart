import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_notification.dart';
import 'package:flutter_application/domain/repositories/notification_repository.dart';

class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({List<AppNotification> seed = const []}) : notifications = List.of(seed);

  final List<AppNotification> notifications;

  @override
  Future<Result<List<AppNotification>>> getNotifications(String userId) async {
    return Ok(notifications.where((n) => n.userId == userId).toList());
  }

  @override
  Future<Result<AppNotification>> markRead(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index == -1) return const Err(NotFoundFailure());
    final existing = notifications[index];
    final updated = AppNotification(
      id: existing.id,
      userId: existing.userId,
      type: existing.type,
      taskId: existing.taskId,
      message: existing.message,
      read: true,
      createdAt: existing.createdAt,
    );
    notifications[index] = updated;
    return Ok(updated);
  }
}

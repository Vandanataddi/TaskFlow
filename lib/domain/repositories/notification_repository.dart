import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_notification.dart';

abstract class NotificationRepository {
  Future<Result<List<AppNotification>>> getNotifications(String userId);

  Future<Result<AppNotification>> markRead(String id);
}

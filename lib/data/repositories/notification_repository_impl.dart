import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/mappers/entity_mappers.dart';
import 'package:flutter_application/domain/entities/app_notification.dart';
import 'package:flutter_application/domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({required this.dataSource});

  final MockDataSource dataSource;

  @override
  Future<Result<List<AppNotification>>> getNotifications(String userId) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final notifications = dataSource.getNotificationsForUser(userId)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Ok(notifications.map((n) => n.toEntity()).toList());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AppNotification>> markRead(String id) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      return Ok(dataSource.markNotificationRead(id).toEntity());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}

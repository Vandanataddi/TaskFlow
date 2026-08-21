import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/app_notification.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class NotificationController extends StateNotifier<ViewState<List<AppNotification>>> {
  NotificationController(this._ref, this.userId) : super(const ViewInitial()) {
    load();
  }

  final Ref _ref;
  final String userId;

  Future<void> load() async {
    state = const ViewLoading();
    final result = await _ref.read(notificationRepositoryProvider).getNotifications(userId);
    result.when(
      ok: (items) => state = items.isEmpty ? const ViewEmpty() : ViewSuccess(items),
      err: (failure) => state = ViewError(failure.message),
    );
  }

  Future<void> refresh() => load();

  Future<void> markRead(String id) async {
    final result = await _ref.read(notificationRepositoryProvider).markRead(id);
    if (result.isOk) await load();
  }
}

final notificationControllerProvider =
    StateNotifierProvider.family<NotificationController, ViewState<List<AppNotification>>, String>(
        (ref, userId) {
  return NotificationController(ref, userId);
});

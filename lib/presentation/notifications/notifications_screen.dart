import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/empty_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/presentation/notifications/notification_controller.dart';
import 'package:flutter_application/presentation/tasks/task_detail_screen.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    if (session == null) return const SizedBox.shrink();

    final state = ref.watch(notificationControllerProvider(session.userId));
    final controller = ref.read(notificationControllerProvider(session.userId).notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: switch (state) {
          ViewInitial() || ViewLoading() => const LoadingView(),
          ViewError(:final message) => ErrorStateView(message: message, onRetry: controller.refresh),
          ViewEmpty() => const EmptyStateView(
              message: "You're all caught up.",
              icon: Icons.notifications_none,
            ),
          ViewSuccess(:final data) => ListView(
              children: [
                for (final notification in data)
                  ListTile(
                    leading: Icon(
                      notification.read ? Icons.notifications_none : Icons.notifications_active,
                      color: notification.read ? Colors.grey : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(notification.message),
                    subtitle: Text(notification.createdAt.toIso8601String().split('T').first),
                    onTap: () async {
                      if (!notification.read) await controller.markRead(notification.id);
                      final taskResult =
                          await ref.read(taskRepositoryProvider).getTaskById(notification.taskId);
                      if (!context.mounted) return;
                      final task = taskResult.dataOrNull;
                      if (task == null) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(const SnackBar(content: Text('That task is no longer available.')));
                        return;
                      }
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(taskId: task.id, projectId: task.projectId),
                        ),
                      );
                    },
                  ),
              ],
            ),
        },
      ),
    );
  }
}

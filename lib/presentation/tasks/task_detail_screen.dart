import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/confirm_dialog.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/common/widgets/status_chip.dart';
import 'package:flutter_application/presentation/tasks/assign_user_sheet.dart';
import 'package:flutter_application/presentation/tasks/create_edit_task_screen.dart';
import 'package:flutter_application/presentation/tasks/task_detail_controller.dart';
import 'package:flutter_application/presentation/tasks/task_list_controller.dart';
import 'package:flutter_application/presentation/users/org_members_controller.dart';

class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId, required this.projectId});

  final String taskId;
  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final state = ref.watch(taskDetailControllerProvider(taskId));
    final controller = ref.read(taskDetailControllerProvider(taskId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task details'),
        actions: [
          if (state is ViewSuccess)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => CreateEditTaskScreen(projectId: projectId, existing: (state as ViewSuccess).data),
              )),
            ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Delete task',
                message: 'This will permanently delete this task.',
              );
              if (!confirmed) return;
              final result = await controller.deleteTask();
              ref.read(taskListControllerProvider(projectId).notifier).refresh();
              if (context.mounted) {
                result.when(
                  ok: (_) => Navigator.of(context).pop(),
                  err: (failure) =>
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))),
                );
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: switch (state) {
          ViewInitial() || ViewLoading() => const LoadingView(),
          ViewError(:final message) => ErrorStateView(message: message, onRetry: controller.refresh),
          ViewEmpty() => const SizedBox.shrink(),
          ViewSuccess(:final data) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(data.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [StatusChip(status: data.status), PriorityChip(priority: data.priority)]),
                const SizedBox(height: 16),
                Text(data.description.isEmpty ? 'No description' : data.description),
                const SizedBox(height: 24),
                Text('Due date', style: Theme.of(context).textTheme.labelLarge),
                Text(data.dueDate.toIso8601String().split('T').first),
                const SizedBox(height: 24),
                Text('Status', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: TaskStatus.values
                      .map((s) => ChoiceChip(
                            label: Text(s.name),
                            selected: data.status == s,
                            onSelected: (_) async {
                              final result = await controller.updateStatus(s);
                              ref.read(taskListControllerProvider(projectId).notifier).refresh();
                              if (context.mounted && !result.isOk) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(content: Text(result.failureOrNull!.message)));
                              }
                            },
                          ))
                      .toList(),
                ),
                const SizedBox(height: 24),
                Text('Assignee', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                _AssigneeTile(
                  assigneeId: data.assigneeId,
                  onTap: session == null
                      ? null
                      : () async {
                          final selected = await showAssignUserSheet(
                            context,
                            orgId: session.orgId,
                            currentAssigneeId: data.assigneeId,
                          );
                          if (selected == null) return;
                          final result = selected.isEmpty
                              ? await controller.unassignUser()
                              : await controller.assignUser(selected, session.orgId);
                          ref.read(taskListControllerProvider(projectId).notifier).refresh();
                          if (context.mounted && !result.isOk) {
                            ScaffoldMessenger.of(context)
                                .showSnackBar(SnackBar(content: Text(result.failureOrNull!.message)));
                          }
                        },
                ),
              ],
            ),
        },
      ),
    );
  }
}

class _AssigneeTile extends ConsumerWidget {
  const _AssigneeTile({required this.assigneeId, required this.onTap});

  final String? assigneeId;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    String label = 'Unassigned';
    if (assigneeId != null && session != null) {
      final membersState = ref.watch(orgMembersControllerProvider(session.orgId));
      if (membersState case ViewSuccess(:final data)) {
        final match = data.where((m) => m.user.id == assigneeId);
        if (match.isNotEmpty) label = match.first.user.name;
      }
    }
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_outline),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/empty_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/common/widgets/offline_banner.dart';
import 'package:flutter_application/presentation/common/widgets/status_chip.dart';
import 'package:flutter_application/presentation/tasks/create_edit_task_screen.dart';
import 'package:flutter_application/presentation/tasks/task_detail_screen.dart';
import 'package:flutter_application/presentation/tasks/task_filter_sheet.dart';
import 'package:flutter_application/presentation/tasks/task_list_controller.dart';
import 'package:flutter_application/presentation/users/org_members_controller.dart';

class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final state = ref.watch(taskListControllerProvider(projectId));
    final controller = ref.read(taskListControllerProvider(projectId).notifier);

    final memberNames = <String, String>{};
    if (session != null) {
      final membersState = ref.watch(orgMembersControllerProvider(session.orgId));
      if (membersState case ViewSuccess(:final data)) {
        for (final m in data) {
          memberNames[m.user.id] = m.user.name;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            icon: Icon(controller.filter.isEmpty ? Icons.filter_list : Icons.filter_alt),
            onPressed: () async {
              final result = await showTaskFilterSheet(context, controller.filter);
              if (result != null) await controller.applyFilter(result);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_task_fab'),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CreateEditTaskScreen(projectId: projectId)),
        ),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: switch (state) {
          ViewInitial() || ViewLoading() => const LoadingView(),
          ViewError(:final message) => ErrorStateView(message: message, onRetry: controller.refresh),
          ViewEmpty() => EmptyStateView(
              message: controller.filter.isEmpty
                  ? 'No tasks yet. Tap + to create one.'
                  : 'No tasks match the current filter.',
              icon: Icons.task_alt_outlined,
              actionLabel: controller.filter.isEmpty ? null : 'Clear filter',
              onAction: controller.filter.isEmpty ? null : controller.clearFilter,
            ),
          ViewSuccess(:final data, :final isStale) => _TaskListView(
              tasks: data,
              isStale: isStale,
              memberNames: memberNames,
              projectId: projectId,
            ),
        },
      ),
    );
  }
}

class _TaskListView extends StatelessWidget {
  const _TaskListView({
    required this.tasks,
    required this.isStale,
    required this.memberNames,
    required this.projectId,
  });

  final List<Task> tasks;
  final bool isStale;
  final Map<String, String> memberNames;
  final String projectId;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      children: [
        if (isStale) const OfflineBanner(),
        for (final task in tasks)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Card(
                margin: EdgeInsets.zero,
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 5, color: _priorityColor(task.priority)),
                      Expanded(
                        child: ListTile(
                          title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                children: [
                                  StatusChip(status: task.status),
                                  PriorityChip(priority: task.priority),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${memberNames[task.assigneeId] ?? 'Unassigned'} · Due ${task.dueDate.toIso8601String().split('T').first}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => TaskDetailScreen(taskId: task.id, projectId: projectId)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.low:
        return Colors.green;
      case TaskPriority.medium:
        return Colors.amber;
      case TaskPriority.high:
        return Colors.deepOrange;
      case TaskPriority.urgent:
        return Colors.red;
    }
  }
}

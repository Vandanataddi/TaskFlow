import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/confirm_dialog.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/projects/project_detail_controller.dart';
import 'package:flutter_application/presentation/projects/project_form_dialog.dart';
import 'package:flutter_application/presentation/projects/project_list_controller.dart';
import 'package:flutter_application/presentation/tasks/task_list_screen.dart';

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final state = ref.watch(projectDetailControllerProvider(projectId));
    final controller = ref.read(projectDetailControllerProvider(projectId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Project details'),
        actions: [
          if (state is ViewSuccess)
            PopupMenuButton<String>(
              onSelected: (value) async {
                final data = (state as ViewSuccess).data;
                if (value == 'edit') {
                  final result = await showProjectFormDialog(context, existing: data.project);
                  if (result == null) return;
                  final orgId = session?.orgId;
                  if (orgId == null) return;
                  final updateResult = await ref
                      .read(projectListControllerProvider(orgId).notifier)
                      .updateProject(projectId: projectId, name: result.name, description: result.description);
                  await controller.refresh();
                  if (context.mounted && !updateResult.isOk) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(updateResult.failureOrNull!.message)));
                  }
                } else if (value == 'delete') {
                  final confirmed = await showConfirmDialog(
                    context,
                    title: 'Delete project',
                    message: 'This will permanently delete "${data.project.name}" and its tasks.',
                  );
                  if (!confirmed || session == null) return;
                  final orgId = session.orgId;
                  final deleteResult = await ref
                      .read(projectListControllerProvider(orgId).notifier)
                      .deleteProject(projectId: projectId, requestingUserId: session.userId);
                  if (context.mounted) {
                    deleteResult.when(
                      ok: (_) => Navigator.of(context).pop(),
                      err: (failure) =>
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.message))),
                    );
                  }
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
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
                Text(data.project.name, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(data.project.description.isEmpty ? 'No description' : data.project.description),
                const SizedBox(height: 24),
                Text('Task summary', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _SummaryTile(label: 'To do', count: data.summary.todo, color: Colors.blueGrey),
                    _SummaryTile(label: 'In progress', count: data.summary.inProgress, color: Colors.blue),
                    _SummaryTile(label: 'Review', count: data.summary.review, color: Colors.orange),
                    _SummaryTile(label: 'Done', count: data.summary.done, color: Colors.green),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  icon: const Icon(Icons.list_alt),
                  label: Text('View all ${data.summary.total} tasks'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => TaskListScreen(projectId: projectId)),
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.label, required this.count, required this.color});

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        color: color.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text('$count', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color)),
              const SizedBox(height: 4),
              Text(label, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/empty_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/common/widgets/offline_banner.dart';
import 'package:flutter_application/presentation/projects/project_detail_screen.dart';
import 'package:flutter_application/presentation/projects/project_form_dialog.dart';
import 'package:flutter_application/presentation/projects/project_list_controller.dart';

class ProjectListScreen extends ConsumerWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    if (session == null) return const SizedBox.shrink();

    final orgId = session.orgId;
    final state = ref.watch(projectListControllerProvider(orgId));
    final controller = ref.read(projectListControllerProvider(orgId).notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Projects')),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_project_fab'),
        onPressed: () async {
          final result = await showProjectFormDialog(context);
          if (result == null) return;
          final createResult =
              await controller.createProject(name: result.name, description: result.description);
          if (context.mounted && !createResult.isOk) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(createResult.failureOrNull!.message)));
          }
        },
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: switch (state) {
          ViewInitial() || ViewLoading() => const LoadingView(),
          ViewError(:final message) => ErrorStateView(message: message, onRetry: controller.refresh),
          ViewEmpty() => EmptyStateView(
              message: 'No projects yet. Tap + to create your first project.',
              icon: Icons.folder_off_outlined,
            ),
          ViewSuccess(:final data, :final isStale) => ListView(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
              children: [
                if (isStale) const OfflineBanner(),
                for (final project in data)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        leading: Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(Icons.folder_rounded,
                              color: Theme.of(context).colorScheme.onPrimaryContainer),
                        ),
                        title: Text(project.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          project.description.isEmpty ? 'No description' : project.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Chip(
                          label: Text('${project.taskCount}'),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => ProjectDetailScreen(projectId: project.id)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        },
      ),
    );
  }
}

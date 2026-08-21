import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/empty_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/projects/project_list_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(currentSessionProvider);
    final userAsync = ref.watch(currentUserProvider);
    final organization = ref.watch(currentOrganizationProvider);
    final scheme = Theme.of(context).colorScheme;

    if (session == null) return const SizedBox.shrink();

    final projectsState = ref.watch(projectListControllerProvider(session.orgId));
    final projectCount = switch (projectsState) {
      ViewSuccess(:final data) => data.length,
      _ => 0,
    };
    final taskCount = switch (projectsState) {
      ViewSuccess(:final data) => data.fold<int>(0, (sum, p) => sum + p.taskCount),
      _ => 0,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: RefreshIndicator(
        onRefresh: () => ref.read(projectListControllerProvider(session.orgId).notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [scheme.primary, scheme.primary.withValues(alpha: 0.75)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  userAsync.when(
                    data: (user) => Text(
                      'Welcome back, ${user?.name.split(' ').first ?? ''}',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    ),
                    loading: () => const SizedBox(height: 28),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    organization?.name ?? '',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      session.isAdmin ? 'Org admin' : 'Member',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _StatCard(
                  icon: Icons.folder_outlined,
                  label: 'Projects',
                  value: '$projectCount',
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  icon: Icons.task_alt_outlined,
                  label: 'Total tasks',
                  value: '$taskCount',
                  color: Colors.teal,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text('Your projects', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            _ProjectsSummary(state: projectsState),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 12),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectsSummary extends StatelessWidget {
  const _ProjectsSummary({required this.state});

  final ViewState state;

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      ViewLoading() => const LoadingView(),
      ViewError(:final message) => ErrorStateView(message: message),
      ViewEmpty() => const EmptyStateView(message: 'No projects yet. Create one from the Projects tab.'),
      ViewSuccess(:final data) => Column(
          children: [
            for (final project in data.take(3))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.folder, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 20),
                    ),
                    title: Text(project.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${project.taskCount} task(s)'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ),
          ],
        ),
      _ => const SizedBox.shrink(),
    };
  }
}

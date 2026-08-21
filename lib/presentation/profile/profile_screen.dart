import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/presentation/auth/auth_controller.dart';
import 'package:flutter_application/presentation/auth/auth_state.dart';
import 'package:flutter_application/presentation/common/current_user_providers.dart';
import 'package:flutter_application/presentation/common/widgets/confirm_dialog.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final organization = ref.watch(currentOrganizationProvider);
    final authState = ref.watch(authControllerProvider);
    final isOffline = ref.watch(connectivityProvider);
    final errorMode = ref.watch(errorSimulationProvider);

    final session = authState is AuthAuthenticated ? authState.session : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          userAsync.when(
            data: (user) => ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(user?.name ?? ''),
              subtitle: Text(user?.email ?? ''),
            ),
            loading: () => const SizedBox(height: 56),
            error: (_, _) => const SizedBox.shrink(),
          ),
          ListTile(
            leading: const Icon(Icons.apartment_outlined),
            title: Text(organization?.name ?? ''),
            subtitle: Text(session?.isAdmin == true ? 'Org admin' : 'Member'),
          ),
          const Divider(height: 32),
          Text('Session', style: Theme.of(context).textTheme.titleMedium),
          if (session != null)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('Access token expires'),
              subtitle: Text(session.accessTokenExpiresAt.toLocal().toString()),
              trailing: TextButton(
                onPressed: () => ref.read(authControllerProvider.notifier).debugExpireAccessTokenNow(),
                child: const Text('Expire now\n(demo refresh)', textAlign: TextAlign.end),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
            onPressed: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Log out',
                message: 'You will need to log in again to access your projects and tasks.',
                confirmLabel: 'Log out',
              );
              if (confirmed) await ref.read(authControllerProvider.notifier).logout();
            },
          ),
          const Divider(height: 32),
          Text('Reviewer / debug tools', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'These simulate real-world conditions since this build has no live backend.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          SwitchListTile(
            key: const Key('offline_toggle'),
            secondary: const Icon(Icons.wifi_off),
            title: const Text('Simulate offline'),
            subtitle: const Text('Project/task screens fall back to the last cached data.'),
            value: isOffline,
            onChanged: (value) => ref.read(connectivityProvider.notifier).setOffline(value),
          ),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Simulate an error'),
            subtitle: DropdownButton<SimulatedErrorMode>(
              key: const Key('error_simulation_dropdown'),
              isExpanded: true,
              value: errorMode,
              items: const [
                DropdownMenuItem(value: SimulatedErrorMode.none, child: Text('None')),
                DropdownMenuItem(value: SimulatedErrorMode.notFound, child: Text('Simulated 404 — not found')),
                DropdownMenuItem(value: SimulatedErrorMode.timeout, child: Text('Simulated network timeout')),
                DropdownMenuItem(value: SimulatedErrorMode.validation, child: Text('Simulated validation error')),
              ],
              onChanged: (mode) {
                if (mode != null) ref.read(errorSimulationProvider.notifier).setMode(mode);
              },
            ),
          ),
        ],
      ),
    );
  }
}

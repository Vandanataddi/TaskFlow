import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/presentation/common/view_state.dart';
import 'package:flutter_application/presentation/common/widgets/error_state_view.dart';
import 'package:flutter_application/presentation/common/widgets/loading_view.dart';
import 'package:flutter_application/presentation/users/org_members_controller.dart';

/// Returns the selected user id, an empty string to unassign, or null if
/// the sheet was dismissed.
Future<String?> showAssignUserSheet(BuildContext context, {required String orgId, String? currentAssigneeId}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _AssignUserSheet(orgId: orgId, currentAssigneeId: currentAssigneeId),
  );
}

class _AssignUserSheet extends ConsumerWidget {
  const _AssignUserSheet({required this.orgId, required this.currentAssigneeId});

  final String orgId;
  final String? currentAssigneeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(orgMembersControllerProvider(orgId));
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: switch (state) {
          ViewInitial() || ViewLoading() => const LoadingView(),
          ViewError(:final message) => ErrorStateView(message: message),
          ViewEmpty() => const Center(child: Text('No org members found.')),
          ViewSuccess(:final data) => ListView(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_off_outlined),
                  title: const Text('Unassign'),
                  onTap: () => Navigator.of(context).pop(''),
                ),
                const Divider(height: 1),
                for (final member in data)
                  ListTile(
                    leading: CircleAvatar(child: Text(member.user.name.isEmpty ? '?' : member.user.name[0])),
                    title: Text(member.user.name),
                    subtitle: Text(member.isAdmin ? 'Org admin' : 'Member'),
                    trailing: member.user.id == currentAssigneeId ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.of(context).pop(member.user.id),
                  ),
              ],
            ),
        },
      ),
    );
  }
}

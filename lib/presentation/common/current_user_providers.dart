import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/entities/organization.dart';
import 'package:flutter_application/domain/entities/session.dart';
import 'package:flutter_application/presentation/auth/auth_controller.dart';
import 'package:flutter_application/presentation/auth/auth_state.dart';

final currentSessionProvider = Provider<Session?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is AuthAuthenticated ? state.session : null;
});

final currentUserProvider = FutureProvider<AppUser?>((ref) async {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return null;
  final result = await ref.watch(userRepositoryProvider).getUserById(session.userId);
  return result.dataOrNull;
});

final currentOrganizationProvider = Provider<Organization?>((ref) {
  final session = ref.watch(currentSessionProvider);
  if (session == null) return null;
  final orgs = ref.watch(authRepositoryProvider).availableOrganizations();
  final match = orgs.where((o) => o.id == session.orgId);
  return match.isEmpty ? null : match.first;
});

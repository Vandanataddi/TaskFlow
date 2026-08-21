import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class OrgMembersController extends StateNotifier<ViewState<List<OrgMemberUser>>> {
  OrgMembersController(this._ref, this.orgId) : super(const ViewInitial()) {
    load();
  }

  final Ref _ref;
  final String orgId;

  Future<void> load() async {
    state = const ViewLoading();
    final result = await _ref.read(userRepositoryProvider).getOrgMembers(orgId);
    result.when(
      ok: (members) => state = members.isEmpty ? const ViewEmpty() : ViewSuccess(members),
      err: (failure) => state = ViewError(failure.message),
    );
  }

  Future<void> refresh() => load();
}

final orgMembersControllerProvider =
    StateNotifierProvider.family<OrgMembersController, ViewState<List<OrgMemberUser>>, String>((ref, orgId) {
  return OrgMembersController(ref, orgId);
});

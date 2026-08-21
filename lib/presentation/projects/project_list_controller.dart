import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/repositories/project_repository.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class ProjectListController extends StateNotifier<ViewState<List<Project>>> {
  ProjectListController(this._repository, this.orgId) : super(const ViewInitial()) {
    load();
  }

  final ProjectRepository _repository;
  final String orgId;

  Future<void> load() async {
    state = const ViewLoading();
    final result = await _repository.getProjects(orgId);
    result.when(
      ok: (offlineAware) {
        state = offlineAware.data.isEmpty
            ? const ViewEmpty()
            : ViewSuccess(offlineAware.data, isStale: offlineAware.isStale);
      },
      err: (failure) => state = ViewError(failure.message),
    );
  }

  Future<void> refresh() => load();

  Future<Result<Project>> createProject({required String name, required String description}) async {
    final result = await _repository.createProject(orgId: orgId, name: name, description: description);
    if (result.isOk) await load();
    return result;
  }

  Future<Result<Project>> updateProject({
    required String projectId,
    required String name,
    required String description,
  }) async {
    final result = await _repository.updateProject(projectId: projectId, name: name, description: description);
    if (result.isOk) await load();
    return result;
  }

  Future<Result<void>> deleteProject({required String projectId, required String requestingUserId}) async {
    final result =
        await _repository.deleteProject(projectId: projectId, requestingUserId: requestingUserId);
    if (result.isOk) await load();
    return result;
  }
}

final projectListControllerProvider =
    StateNotifierProvider.family<ProjectListController, ViewState<List<Project>>, String>((ref, orgId) {
  return ProjectListController(ref.watch(projectRepositoryProvider), orgId);
});

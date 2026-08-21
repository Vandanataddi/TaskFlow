import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_application/core/di/providers.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/repositories/project_repository.dart';
import 'package:flutter_application/presentation/common/view_state.dart';

class ProjectDetailData {
  final Project project;
  final ProjectTaskSummary summary;
  const ProjectDetailData({required this.project, required this.summary});
}

class ProjectDetailController extends StateNotifier<ViewState<ProjectDetailData>> {
  ProjectDetailController(this._repository, this.projectId) : super(const ViewInitial()) {
    load();
  }

  final ProjectRepository _repository;
  final String projectId;

  Future<void> load() async {
    state = const ViewLoading();
    final projectResult = await _repository.getProjectById(projectId);
    final err = projectResult.failureOrNull;
    if (err != null) {
      state = ViewError(err.message);
      return;
    }
    final summaryResult = await _repository.getProjectTaskSummary(projectId);
    final summaryErr = summaryResult.failureOrNull;
    if (summaryErr != null) {
      state = ViewError(summaryErr.message);
      return;
    }
    state = ViewSuccess(ProjectDetailData(
      project: projectResult.dataOrNull!,
      summary: summaryResult.dataOrNull!,
    ));
  }

  Future<void> refresh() => load();
}

final projectDetailControllerProvider =
    StateNotifierProvider.family<ProjectDetailController, ViewState<ProjectDetailData>, String>((ref, projectId) {
  return ProjectDetailController(ref.watch(projectRepositoryProvider), projectId);
});

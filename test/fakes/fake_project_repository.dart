import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/repositories/project_repository.dart';

class FakeProjectRepository implements ProjectRepository {
  FakeProjectRepository({List<Project> seedProjects = const []}) : projects = List.of(seedProjects);

  final List<Project> projects;

  @override
  Future<Result<OfflineAware<List<Project>>>> getProjects(String orgId) async {
    return Ok(OfflineAware(projects.where((p) => p.orgId == orgId).toList()));
  }

  @override
  Future<Result<Project>> getProjectById(String id) async {
    final match = projects.where((p) => p.id == id);
    if (match.isEmpty) return const Err(NotFoundFailure());
    return Ok(match.first);
  }

  @override
  Future<Result<ProjectTaskSummary>> getProjectTaskSummary(String projectId) async {
    return const Ok(ProjectTaskSummary(todo: 1, inProgress: 0, review: 0, done: 0));
  }

  @override
  Future<Result<Project>> createProject({required String orgId, required String name, required String description}) async {
    final project = Project(
      id: 'proj_new_${projects.length}',
      orgId: orgId,
      name: name,
      description: description,
      taskCount: 0,
      status: 'active',
      createdAt: DateTime.now(),
    );
    projects.add(project);
    return Ok(project);
  }

  @override
  Future<Result<Project>> updateProject({required String projectId, required String name, required String description}) async {
    final index = projects.indexWhere((p) => p.id == projectId);
    if (index == -1) return const Err(NotFoundFailure());
    final existing = projects[index];
    final updated = Project(
      id: existing.id,
      orgId: existing.orgId,
      name: name,
      description: description,
      taskCount: existing.taskCount,
      status: existing.status,
      createdAt: existing.createdAt,
    );
    projects[index] = updated;
    return Ok(updated);
  }

  @override
  Future<Result<void>> deleteProject({required String projectId, required String requestingUserId}) async {
    projects.removeWhere((p) => p.id == projectId);
    return const Ok(null);
  }
}

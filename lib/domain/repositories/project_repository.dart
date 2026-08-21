import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/project.dart';

abstract class ProjectRepository {
  Future<Result<OfflineAware<List<Project>>>> getProjects(String orgId);

  Future<Result<Project>> getProjectById(String id);

  Future<Result<ProjectTaskSummary>> getProjectTaskSummary(String projectId);

  Future<Result<Project>> createProject({
    required String orgId,
    required String name,
    required String description,
  });

  Future<Result<Project>> updateProject({
    required String projectId,
    required String name,
    required String description,
  });

  /// [requestingUserId] is validated against org_members in the business
  /// logic layer — non-admins are rejected here regardless of what the UI
  /// allowed them to tap.
  Future<Result<void>> deleteProject({required String projectId, required String requestingUserId});
}

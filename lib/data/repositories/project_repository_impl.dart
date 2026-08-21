import 'dart:convert';

import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/storage/local_cache_service.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/mappers/entity_mappers.dart';
import 'package:flutter_application/data/models/project_model.dart';
import 'package:flutter_application/domain/entities/enums.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/project.dart';
import 'package:flutter_application/domain/repositories/project_repository.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl({required this.dataSource, required this.cache});

  final MockDataSource dataSource;
  final LocalCacheService cache;

  String _cacheKey(String orgId) => '${LocalCacheService.projectsCacheKey}_$orgId';

  @override
  Future<Result<OfflineAware<List<Project>>>> getProjects(String orgId) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final models = dataSource.getProjects(orgId);
      await cache.writeString(_cacheKey(orgId), jsonEncode(models.map((m) => m.toJson()).toList()));
      return Ok(OfflineAware(models.map((m) => m.toEntity()).toList()));
    } on OfflineException {
      final cached = await _readCachedProjects(orgId);
      if (cached != null) return Ok(OfflineAware(cached, isStale: true));
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } on ValidationException catch (e) {
      return Err(ValidationFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  Future<List<Project>?> _readCachedProjects(String orgId) async {
    final raw = await cache.readString(_cacheKey(orgId));
    if (raw == null) return null;
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => ProjectModel.fromJson(e as Map<String, dynamic>).toEntity())
        .toList();
  }

  @override
  Future<Result<Project>> getProjectById(String id) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      return Ok(dataSource.getProjectById(id).toEntity());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<ProjectTaskSummary>> getProjectTaskSummary(String projectId) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final tasks = dataSource.getTasksByProject(projectId);
      int todo = 0, inProgress = 0, review = 0, done = 0;
      for (final t in tasks) {
        switch (t.status) {
          case TaskStatus.todo:
            todo++;
          case TaskStatus.inProgress:
            inProgress++;
          case TaskStatus.review:
            review++;
          case TaskStatus.done:
            done++;
        }
      }
      return Ok(ProjectTaskSummary(todo: todo, inProgress: inProgress, review: review, done: done));
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<Project>> createProject({
    required String orgId,
    required String name,
    required String description,
  }) async {
    await dataSource.ensureLoaded();
    if (name.trim().isEmpty) {
      return const Err(ValidationFailure('Project name is required.'));
    }
    try {
      await dataSource.simulateNetwork();
      final created = dataSource.createProject(ProjectModel(
        id: '',
        orgId: orgId,
        name: name.trim(),
        description: description.trim(),
        taskCount: 0,
        status: 'active',
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ));
      return Ok(created.toEntity());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on ValidationException catch (e) {
      return Err(ValidationFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<Project>> updateProject({
    required String projectId,
    required String name,
    required String description,
  }) async {
    await dataSource.ensureLoaded();
    if (name.trim().isEmpty) {
      return const Err(ValidationFailure('Project name is required.'));
    }
    try {
      await dataSource.simulateNetwork();
      final existing = dataSource.getProjectById(projectId);
      final updated = dataSource.updateProject(
        existing.copyWith(name: name.trim(), description: description.trim()),
      );
      return Ok(updated.toEntity());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } on ValidationException catch (e) {
      return Err(ValidationFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> deleteProject({required String projectId, required String requestingUserId}) async {
    await dataSource.ensureLoaded();
    try {
      final project = dataSource.getProjectById(projectId);
      final isAdmin = dataSource.getOrgMembers().any(
            (m) => m.orgId == project.orgId && m.userId == requestingUserId && m.role == OrgRole.orgAdmin,
          );
      if (!isAdmin) {
        return const Err(UnauthorizedFailure('Only an organization admin can delete a project.'));
      }

      await dataSource.simulateNetwork();
      dataSource.deleteProject(projectId);
      return const Ok(null);
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}

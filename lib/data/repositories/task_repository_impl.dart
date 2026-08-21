import 'dart:convert';

import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/storage/local_cache_service.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/mappers/entity_mappers.dart';
import 'package:flutter_application/data/models/task_model.dart';
import 'package:flutter_application/domain/entities/offline_aware.dart';
import 'package:flutter_application/domain/entities/task.dart';
import 'package:flutter_application/domain/entities/task_filter.dart';
import 'package:flutter_application/domain/repositories/task_repository.dart';
import 'package:flutter_application/domain/services/task_filter_service.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({
    required this.dataSource,
    required this.cache,
    this.filterService = const TaskFilterService(),
  });

  final MockDataSource dataSource;
  final LocalCacheService cache;
  final TaskFilterService filterService;

  String _cacheKey(String projectId) => '${LocalCacheService.tasksCacheKeyPrefix}$projectId';

  @override
  Future<Result<OfflineAware<List<Task>>>> getTasksByProject(
    String projectId, {
    TaskFilter filter = const TaskFilter(),
  }) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final models = dataSource.getTasksByProject(projectId);
      await cache.writeString(_cacheKey(projectId), jsonEncode(models.map((m) => m.toJson()).toList()));
      final entities = models.map((m) => m.toEntity()).toList();
      return Ok(OfflineAware(filterService.apply(entities, filter)));
    } on OfflineException {
      final cached = await _readCachedTasks(projectId);
      if (cached != null) return Ok(OfflineAware(filterService.apply(cached, filter), isStale: true));
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } on NotFoundException catch (e) {
      return Err(NotFoundFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  Future<List<Task>?> _readCachedTasks(String projectId) async {
    final raw = await cache.readString(_cacheKey(projectId));
    if (raw == null) return null;
    final list = jsonDecode(raw) as List;
    return list.map((e) => TaskModel.fromJson(e as Map<String, dynamic>).toEntity()).toList();
  }

  @override
  Future<Result<Task>> getTaskById(String id) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      return Ok(dataSource.getTaskById(id).toEntity());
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
  Future<Result<Task>> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    required DateTime dueDate,
    String? assigneeId,
  }) async {
    await dataSource.ensureLoaded();
    if (title.trim().isEmpty) {
      return const Err(ValidationFailure('Task title is required.'));
    }
    try {
      await dataSource.simulateNetwork();
      final created = dataSource.createTask(TaskModel(
        id: '',
        projectId: projectId,
        title: title.trim(),
        description: description.trim(),
        status: TaskStatus.todo,
        priority: priority,
        assigneeId: assigneeId,
        dueDate: _dateOnly(dueDate),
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

  String _dateOnly(DateTime d) => d.toIso8601String().split('T').first;

  @override
  Future<Result<Task>> updateTask({
    required String taskId,
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
  }) async {
    await dataSource.ensureLoaded();
    if (title != null && title.trim().isEmpty) {
      return const Err(ValidationFailure('Task title cannot be empty.'));
    }
    try {
      await dataSource.simulateNetwork();
      final existing = dataSource.getTaskById(taskId);
      final updated = dataSource.updateTask(existing.copyWith(
        title: title?.trim(),
        description: description?.trim(),
        status: status,
        priority: priority,
        dueDate: dueDate != null ? _dateOnly(dueDate) : null,
      ));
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
  Future<Result<void>> deleteTask(String id) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      dataSource.deleteTask(id);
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

  @override
  Future<Result<Task>> assignUser({
    required String taskId,
    required String userId,
    required String requestingOrgId,
  }) async {
    await dataSource.ensureLoaded();
    try {
      final belongsToOrg = dataSource.getOrgMembers().any(
            (m) => m.orgId == requestingOrgId && m.userId == userId,
          );
      if (!belongsToOrg) {
        return const Err(ValidationFailure('That user does not belong to this organization.'));
      }

      await dataSource.simulateNetwork();
      final existing = dataSource.getTaskById(taskId);
      final updated = dataSource.updateTask(existing.copyWith(assigneeId: userId));
      return Ok(updated.toEntity());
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
  Future<Result<Task>> unassignUser(String taskId) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final existing = dataSource.getTaskById(taskId);
      final updated = dataSource.updateTask(existing.copyWith(assigneeId: null));
      return Ok(updated.toEntity());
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

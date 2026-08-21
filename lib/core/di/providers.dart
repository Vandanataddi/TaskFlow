import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application/core/network/network_simulator.dart';
import 'package:flutter_application/core/storage/local_cache_service.dart';
import 'package:flutter_application/core/storage/secure_storage_service.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/repositories/auth_repository_impl.dart';
import 'package:flutter_application/data/repositories/notification_repository_impl.dart';
import 'package:flutter_application/data/repositories/project_repository_impl.dart';
import 'package:flutter_application/data/repositories/task_repository_impl.dart';
import 'package:flutter_application/data/repositories/user_repository_impl.dart';
import 'package:flutter_application/domain/repositories/auth_repository.dart';
import 'package:flutter_application/domain/repositories/notification_repository.dart';
import 'package:flutter_application/domain/repositories/project_repository.dart';
import 'package:flutter_application/domain/repositories/task_repository.dart';
import 'package:flutter_application/domain/repositories/user_repository.dart';

/// Overridden in `main()` once `SharedPreferences.getInstance()` resolves,
/// so the rest of the dependency graph can treat it as synchronous.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden before use.');
});

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return FlutterSecureStorageService();
});

final localCacheServiceProvider = Provider<LocalCacheService>((ref) {
  return LocalCacheService(ref.watch(sharedPreferencesProvider));
});

final mockDataSourceProvider = Provider<MockDataSource>((ref) {
  return MockLocalDataSource();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    dataSource: ref.watch(mockDataSourceProvider),
    secureStorage: ref.watch(secureStorageServiceProvider),
  );
});

final projectRepositoryProvider = Provider<ProjectRepository>((ref) {
  return ProjectRepositoryImpl(
    dataSource: ref.watch(mockDataSourceProvider),
    cache: ref.watch(localCacheServiceProvider),
  );
});

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl(
    dataSource: ref.watch(mockDataSourceProvider),
    cache: ref.watch(localCacheServiceProvider),
  );
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(dataSource: ref.watch(mockDataSourceProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(dataSource: ref.watch(mockDataSourceProvider));
});

/// Debug "connectivity" toggle exposed on the Profile/Settings screen.
class ConnectivityController extends StateNotifier<bool> {
  ConnectivityController() : super(NetworkSimulator.instance.isOffline);

  void setOffline(bool offline) {
    NetworkSimulator.instance.isOffline = offline;
    state = offline;
  }

  void toggle() => setOffline(!state);
}

final connectivityProvider = StateNotifierProvider<ConnectivityController, bool>((ref) {
  return ConnectivityController();
});

/// Debug "simulate an error" toggle exposed on the Profile/Settings screen.
class ErrorSimulationController extends StateNotifier<SimulatedErrorMode> {
  ErrorSimulationController() : super(NetworkSimulator.instance.errorMode);

  void setMode(SimulatedErrorMode mode) {
    NetworkSimulator.instance.errorMode = mode;
    state = mode;
  }
}

final errorSimulationProvider = StateNotifierProvider<ErrorSimulationController, SimulatedErrorMode>((ref) {
  return ErrorSimulationController();
});

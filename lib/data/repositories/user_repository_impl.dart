import 'package:flutter_application/core/error/exceptions.dart';
import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/data/datasources/mock_local_data_source.dart';
import 'package:flutter_application/data/mappers/entity_mappers.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl({required this.dataSource});

  final MockDataSource dataSource;

  @override
  Future<Result<List<OrgMemberUser>>> getOrgMembers(String orgId) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final users = {for (final u in dataSource.getUsers()) u.id: u};
      final members = dataSource
          .getOrgMembers()
          .where((m) => m.orgId == orgId)
          .where((m) => users.containsKey(m.userId))
          .map((m) => OrgMemberUser(user: users[m.userId]!.toEntity(), role: m.role))
          .toList();
      return Ok(members);
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<AppUser>> getUserById(String id) async {
    await dataSource.ensureLoaded();
    try {
      await dataSource.simulateNetwork();
      final user = dataSource.getUsers().where((u) => u.id == id);
      if (user.isEmpty) return const Err(NotFoundFailure('User not found.'));
      return Ok(user.first.toEntity());
    } on OfflineException {
      return const Err(OfflineFailure());
    } on NetworkTimeoutException catch (e) {
      return Err(NetworkTimeoutFailure(e.message));
    } catch (_) {
      return const Err(UnknownFailure());
    }
  }
}

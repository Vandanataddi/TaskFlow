import 'package:flutter_application/core/error/failures.dart';
import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_user.dart';
import 'package:flutter_application/domain/repositories/user_repository.dart';

class FakeUserRepository implements UserRepository {
  FakeUserRepository({this.members = const []});

  final List<OrgMemberUser> members;

  @override
  Future<Result<List<OrgMemberUser>>> getOrgMembers(String orgId) async => Ok(members);

  @override
  Future<Result<AppUser>> getUserById(String id) async {
    final match = members.where((m) => m.user.id == id);
    if (match.isEmpty) return const Err(NotFoundFailure());
    return Ok(match.first.user);
  }
}

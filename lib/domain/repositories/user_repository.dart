import 'package:flutter_application/core/utils/result.dart';
import 'package:flutter_application/domain/entities/app_user.dart';

abstract class UserRepository {
  Future<Result<List<OrgMemberUser>>> getOrgMembers(String orgId);

  Future<Result<AppUser>> getUserById(String id);
}

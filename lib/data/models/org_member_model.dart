import 'package:flutter_application/domain/entities/enums.dart';

export 'package:flutter_application/domain/entities/enums.dart' show OrgRole;

class OrgMemberModel {
  final String orgId;
  final String userId;
  final OrgRole role;

  const OrgMemberModel({required this.orgId, required this.userId, required this.role});

  factory OrgMemberModel.fromJson(Map<String, dynamic> json) => OrgMemberModel(
        orgId: json['org_id'] as String,
        userId: json['user_id'] as String,
        role: orgRoleFromString(json['role'] as String),
      );

  Map<String, dynamic> toJson() => {
        'org_id': orgId,
        'user_id': userId,
        'role': orgRoleToString(role),
      };
}

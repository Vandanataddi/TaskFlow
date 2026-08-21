import 'package:flutter_application/domain/entities/enums.dart';

/// The authenticated session held in memory/riverpod state — derived from
/// the persisted [SessionTokens] plus the logged-in user's org/role.
class Session {
  final String userId;
  final String orgId;
  final OrgRole role;
  final String accessToken;
  final DateTime accessTokenExpiresAt;

  const Session({
    required this.userId,
    required this.orgId,
    required this.role,
    required this.accessToken,
    required this.accessTokenExpiresAt,
  });

  bool get isAdmin => role == OrgRole.orgAdmin;
  bool get isAccessTokenExpired => DateTime.now().isAfter(accessTokenExpiresAt);
}

import 'package:flutter_application/domain/entities/enums.dart';

class AppUser {
  final String id;
  final String name;
  final String email;
  final String avatarUrl;

  const AppUser({required this.id, required this.name, required this.email, required this.avatarUrl});
}

/// A user paired with their role within the current organization —
/// convenient for member pickers and admin lists.
class OrgMemberUser {
  final AppUser user;
  final OrgRole role;

  const OrgMemberUser({required this.user, required this.role});

  bool get isAdmin => role == OrgRole.orgAdmin;
}

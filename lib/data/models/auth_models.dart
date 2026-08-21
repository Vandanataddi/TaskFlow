import 'package:flutter_application/domain/entities/enums.dart';

/// One row of `auth_mock.test_credentials` — never surfaced directly to
/// widgets; only the repository/data-source layer reads this.
class TestCredentialModel {
  final String email;
  final String password;
  final String orgId;
  final OrgRole role;

  const TestCredentialModel({
    required this.email,
    required this.password,
    required this.orgId,
    required this.role,
  });

  factory TestCredentialModel.fromJson(Map<String, dynamic> json) => TestCredentialModel(
        email: json['email'] as String,
        password: json['password'] as String,
        orgId: json['org_id'] as String,
        role: orgRoleFromString(json['role'] as String),
      );
}

/// Shape of `auth_mock.mock_login_response` — the token template the mock
/// "login endpoint" returns on a credential match.
class MockLoginResponseTemplate {
  final String accessToken;
  final String refreshToken;
  final int accessTokenExpiresInSeconds;
  final int refreshTokenExpiresInSeconds;

  const MockLoginResponseTemplate({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresInSeconds,
    required this.refreshTokenExpiresInSeconds,
  });

  factory MockLoginResponseTemplate.fromJson(Map<String, dynamic> json) => MockLoginResponseTemplate(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String,
        accessTokenExpiresInSeconds: json['access_token_expires_in_seconds'] as int,
        refreshTokenExpiresInSeconds: json['refresh_token_expires_in_seconds'] as int,
      );
}

/// A concrete, per-session token pair with real expiry timestamps — this is
/// what actually gets persisted to secure storage, as opposed to the shared
/// static template above.
class SessionTokens {
  final String userId;
  final String accessToken;
  final String refreshToken;
  final DateTime accessTokenExpiresAt;
  final DateTime refreshTokenExpiresAt;

  const SessionTokens({
    required this.userId,
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.refreshTokenExpiresAt,
  });

  bool get isAccessTokenExpired => DateTime.now().isAfter(accessTokenExpiresAt);
  bool get isRefreshTokenExpired => DateTime.now().isAfter(refreshTokenExpiresAt);

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'access_token_expires_at': accessTokenExpiresAt.toIso8601String(),
        'refresh_token_expires_at': refreshTokenExpiresAt.toIso8601String(),
      };

  factory SessionTokens.fromJson(Map<String, dynamic> json) => SessionTokens(
        userId: json['user_id'] as String,
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String,
        accessTokenExpiresAt: DateTime.parse(json['access_token_expires_at'] as String),
        refreshTokenExpiresAt: DateTime.parse(json['refresh_token_expires_at'] as String),
      );

  SessionTokens copyWith({
    String? accessToken,
    DateTime? accessTokenExpiresAt,
  }) =>
      SessionTokens(
        userId: userId,
        accessToken: accessToken ?? this.accessToken,
        refreshToken: refreshToken,
        accessTokenExpiresAt: accessTokenExpiresAt ?? this.accessTokenExpiresAt,
        refreshTokenExpiresAt: refreshTokenExpiresAt,
      );
}

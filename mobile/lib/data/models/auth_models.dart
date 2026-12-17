class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
    required this.accountType,
  });

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final String accountType;

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
    tokenType: json['token_type'] as String? ?? 'bearer',
    expiresIn: (json['expires_in'] as num).toInt(),
    accountType: json['account_type'] as String,
  );
}

class SessionInfo {
  const SessionInfo({
    required this.userId,
    required this.accountType,
    required this.accountStatus,
    this.googleUid,
  });

  final String userId;
  final String accountType;
  final String accountStatus;
  final String? googleUid;

  factory SessionInfo.fromJson(Map<String, dynamic> json) => SessionInfo(
    userId: json['user_id'] as String,
    accountType: json['account_type'] as String,
    accountStatus: json['account_status'] as String,
    googleUid: json['google_uid'] as String?,
  );
}

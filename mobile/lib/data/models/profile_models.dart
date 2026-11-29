class Identity {
  const Identity({
    required this.userId,
    required this.accountType,
    required this.accountStatus,
    required this.email,
  });

  final String userId;
  final String accountType;
  final String accountStatus;
  final String email;

  factory Identity.fromJson(Map<String, dynamic> json) => Identity(
    userId: json['user_id'] as String,
    accountType: json['account_type'] as String,
    accountStatus: json['account_status'] as String,
    email: json['email'] as String,
  );
}

class TravelerProfile {
  const TravelerProfile({
    required this.fullName,
    this.homeWilayaCode,
    this.homeCity,
  });

  final String fullName;
  final String? homeWilayaCode;
  final String? homeCity;

  factory TravelerProfile.fromJson(Map<String, dynamic> json) =>
      TravelerProfile(
        fullName: json['full_name'] as String,
        homeWilayaCode: json['home_wilaya_code'] as String?,
        homeCity: json['home_city'] as String?,
      );
}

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
    this.firstNameLatin,
    this.lastNameLatin,
    this.firstNameArabic,
    this.lastNameArabic,
    this.homeWilayaCode,
    this.homeCity,
    this.phone,
    this.birthDate,
    this.avatarAssetId,
  });

  final String fullName;
  final String? firstNameLatin;
  final String? lastNameLatin;
  final String? firstNameArabic;
  final String? lastNameArabic;
  final String? homeWilayaCode;
  final String? homeCity;
  final String? phone;
  final DateTime? birthDate;
  final String? avatarAssetId;

  String localizedFullName(String languageCode) {
    final first = languageCode == 'ar' ? firstNameArabic : firstNameLatin;
    final last = languageCode == 'ar' ? lastNameArabic : lastNameLatin;
    if (first?.isNotEmpty == true && last?.isNotEmpty == true) {
      return '$first $last';
    }
    return fullName;
  }

  factory TravelerProfile.fromJson(Map<String, dynamic> json) =>
      TravelerProfile(
        fullName: json['full_name'] as String,
        firstNameLatin: json['first_name_latin'] as String?,
        lastNameLatin: json['last_name_latin'] as String?,
        firstNameArabic: json['first_name_arabic'] as String?,
        lastNameArabic: json['last_name_arabic'] as String?,
        homeWilayaCode: json['home_wilaya_code'] as String?,
        homeCity: json['home_city'] as String?,
        phone: json['phone_e164'] as String?,
        birthDate: DateTime.tryParse(json['date_of_birth'] as String? ?? ''),
        avatarAssetId: json['avatar_asset_id'] as String?,
      );
}

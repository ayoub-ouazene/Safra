enum RegistrationRole {
  traveler('traveler', '/register/traveler'),
  agency('agency_owner', '/register/agency');

  const RegistrationRole(this.accountType, this.formPath);
  final String accountType;
  final String formPath;

  static RegistrationRole parse(String value) =>
      values.firstWhere((role) => role.accountType == value);
}

enum RegistrationLife { pending, completed, cancelled, expired }

enum RegistrationDelivery { pending, accepted, failed, uncertain }

class RegistrationChallenge {
  const RegistrationChallenge({
    required this.id,
    required this.expiresAt,
    required this.resendAfter,
    required this.delivery,
  });

  final String id;
  final DateTime expiresAt;
  final DateTime resendAfter;
  final RegistrationDelivery delivery;

  bool get canVerify =>
      delivery == RegistrationDelivery.accepted ||
      delivery == RegistrationDelivery.uncertain;

  factory RegistrationChallenge.fromJson(Map<String, dynamic> json) =>
      RegistrationChallenge(
        id: json['challenge_id'] as String,
        expiresAt: DateTime.parse(json['expires_at'] as String),
        resendAfter: DateTime.parse(json['resend_after'] as String),
        delivery: RegistrationDelivery.values.byName(
          json['delivery_status'] as String,
        ),
      );
}

class RegistrationStatus {
  const RegistrationStatus({
    required this.id,
    required this.role,
    required this.life,
    required this.expiresAt,
    required this.resendAvailable,
    this.challenge,
  });

  final String id;
  final RegistrationRole role;
  final RegistrationLife life;
  final DateTime expiresAt;
  final RegistrationChallenge? challenge;
  final bool resendAvailable;

  factory RegistrationStatus.fromJson(Map<String, dynamic> json) =>
      RegistrationStatus(
        id: json['registration_id'] as String,
        role: RegistrationRole.parse(json['account_type'] as String),
        life: RegistrationLife.values.byName(json['state'] as String),
        expiresAt: DateTime.parse(json['expires_at'] as String),
        resendAvailable: json['resend_available'] as bool,
        challenge: switch (json['challenge']) {
          final Map<String, dynamic> value => RegistrationChallenge.fromJson(
            value,
          ),
          null => null,
          _ => throw const FormatException('Invalid registration challenge'),
        },
      );
}

class RegistrationStart {
  const RegistrationStart(this.status, this.credential);

  final RegistrationStatus status;
  final String credential;

  factory RegistrationStart.fromJson(Map<String, dynamic> json) {
    final credential = json['continuation_token'] as String;
    if (credential.isEmpty) {
      throw const FormatException('Missing continuation credential');
    }
    return RegistrationStart(RegistrationStatus.fromJson(json), credential);
  }
}

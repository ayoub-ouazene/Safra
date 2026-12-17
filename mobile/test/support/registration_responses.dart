Map<String, dynamic> registrationResponse({
  String role = 'traveler',
  String registrationId = 'registration',
  String? challenge = 'first',
  String state = 'pending',
  String delivery = 'accepted',
  bool started = false,
  bool resend = false,
  DateTime? now,
}) {
  final instant = now ?? DateTime.now();
  return {
    'registration_id': registrationId,
    'account_type': role,
    'state': state,
    'expires_at': instant.add(const Duration(minutes: 20)).toIso8601String(),
    'resend_available': resend,
    if (started) 'continuation_token': 'fixture-continuation',
    'challenge': challenge == null
        ? null
        : {
            'challenge_id': challenge,
            'expires_at': instant
                .add(const Duration(minutes: 10))
                .toIso8601String(),
            'resend_after': instant
                .add(Duration(seconds: resend ? 0 : 60))
                .toIso8601String(),
            'delivery_status': delivery,
          },
  };
}

Map<String, dynamic> registrationAuth(String role) => {
  'access_token': 'issued',
  'refresh_token': 'refresh',
  'account_type': role,
  'expires_in': 900,
};

/// Only known reminder destinations are accepted; payload URLs are never opened.
String? reminderNotificationPath(String role, Map<String, dynamic> data) {
  if (data['type'] != 'contextual_reminder') return null;
  final tripId = _uuid(data['trip_id']);
  final reservationId = _uuid(data['reservation_id']);
  return switch ((role, data['campaign_id'])) {
    ('agency', 'agency_pro_expiry') => '/agency/billing',
    ('agency', 'agency_checkin') when tripId != null =>
      '/agency/trips/$tripId/check-in',
    ('agency', 'agency_memories') when tripId != null =>
      '/agency/trips/$tripId/memories',
    ('traveler', 'traveler_ticket') when reservationId != null =>
      '/traveler/reservations/$reservationId/ticket',
    _ => null,
  };
}

String? _uuid(Object? value) =>
    value is String &&
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(value)
    ? value
    : null;

/// Inbox copy follows the current app language, even after a language change.
String? reminderNotificationText(
  Map<String, dynamic> data,
  String locale,
  String field,
) {
  final copies = data['localized_copy'];
  if (copies is! Map) return null;
  final selected = copies[locale] ?? copies['en'];
  if (selected is! Map) return null;
  final value = selected[field];
  return value is String && value.isNotEmpty ? value : null;
}

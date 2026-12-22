class AppNotification {
  const AppNotification({
    required this.id,
    required this.notificationType,
    required this.title,
    required this.body,
    required this.createdAt,
    this.relatedTripId,
    this.relatedReservationId,
    this.relatedAnnouncementId,
    this.readAt,
    this.data = const {},
  });

  final String id;
  final String notificationType;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? relatedTripId;
  final String? relatedReservationId;
  final String? relatedAnnouncementId;
  final DateTime? readAt;
  final Map<String, dynamic> data;

  bool get isRead => readAt != null;

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        notificationType: json['notification_type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        relatedTripId: json['related_trip_id'] as String?,
        relatedReservationId: json['related_reservation_id'] as String?,
        relatedAnnouncementId: json['related_announcement_id'] as String?,
        data: json['data_json'] as Map<String, dynamic>? ?? const {},
        readAt: json['read_at'] == null
            ? null
            : DateTime.parse(json['read_at'] as String),
      );
}

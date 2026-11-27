class TripAnnouncement {
  const TripAnnouncement({
    required this.id,
    required this.tripId,
    required this.title,
    required this.body,
    required this.isUrgent,
    required this.publishedAt,
  });

  final String id;
  final String tripId;
  final String title;
  final String body;
  final bool isUrgent;
  final DateTime publishedAt;

  factory TripAnnouncement.fromJson(Map<String, dynamic> json) =>
      TripAnnouncement(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        isUrgent: json['is_urgent'] as bool,
        publishedAt: DateTime.parse(json['published_at'] as String),
      );
}

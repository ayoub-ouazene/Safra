class ReservationListItem {
  const ReservationListItem({
    required this.id,
    required this.referenceCode,
    required this.tripId,
    required this.status,
    required this.seatCount,
    required this.submittedAt,
  });

  final String id;
  final String referenceCode;
  final String tripId;
  final String status;
  final int seatCount;
  final DateTime submittedAt;

  factory ReservationListItem.fromJson(Map<String, dynamic> json) =>
      ReservationListItem(
        id: json['id'] as String,
        referenceCode: json['reference_code'] as String,
        tripId: json['trip_id'] as String,
        status: json['status'] as String,
        seatCount: (json['seat_count'] as num).toInt(),
        submittedAt: DateTime.parse(json['submitted_at'] as String),
      );
}

class ReservationTripSummary {
  const ReservationTripSummary({
    required this.id,
    required this.title,
    required this.destinationCity,
    required this.startsAt,
    required this.endsAt,
  });

  final String id;
  final String title;
  final String destinationCity;
  final DateTime startsAt;
  final DateTime endsAt;

  factory ReservationTripSummary.fromJson(Map<String, dynamic> json) =>
      ReservationTripSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        destinationCity: json['destination_city'] as String,
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: DateTime.parse(json['ends_at'] as String),
      );
}

class ReservationParticipant {
  const ReservationParticipant({
    required this.fullName,
    required this.isPrimary,
  });

  final String fullName;
  final bool isPrimary;

  factory ReservationParticipant.fromJson(Map<String, dynamic> json) =>
      ReservationParticipant(
        fullName: json['full_name'] as String,
        isPrimary: json['is_primary'] as bool,
      );
}

class ReservationHistoryEntry {
  const ReservationHistoryEntry({
    required this.toStatus,
    required this.createdAt,
    this.reason,
  });

  final String toStatus;
  final DateTime createdAt;
  final String? reason;

  factory ReservationHistoryEntry.fromJson(Map<String, dynamic> json) =>
      ReservationHistoryEntry(
        toStatus: json['to_status'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        reason: json['reason'] as String?,
      );
}

class ReservationDetails {
  const ReservationDetails({
    required this.id,
    required this.referenceCode,
    required this.status,
    required this.seatCount,
    required this.submittedAt,
    required this.trip,
    required this.nextAction,
    this.participants = const [],
    this.statusHistory = const [],
  });

  final String id;
  final String referenceCode;
  final String status;
  final int seatCount;
  final DateTime submittedAt;
  final ReservationTripSummary trip;
  final String nextAction;
  final List<ReservationParticipant> participants;
  final List<ReservationHistoryEntry> statusHistory;

  factory ReservationDetails.fromJson(
    Map<String, dynamic> json,
  ) => ReservationDetails(
    id: json['id'] as String,
    referenceCode: json['reference_code'] as String,
    status: json['status'] as String,
    seatCount: (json['seat_count'] as num).toInt(),
    submittedAt: DateTime.parse(json['submitted_at'] as String),
    trip: ReservationTripSummary.fromJson(json['trip'] as Map<String, dynamic>),
    nextAction: json['next_action'] as String,
    participants: (json['participants'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              ReservationParticipant.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
    statusHistory: (json['status_history'] as List<dynamic>? ?? const [])
        .map(
          (item) =>
              ReservationHistoryEntry.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false),
  );
}

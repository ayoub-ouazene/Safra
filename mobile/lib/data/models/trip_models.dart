class Trip {
  const Trip({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryCode,
    required this.departureWilayaCode,
    required this.departureCity,
    required this.departureLocation,
    required this.destinationWilayaCode,
    required this.destinationCity,
    required this.destinationLocation,
    required this.startsAt,
    required this.endsAt,
    required this.durationDays,
    required this.pricePerPersonDzd,
    required this.capacity,
    required this.allowCompanions,
    required this.maxParticipantsPerReservation,
    required this.includedServices,
    required this.excludedServices,
    required this.scheduleDescription,
    required this.requirementsDescription,
    required this.status,
    required this.publishedAt,
  });

  final String id;
  final String title;
  final String description;
  final String categoryCode;
  final String departureWilayaCode;
  final String departureCity;
  final String departureLocation;
  final String destinationWilayaCode;
  final String destinationCity;
  final String destinationLocation;
  final DateTime startsAt;
  final DateTime endsAt;
  final int durationDays;
  final String pricePerPersonDzd;
  final int capacity;
  final bool allowCompanions;
  final int maxParticipantsPerReservation;
  final List<String> includedServices;
  final List<String> excludedServices;
  final String? scheduleDescription;
  final String? requirementsDescription;
  final String status;
  final DateTime? publishedAt;

  factory Trip.fromJson(Map<String, dynamic> json) => Trip(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    categoryCode: json['category_code'] as String,
    departureWilayaCode: json['departure_wilaya_code'] as String,
    departureCity: json['departure_city'] as String,
    departureLocation: json['departure_location'] as String,
    destinationWilayaCode: json['destination_wilaya_code'] as String,
    destinationCity: json['destination_city'] as String,
    destinationLocation: json['destination_location'] as String,
    startsAt: DateTime.parse(json['starts_at'] as String),
    endsAt: DateTime.parse(json['ends_at'] as String),
    durationDays: (json['duration_days'] as num).toInt(),
    pricePerPersonDzd: json['price_per_person_dzd'].toString(),
    capacity: (json['capacity'] as num).toInt(),
    allowCompanions: json['allow_companions'] as bool,
    maxParticipantsPerReservation:
        (json['max_participants_per_reservation'] as num).toInt(),
    includedServices: List<String>.from(
      json['included_services'] as List<dynamic>? ?? const [],
    ),
    excludedServices: List<String>.from(
      json['excluded_services'] as List<dynamic>? ?? const [],
    ),
    scheduleDescription: json['schedule_description'] as String?,
    requirementsDescription: json['requirements_description'] as String?,
    status: json['status'] as String,
    publishedAt: json['published_at'] == null
        ? null
        : DateTime.parse(json['published_at'] as String),
  );
}

class TripSearchResult {
  const TripSearchResult({
    required this.trip,
    required this.confirmedSeats,
    required this.availableSeats,
    required this.agencyName,
    required this.agencyVerificationStatus,
  });

  final Trip trip;
  final int confirmedSeats;
  final int availableSeats;
  final String agencyName;
  final String agencyVerificationStatus;

  factory TripSearchResult.fromJson(Map<String, dynamic> json) =>
      TripSearchResult(
        trip: Trip.fromJson(json['trip'] as Map<String, dynamic>),
        confirmedSeats: (json['confirmed_seats'] as num).toInt(),
        availableSeats: (json['available_seats'] as num).toInt(),
        agencyName: json['agency_name'] as String,
        agencyVerificationStatus: json['agency_verification_status'] as String,
      );
}

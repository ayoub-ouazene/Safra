import 'trip_coordinates.dart';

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
    this.departureCoordinates,
    this.destinationCoordinates,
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
    this.agencyName,
    this.agencyId,
    this.agencyLogoUrl,
    this.agencyContactPhone,
    this.agencyVerificationStatus,
    this.confirmedSeats,
    this.availableSeats,
    this.media = const [],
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
  final TripCoordinates? departureCoordinates;
  final TripCoordinates? destinationCoordinates;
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
  final String? agencyName;
  final String? agencyId;
  final String? agencyLogoUrl;
  final String? agencyContactPhone;
  final String? agencyVerificationStatus;
  final int? confirmedSeats;
  final int? availableSeats;
  final List<TripMediaItem> media;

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
    departureCoordinates: readTripCoordinates(json, 'departure'),
    destinationCoordinates: readTripCoordinates(json, 'destination'),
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
    agencyName:
        (json['agency'] as Map<String, dynamic>?)?['name'] as String? ??
        json['agency_name'] as String?,
    agencyId:
        (json['agency'] as Map<String, dynamic>?)?['id'] as String? ??
        json['agency_id'] as String?,
    agencyLogoUrl:
        (json['agency'] as Map<String, dynamic>?)?['logo_url'] as String?,
    agencyContactPhone:
        (json['agency'] as Map<String, dynamic>?)?['contact_phone_e164']
            as String?,
    agencyVerificationStatus:
        (json['agency'] as Map<String, dynamic>?)?['verification_status']
            as String? ??
        json['agency_verification_status'] as String?,
    confirmedSeats: (json['confirmed_seats'] as num?)?.toInt(),
    availableSeats: (json['available_seats'] as num?)?.toInt(),
    media: (json['media'] as List<dynamic>? ?? const [])
        .map((item) => TripMediaItem.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
  );
}

class TripMediaItem {
  const TripMediaItem({
    required this.fileId,
    required this.url,
    required this.isCover,
    this.altText,
  });

  final String fileId;
  final String url;
  final bool isCover;
  final String? altText;

  factory TripMediaItem.fromJson(Map<String, dynamic> json) => TripMediaItem(
    fileId: json['file_id'] as String,
    url: json['url'] as String,
    isCover: json['is_cover'] as bool,
    altText: json['alt_text'] as String?,
  );
}

class TripSearchResult {
  const TripSearchResult({
    required this.trip,
    required this.confirmedSeats,
    required this.availableSeats,
    required this.agencyName,
    required this.agencyVerificationStatus,
    this.coverImageUrl,
    this.distanceKm,
  });

  final Trip trip;
  final String? coverImageUrl;
  final double? distanceKm;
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
        coverImageUrl: json['cover_image_url'] as String?,
        distanceKm: (json['distance_km'] as num?)?.toDouble(),
      );
}

class TripSearchPage {
  const TripSearchPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
    required this.hasMore,
    this.minPriceDzd,
    this.maxPriceDzd,
  });

  final List<TripSearchResult> items;
  final int total;
  final int limit;
  final int offset;
  final bool hasMore;
  final String? minPriceDzd;
  final String? maxPriceDzd;

  factory TripSearchPage.fromJson(Map<String, dynamic> json) => TripSearchPage(
    items: (json['items'] as List<dynamic>)
        .map((item) => TripSearchResult.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
    total: (json['total'] as num).toInt(),
    limit: (json['limit'] as num).toInt(),
    offset: (json['offset'] as num).toInt(),
    hasMore: json['has_more'] as bool,
    minPriceDzd: json['min_price_dzd']?.toString(),
    maxPriceDzd: json['max_price_dzd']?.toString(),
  );
}

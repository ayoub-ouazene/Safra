class TripHistoryItem {
  const TripHistoryItem({
    required this.reservationId,
    required this.tripId,
    required this.title,
    required this.description,
    required this.startsAt,
    required this.endsAt,
    required this.departureCity,
    required this.departureLocation,
    required this.destinationCity,
    required this.destinationLocation,
    required this.pricePerPersonDzd,
    required this.agencyName,
    required this.hasMemories,
    this.canReview = false,
    this.coverUrl,
    this.agencyId,
    this.agencyLogoUrl,
  });

  factory TripHistoryItem.fromJson(Map<String, dynamic> json) =>
      TripHistoryItem(
        reservationId: json['reservation_id'] as String,
        tripId: json['trip_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: DateTime.parse(json['ends_at'] as String),
        departureCity: json['departure_city'] as String,
        departureLocation: json['departure_location'] as String,
        destinationCity: json['destination_city'] as String,
        destinationLocation: json['destination_location'] as String,
        pricePerPersonDzd: json['price_per_person_dzd'].toString(),
        agencyName: json['agency_name'] as String,
        hasMemories: json['has_memories'] as bool,
        canReview: json['can_review'] == true,
        coverUrl: json['cover_image_url'] as String?,
        agencyId: json['agency_id'] as String?,
        agencyLogoUrl: json['agency_logo_url'] as String?,
      );

  final String reservationId;
  final String tripId;
  final String title;
  final String description;
  final DateTime startsAt;
  final DateTime endsAt;
  final String departureCity;
  final String departureLocation;
  final String destinationCity;
  final String destinationLocation;
  final String pricePerPersonDzd;
  final String agencyName;
  final bool hasMemories;
  final bool canReview;
  final String? coverUrl;
  final String? agencyId;
  final String? agencyLogoUrl;
}

class TripHistoryPage {
  const TripHistoryPage({
    required this.items,
    required this.total,
    required this.hasMore,
    required this.offset,
  });

  factory TripHistoryPage.fromJson(Map<String, dynamic> json) =>
      TripHistoryPage(
        items: (json['items'] as List<dynamic>)
            .map(
              (item) => TripHistoryItem.fromJson(item as Map<String, dynamic>),
            )
            .toList(growable: false),
        total: (json['total'] as num).toInt(),
        hasMore: json['has_more'] as bool,
        offset: (json['offset'] as num).toInt(),
      );

  final List<TripHistoryItem> items;
  final int total;
  final bool hasMore;
  final int offset;
}

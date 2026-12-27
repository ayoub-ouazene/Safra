import '../../data/models/reservation_models.dart';
import '../../data/models/trip_coordinates.dart';

typedef AgencyActivity = ({
  int pending,
  int confirmedSeats,
  List<AgencyReservation> recent,
});

class AgencyProfile {
  const AgencyProfile({
    required this.id,
    required this.name,
    required this.phone,
    required this.verificationStatus,
    this.planTier = 'simple',
    this.planExpiresAt,
    this.reviewNote,
    this.verificationRemindersDismissed = false,
    this.ownerFirstNameLatin,
    this.ownerLastNameLatin,
    this.ownerFirstNameArabic,
    this.ownerLastNameArabic,
    this.ownerDateOfBirth,
    this.email,
    this.wilayaCode,
    this.city,
    this.address,
    this.description,
    this.website,
    this.facebookUrl,
    this.instagramUrl,
    this.logoAssetId,
  });

  factory AgencyProfile.fromJson(Map<String, dynamic> json) => AgencyProfile(
    id: json['agency_id'] as String,
    name: json['agency_name'] as String,
    phone: json['contact_phone_e164'] as String,
    verificationStatus: json['verification_status'] as String,
    reviewNote: json['review_note'] as String?,
    planTier: json['plan_tier'] as String? ?? 'simple',
    planExpiresAt: DateTime.tryParse(json['plan_expires_at'] as String? ?? ''),
    verificationRemindersDismissed:
        json['verification_reminders_dismissed'] as bool? ?? false,
    ownerFirstNameLatin: json['owner_first_name_latin'] as String?,
    ownerLastNameLatin: json['owner_last_name_latin'] as String?,
    ownerFirstNameArabic: json['owner_first_name_arabic'] as String?,
    ownerLastNameArabic: json['owner_last_name_arabic'] as String?,
    ownerDateOfBirth: DateTime.tryParse(
      json['owner_date_of_birth'] as String? ?? '',
    ),
    email: json['contact_email'] as String?,
    wilayaCode: json['wilaya_code'] as String?,
    city: json['city'] as String?,
    address: json['address_text'] as String?,
    description: json['description'] as String?,
    website: json['website_url'] as String?,
    facebookUrl: json['facebook_url'] as String?,
    instagramUrl: json['instagram_url'] as String?,
    logoAssetId: json['logo_asset_id'] as String?,
  );

  final String id;
  final String name;
  final String phone;
  final String verificationStatus;
  final String? reviewNote;
  final String planTier;
  final DateTime? planExpiresAt;
  bool get hasActivePro =>
      planTier == 'pro' &&
      (planExpiresAt == null || planExpiresAt!.isAfter(DateTime.now()));
  final bool verificationRemindersDismissed;
  final String? ownerFirstNameLatin;
  final String? ownerLastNameLatin;
  final String? ownerFirstNameArabic;
  final String? ownerLastNameArabic;
  final DateTime? ownerDateOfBirth;

  String? ownerName(String languageCode) {
    final first = languageCode == 'ar'
        ? ownerFirstNameArabic
        : ownerFirstNameLatin;
    final last = languageCode == 'ar'
        ? ownerLastNameArabic
        : ownerLastNameLatin;
    if (first?.isNotEmpty == true && last?.isNotEmpty == true) {
      return '$first $last';
    }
    return null;
  }

  final String? email;
  final String? wilayaCode;
  final String? city;
  final String? address;
  final String? description;
  final String? website;
  final String? facebookUrl;
  final String? instagramUrl;
  final String? logoAssetId;
}

class AgencyTrip {
  const AgencyTrip({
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
    required this.capacity,
    required this.allowCompanions,
    required this.maxParticipantsPerReservation,
    required this.includedServices,
    required this.excludedServices,
    required this.status,
    required this.price,
    this.scheduleDescription,
    this.requirementsDescription,
    this.publishedAt,
    this.coverImageUrl,
    this.canDelete = false,
  });

  factory AgencyTrip.fromJson(Map<String, dynamic> json) {
    final unscheduled =
        json['starts_at'] == null &&
        json['ends_at'] == null &&
        const {'draft', 'cancelled'}.contains(json['status']);
    return AgencyTrip(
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
      startsAt: unscheduled
          ? null
          : DateTime.parse(json['starts_at'] as String),
      endsAt: unscheduled ? null : DateTime.parse(json['ends_at'] as String),
      durationDays: json['duration_days'] as int,
      capacity: json['capacity'] as int,
      allowCompanions: json['allow_companions'] as bool,
      maxParticipantsPerReservation:
          json['max_participants_per_reservation'] as int,
      includedServices: _stringList(json['included_services']),
      excludedServices: _stringList(json['excluded_services']),
      status: json['status'] as String,
      price: json['price_per_person_dzd'].toString(),
      scheduleDescription: json['schedule_description'] as String?,
      requirementsDescription: json['requirements_description'] as String?,
      publishedAt: json['published_at'] == null
          ? null
          : DateTime.parse(json['published_at'] as String),
      canDelete: json['can_delete'] == true,
      coverImageUrl: json['cover_image_url'] as String?,
    );
  }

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
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int durationDays;
  final int capacity;
  final bool allowCompanions;
  final int maxParticipantsPerReservation;
  final List<String> includedServices;
  final List<String> excludedServices;
  final String status;
  final String price;
  final String? scheduleDescription;
  final String? requirementsDescription;
  final DateTime? publishedAt;
  final String? coverImageUrl;
  final bool canDelete;
}

class AgencyPublishedTripDetails {
  const AgencyPublishedTripDetails(
    this.trip,
    this.revision,
    this.operationsLocked, [
    this.cover,
  ]);

  factory AgencyPublishedTripDetails.fromJson(Map<String, dynamic> json) =>
      AgencyPublishedTripDetails(
        AgencyTrip.fromJson(json['trip'] as Map<String, dynamic>),
        json['revision'] as String,
        json['operations_locked'] as bool,
        switch (json['cover']) {
          {'file_id': final String id, 'url': final String url} =>
            AgencyTripCover(id, url),
          _ => null,
        },
      );

  final AgencyTrip trip;
  final String revision;
  final bool operationsLocked;
  final AgencyTripCover? cover;
}

class AgencyReservation {
  const AgencyReservation({
    required this.id,
    required this.referenceCode,
    required this.status,
    required this.seatCount,
    required this.submittedAt,
    required this.tripId,
    this.bookerUserId,
    this.nextAction,
    this.tripTitle,
    this.primaryName,
    this.primaryAvatarAssetId,
    this.participants = const [],
    this.statusHistory = const [],
    this.answers = const [],
    this.questionLabels = const {},
    this.ageQuestionIds = const {},
  });

  factory AgencyReservation.fromListJson(Map<String, dynamic> json) =>
      AgencyReservation(
        id: json['id'] as String,
        referenceCode: json['reference_code'] as String,
        status: json['status'] as String,
        seatCount: json['seat_count'] as int,
        submittedAt: DateTime.parse(json['submitted_at'] as String),
        tripId: json['trip_id'] as String,
        bookerUserId: json['booker_user_id'] as String?,
        primaryName: json['primary_name'] as String?,
        tripTitle: json['trip_title'] as String?,
      );

  factory AgencyReservation.fromDetailJson(Map<String, dynamic> json) {
    final trip = json['trip'] as Map<String, dynamic>;
    return AgencyReservation(
      id: json['id'] as String,
      referenceCode: json['reference_code'] as String,
      status: json['status'] as String,
      seatCount: json['seat_count'] as int,
      submittedAt: DateTime.parse(json['submitted_at'] as String),
      tripId: trip['id'] as String,
      tripTitle: trip['title'] as String?,
      nextAction: json['next_action'] as String?,
      primaryAvatarAssetId: json['primary_avatar_asset_id'] as String?,
      participants: (json['participants'] as List<dynamic>? ?? [])
          .map(
            (item) => AgencyParticipant.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      answers: [
        for (final answer in json['answers'] ?? [])
          ReservationAnswer.fromJson(answer),
      ],
      questionLabels: {
        for (final field in json['form']?['fields'] ?? [])
          field['id'] as String: field['label'] as String,
      },
      ageQuestionIds: {
        for (final field in json['form']?['fields'] ?? [])
          if (field['display_as_age'] == true) field['id'] as String,
      },
      statusHistory: (json['status_history'] as List<dynamic>? ?? [])
          .map(
            (item) =>
                AgencyStatusHistory.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  final String id;
  final String referenceCode;
  final String status;
  final int seatCount;
  final DateTime submittedAt;
  final String tripId;
  final String? bookerUserId;
  final String? nextAction;
  final String? tripTitle;
  final String? primaryName;
  final String? primaryAvatarAssetId;
  final List<AgencyParticipant> participants;
  final List<AgencyStatusHistory> statusHistory;
  final List<ReservationAnswer> answers;
  final Map<String, String> questionLabels;
  final Set<String> ageQuestionIds;
}

extension AgencyReservationOccupancy on Iterable<AgencyReservation> {
  int get occupiedSeats => where(
    (reservation) => const {
      'confirmed',
      'cancellation_requested',
    }.contains(reservation.status),
  ).fold(0, (total, reservation) => total + reservation.seatCount);
}

class AgencyParticipant {
  const AgencyParticipant({
    required this.id,
    required this.order,
    required this.isPrimary,
    required this.fullName,
    this.phone,
  });

  factory AgencyParticipant.fromJson(Map<String, dynamic> json) =>
      AgencyParticipant(
        id: json['id'] as String,
        order: json['participant_order'] as int,
        isPrimary: json['is_primary'] as bool,
        fullName: json['full_name'] as String,
        phone: json['phone_e164'] as String?,
      );

  final String id;
  final int order;
  final bool isPrimary;
  final String fullName;
  final String? phone;
}

class AgencyStatusHistory {
  const AgencyStatusHistory({
    required this.status,
    required this.createdAt,
    this.fromStatus,
    this.reason,
  });

  factory AgencyStatusHistory.fromJson(Map<String, dynamic> json) =>
      AgencyStatusHistory(
        fromStatus: json['from_status'] as String?,
        status: json['to_status'] as String,
        reason: json['reason'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  final String? fromStatus;
  final String status;
  final String? reason;
  final DateTime createdAt;
}

class AgencyForm {
  const AgencyForm({
    this.id,
    required this.tripId,
    required this.versionNumber,
    required this.title,
    required this.instructions,
    required this.versionStatus,
    required this.isCurrent,
    required this.fields,
    this.publishedAt,
    this.revision,
    this.hasPublishedVersion,
  });

  factory AgencyForm.fromJson(Map<String, dynamic> json) => AgencyForm(
    revision: json['revision'] as String?,
    id: json['id'] as String?,
    tripId: json['trip_id'] as String,
    versionNumber: json['version_number'] as int,
    title: json['title'] as String,
    instructions: json['instructions'] as String?,
    versionStatus: json['version_status'] as String,
    isCurrent: json['is_current'] as bool,
    hasPublishedVersion: json['has_published_version'] as bool?,
    publishedAt: json['published_at'] == null
        ? null
        : DateTime.parse(json['published_at'] as String),
    fields: (json['fields'] as List<dynamic>? ?? [])
        .map((item) => AgencyFormField.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final String? id;
  final String tripId;
  final String? revision;
  final int versionNumber;
  final String title;
  final String? instructions;
  final String versionStatus;
  final bool isCurrent;
  final bool? hasPublishedVersion;
  final DateTime? publishedAt;
  final List<AgencyFormField> fields;
}

class AgencyFormField {
  const AgencyFormField({
    this.id,
    this.formVersionId,
    required this.fieldKey,
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.isRequired,
    required this.options,
    required this.validation,
    required this.sortOrder,
    required this.isActive,
    this.helpText,
    this.placeholder,
    this.allowedMimeTypes = const [],
    this.maxFileCount,
  });

  factory AgencyFormField.fromJson(Map<String, dynamic> json) =>
      AgencyFormField(
        id: json['id'] as String?,
        formVersionId: json['form_version_id'] as String?,
        fieldKey: json['field_key'] as String,
        label: json['label'] as String,
        helpText: json['help_text'] as String?,
        placeholder: json['placeholder'] as String?,
        fieldType: json['field_type'] as String,
        answerScope: json['answer_scope'] as String,
        isRequired: json['is_required'] as bool,
        options: json['options_json'] ?? const [],
        validation: json['validation_json'] is Map
            ? Map<String, dynamic>.from(json['validation_json'] as Map)
            : const {},
        allowedMimeTypes: _stringList(json['allowed_mime_types']),
        maxFileCount: json['max_file_count'] as int?,
        sortOrder: json['sort_order'] as int,
        isActive: json['is_active'] as bool,
      );

  final String? id;
  final String? formVersionId;
  final String fieldKey;
  final String label;
  final String? helpText;
  final String? placeholder;
  final String fieldType;
  final String answerScope;
  final bool isRequired;
  final Object options;
  final Map<String, dynamic> validation;
  final List<String> allowedMimeTypes;
  final int? maxFileCount;
  final int sortOrder;
  final bool isActive;
}

class AgencyAnnouncement {
  const AgencyAnnouncement({
    required this.id,
    required this.tripId,
    required this.title,
    required this.body,
    required this.isUrgent,
    required this.status,
    required this.publishedAt,
  });

  factory AgencyAnnouncement.fromJson(Map<String, dynamic> json) =>
      AgencyAnnouncement(
        id: json['id'] as String,
        tripId: json['trip_id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        isUrgent: json['is_urgent'] as bool,
        status: json['announcement_status'] as String,
        publishedAt: DateTime.parse(json['published_at'] as String),
      );

  final String id;
  final String tripId;
  final String title;
  final String body;
  final bool isUrgent;
  final String status;
  final DateTime publishedAt;
}

class AgencyRosterParticipant {
  const AgencyRosterParticipant({
    required this.reservationId,
    required this.referenceCode,
    required this.participantId,
    required this.order,
    required this.isPrimary,
    required this.fullName,
    this.avatarAssetId,
    this.phone,
    this.email,
  });

  factory AgencyRosterParticipant.fromJson(Map<String, dynamic> json) =>
      AgencyRosterParticipant(
        reservationId: json['reservation_id'] as String,
        referenceCode: json['reservation_reference_code'] as String,
        participantId: json['participant_id'] as String,
        order: json['participant_order'] as int,
        isPrimary: json['is_primary'] as bool,
        fullName: json['full_name'] as String,
        avatarAssetId: json['avatar_asset_id'] as String?,
        phone: json['phone_e164'] as String?,
        email: json['email'] as String?,
      );

  final String reservationId;
  final String referenceCode;
  final String participantId;
  final int order;
  final bool isPrimary;
  final String fullName;
  final String? avatarAssetId;
  final String? phone;
  final String? email;
}

class AgencyUploadAuthorization {
  const AgencyUploadAuthorization({
    required this.uploadUrl,
    required this.publicId,
    required this.signature,
    required this.timestamp,
    required this.apiKey,
    required this.resourceType,
    required this.deliveryType,
    required this.folder,
    required this.idempotencyKey,
  });

  factory AgencyUploadAuthorization.fromJson(
    Map<String, dynamic> json, {
    required String idempotencyKey,
  }) => AgencyUploadAuthorization(
    uploadUrl: json['upload_url'] as String,
    publicId: json['public_id'] as String,
    signature: json['signature'] as String,
    timestamp: json['timestamp'] as int,
    apiKey: json['api_key'] as String,
    resourceType: json['resource_type'] as String,
    deliveryType: json['delivery_type'] as String,
    folder: json['folder'] as String,
    idempotencyKey: idempotencyKey,
  );

  final String uploadUrl;
  final String publicId;
  final String signature;
  final int timestamp;
  final String apiKey;
  final String resourceType;
  final String deliveryType;
  final String folder;
  final String idempotencyKey;

  String get uploadPublicId {
    if (folder.isEmpty) return publicId;
    final prefix = '$folder/';
    return publicId.startsWith(prefix)
        ? publicId.substring(prefix.length)
        : publicId;
  }
}

class AgencyTripCover {
  const AgencyTripCover(this.fileId, this.url);
  final String fileId;
  final String url;
}

class AgencyImageUpload {
  const AgencyImageUpload({
    required this.fileId,
    required this.url,
    required this.publicId,
    required this.purpose,
    required this.mimeType,
    required this.sizeBytes,
    required this.visibility,
    this.widthPx,
    this.heightPx,
    this.formatName,
  });

  factory AgencyImageUpload.fromJson(Map<String, dynamic> json) =>
      AgencyImageUpload(
        fileId: json['file_id'] as String,
        url: json['url'] as String,
        publicId: json['public_id'] as String,
        purpose: json['purpose'] as String,
        mimeType: json['mime_type'] as String,
        sizeBytes: json['size_bytes'] as int,
        visibility: json['visibility'] as String,
        widthPx: json['width_px'] as int?,
        heightPx: json['height_px'] as int?,
        formatName: json['format_name'] as String?,
      );

  final String fileId;
  final String url;
  final String publicId;
  final String purpose;
  final String mimeType;
  final int sizeBytes;
  final String visibility;
  final int? widthPx;
  final int? heightPx;
  final String? formatName;
}

class AgencyDashboardData {
  const AgencyDashboardData({
    required this.profile,
    required this.trips,
    required this.reservations,
  });

  final AgencyProfile profile;
  final List<AgencyTrip> trips;
  final List<AgencyReservation> reservations;

  int get pendingRequests => reservations
      .where((reservation) => reservation.status == 'pending_review')
      .length;

  int get confirmedSeats => reservations
      .where((reservation) => reservation.status == 'confirmed')
      .fold(0, (total, reservation) => total + reservation.seatCount);
}

class AgencyReservationQuery {
  const AgencyReservationQuery(this.tripId, [this.status]);

  final String tripId;
  final String? status;

  @override
  bool operator ==(Object other) =>
      other is AgencyReservationQuery &&
      other.tripId == tripId &&
      other.status == status;

  @override
  int get hashCode => Object.hash(tripId, status);
}

List<String> _stringList(Object? value) =>
    value is List ? value.map((item) => item.toString()).toList() : const [];

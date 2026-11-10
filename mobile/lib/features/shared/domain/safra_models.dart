import 'package:flutter/foundation.dart';

enum VerificationStatus { unverified, verified }

enum TripStatus { draft, published, cancelled, completed, archived }

enum FormVersionStatus { draft, published, disabled }

enum FormFieldType {
  text,
  textarea,
  number,
  phone,
  email,
  date,
  singleChoice,
  multipleChoice,
  boolean,
  file,
}

enum AnswerScope { booking, participant }

enum ReservationStatus {
  pendingReview,
  confirmed,
  rejected,
  waitlisted,
  cancelledByTraveler,
  cancelledByAgency,
}

enum NotificationPushStatus { queued, sent, failed, skipped }

String _v(Object? x) {
  final value = x.toString().split('.').last;
  return value.replaceAllMapped(
    RegExp(r'[A-Z]'),
    (m) => '_${m.group(0)!.toLowerCase()}',
  );
}

T _e<T>(String? x, List<T> values) => values.firstWhere((v) => _v(v) == x);

@immutable
class TripLocation {
  const TripLocation({
    required this.wilayaCode,
    required this.city,
    required this.location,
  });
  final String wilayaCode, city, location;
  Map<String, dynamic> toJson() => {
    'wilaya_code': wilayaCode,
    'city': city,
    'location': location,
  };
  factory TripLocation.fromJson(Map<String, dynamic> j) => TripLocation(
    wilayaCode: j['wilaya_code'] as String,
    city: j['city'] as String,
    location: j['location'] as String,
  );
}

@immutable
class AgencySummary {
  const AgencySummary({
    required this.id,
    required this.name,
    required this.verificationStatus,
    this.description,
    this.logoUrl,
    this.contactPhone,
  });
  final String id, name;
  final VerificationStatus verificationStatus;
  final String? description, logoUrl, contactPhone;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'verification_status': _v(verificationStatus),
    'description': description,
    'logo_url': logoUrl,
    'contact_phone_e164': contactPhone,
  };
  factory AgencySummary.fromJson(Map<String, dynamic> j) => AgencySummary(
    id: j['id'] as String,
    name: j['name'] as String,
    verificationStatus: _e(
      j['verification_status'] as String?,
      VerificationStatus.values,
    ),
    description: j['description'] as String?,
    logoUrl: j['logo_url'] as String?,
    contactPhone: j['contact_phone_e164'] as String?,
  );
}

@immutable
class TripMedia {
  const TripMedia({
    required this.id,
    required this.url,
    required this.isCover,
    this.altText,
  });
  final String id, url;
  final bool isCover;
  final String? altText;
  Map<String, dynamic> toJson() => {
    'id': id,
    'url': url,
    'is_cover': isCover,
    'alt_text': altText,
  };
  factory TripMedia.fromJson(Map<String, dynamic> j) => TripMedia(
    id: j['id'] as String,
    url: j['url'] as String,
    isCover: j['is_cover'] as bool,
    altText: j['alt_text'] as String?,
  );
}

@immutable
class TripSummary {
  const TripSummary({
    required this.id,
    required this.title,
    required this.categoryCode,
    required this.departure,
    required this.destination,
    required this.startsAt,
    required this.endsAt,
    required this.durationDays,
    required this.pricePerPersonDzd,
    required this.capacity,
    required this.confirmedSeats,
    required this.availableSeats,
    required this.agency,
    this.coverImage,
    this.status = TripStatus.published,
  });
  final String id, title, categoryCode;
  final TripLocation departure, destination;
  final DateTime startsAt, endsAt;
  final int durationDays, capacity, confirmedSeats, availableSeats;
  final double pricePerPersonDzd;
  final AgencySummary agency;
  final TripMedia? coverImage;
  final TripStatus status;
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'category_code': categoryCode,
    'departure': departure.toJson(),
    'destination': destination.toJson(),
    'starts_at': startsAt.toUtc().toIso8601String(),
    'ends_at': endsAt.toUtc().toIso8601String(),
    'duration_days': durationDays,
    'price_per_person_dzd': pricePerPersonDzd.toStringAsFixed(2),
    'capacity': capacity,
    'confirmed_seats': confirmedSeats,
    'available_seats': availableSeats,
    'agency': agency.toJson(),
    'cover_image': coverImage?.toJson(),
    'status': _v(status),
  };
  factory TripSummary.fromJson(Map<String, dynamic> j) => TripSummary(
    id: j['id'] as String,
    title: j['title'] as String,
    categoryCode: j['category_code'] as String,
    departure: TripLocation.fromJson(
      Map<String, dynamic>.from(j['departure'] as Map),
    ),
    destination: TripLocation.fromJson(
      Map<String, dynamic>.from(j['destination'] as Map),
    ),
    startsAt: DateTime.parse(j['starts_at'] as String),
    endsAt: DateTime.parse(j['ends_at'] as String),
    durationDays: j['duration_days'] as int,
    pricePerPersonDzd: double.parse(j['price_per_person_dzd'].toString()),
    capacity: j['capacity'] as int,
    confirmedSeats: j['confirmed_seats'] as int,
    availableSeats: j['available_seats'] as int,
    agency: AgencySummary.fromJson(
      Map<String, dynamic>.from(j['agency'] as Map),
    ),
    coverImage: j['cover_image'] == null
        ? null
        : TripMedia.fromJson(
            Map<String, dynamic>.from(j['cover_image'] as Map),
          ),
    status: _e(j['status'] as String? ?? 'published', TripStatus.values),
  );
}

@immutable
class TripDetail extends TripSummary {
  const TripDetail({
    required super.id,
    required super.title,
    required super.categoryCode,
    required super.departure,
    required super.destination,
    required super.startsAt,
    required super.endsAt,
    required super.durationDays,
    required super.pricePerPersonDzd,
    required super.capacity,
    required super.confirmedSeats,
    required super.availableSeats,
    required super.agency,
    super.coverImage,
    super.status,
    required this.description,
    required this.media,
    required this.includedServices,
    required this.excludedServices,
    this.scheduleDescription,
    this.requirementsDescription,
    this.allowCompanions = false,
    this.maxParticipantsPerReservation = 1,
  });
  final String description;
  final List<TripMedia> media;
  final List<String> includedServices, excludedServices;
  final String? scheduleDescription, requirementsDescription;
  final bool allowCompanions;
  final int maxParticipantsPerReservation;
  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'description': description,
    'media': media.map((x) => x.toJson()).toList(),
    'included_services': includedServices,
    'excluded_services': excludedServices,
    'schedule_description': scheduleDescription,
    'requirements_description': requirementsDescription,
    'allow_companions': allowCompanions,
    'max_participants_per_reservation': maxParticipantsPerReservation,
  };
  factory TripDetail.fromJson(Map<String, dynamic> j) {
    final s = TripSummary.fromJson(j);
    return TripDetail(
      id: s.id,
      title: s.title,
      categoryCode: s.categoryCode,
      departure: s.departure,
      destination: s.destination,
      startsAt: s.startsAt,
      endsAt: s.endsAt,
      durationDays: s.durationDays,
      pricePerPersonDzd: s.pricePerPersonDzd,
      capacity: s.capacity,
      confirmedSeats: s.confirmedSeats,
      availableSeats: s.availableSeats,
      agency: s.agency,
      coverImage: s.coverImage,
      status: s.status,
      description: j['description'] as String,
      media: (j['media'] as List? ?? const [])
          .map((x) => TripMedia.fromJson(Map<String, dynamic>.from(x as Map)))
          .toList(growable: false),
      includedServices: List<String>.from(
        j['included_services'] as List? ?? const [],
      ),
      excludedServices: List<String>.from(
        j['excluded_services'] as List? ?? const [],
      ),
      scheduleDescription: j['schedule_description'] as String?,
      requirementsDescription: j['requirements_description'] as String?,
      allowCompanions: j['allow_companions'] as bool? ?? false,
      maxParticipantsPerReservation:
          j['max_participants_per_reservation'] as int? ?? 1,
    );
  }
}

@immutable
class DynamicFormField {
  const DynamicFormField({
    required this.id,
    required this.fieldKey,
    required this.label,
    required this.fieldType,
    required this.answerScope,
    required this.isRequired,
    required this.sortOrder,
    this.helpText,
    this.placeholder,
    this.options = const [],
    this.validation = const {},
  });
  final String id, fieldKey, label;
  final FormFieldType fieldType;
  final AnswerScope answerScope;
  final bool isRequired;
  final int sortOrder;
  final String? helpText, placeholder;
  final List<String> options;
  final Map<String, dynamic> validation;
  Map<String, dynamic> toJson() => {
    'id': id,
    'field_key': fieldKey,
    'label': label,
    'field_type': _v(fieldType),
    'answer_scope': _v(answerScope),
    'is_required': isRequired,
    'sort_order': sortOrder,
    'help_text': helpText,
    'placeholder': placeholder,
    'options': options,
    'validation': validation,
  };
  factory DynamicFormField.fromJson(Map<String, dynamic> j) => DynamicFormField(
    id: j['id'] as String,
    fieldKey: j['field_key'] as String,
    label: j['label'] as String,
    fieldType: _e(j['field_type'] as String, FormFieldType.values),
    answerScope: _e(
      j['answer_scope'] as String? ?? 'participant',
      AnswerScope.values,
    ),
    isRequired: j['is_required'] as bool? ?? false,
    sortOrder: j['sort_order'] as int? ?? 0,
    helpText: j['help_text'] as String?,
    placeholder: j['placeholder'] as String?,
    options: List<String>.from(j['options'] as List? ?? const []),
    validation: Map<String, dynamic>.from(j['validation'] as Map? ?? const {}),
  );
}

@immutable
class DynamicFormVersion {
  const DynamicFormVersion({
    required this.id,
    required this.tripId,
    required this.versionNumber,
    required this.title,
    required this.status,
    required this.fields,
    this.instructions,
    this.isCurrent = false,
  });
  final String id, tripId, title;
  final int versionNumber;
  final FormVersionStatus status;
  final List<DynamicFormField> fields;
  final String? instructions;
  final bool isCurrent;
  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'version_number': versionNumber,
    'title': title,
    'status': _v(status),
    'instructions': instructions,
    'is_current': isCurrent,
    'fields': fields.map((x) => x.toJson()).toList(),
  };
  factory DynamicFormVersion.fromJson(Map<String, dynamic> j) =>
      DynamicFormVersion(
        id: j['id'] as String,
        tripId: j['trip_id'] as String,
        versionNumber: j['version_number'] as int,
        title: j['title'] as String,
        status: _e(j['status'] as String, FormVersionStatus.values),
        instructions: j['instructions'] as String?,
        isCurrent: j['is_current'] as bool? ?? false,
        fields: (j['fields'] as List? ?? const [])
            .map(
              (x) => DynamicFormField.fromJson(
                Map<String, dynamic>.from(x as Map),
              ),
            )
            .toList(growable: false),
      );
}

@immutable
class Participant {
  const Participant({
    required this.id,
    required this.fullName,
    required this.isPrimary,
    this.phone,
    this.email,
    this.dateOfBirth,
  });
  final String id, fullName;
  final bool isPrimary;
  final String? phone, email, dateOfBirth;
  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': fullName,
    'is_primary': isPrimary,
    'phone_e164': phone,
    'email': email,
    'date_of_birth': dateOfBirth,
  };
  factory Participant.fromJson(Map<String, dynamic> j) => Participant(
    id: j['id'] as String,
    fullName: j['full_name'] as String,
    isPrimary: j['is_primary'] as bool,
    phone: j['phone_e164'] as String?,
    email: j['email'] as String?,
    dateOfBirth: j['date_of_birth'] as String?,
  );
}

@immutable
class FileMetadata {
  const FileMetadata({
    required this.id,
    required this.name,
    required this.mimeType,
    required this.sizeBytes,
    required this.objectKey,
  });
  final String id, name, mimeType, objectKey;
  final int sizeBytes;
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'mime_type': mimeType,
    'size_bytes': sizeBytes,
    'object_key': objectKey,
  };
}

@immutable
class Answer {
  const Answer({
    required this.id,
    required this.fieldId,
    required this.value,
    this.participantId,
    this.file,
  });
  final String id, fieldId;
  final dynamic value;
  final String? participantId;
  final FileMetadata? file;
  Map<String, dynamic> toJson() => {
    'id': id,
    'field_id': fieldId,
    'value': value,
    'participant_id': participantId,
    'file': file?.toJson(),
  };
  factory Answer.fromJson(Map<String, dynamic> j) => Answer(
    id: j['id'] as String,
    fieldId: j['field_id'] as String,
    value: j['value'],
    participantId: j['participant_id'] as String?,
  );
}

@immutable
class StatusHistoryEntry {
  const StatusHistoryEntry({
    required this.id,
    required this.toStatus,
    required this.createdAt,
    this.fromStatus,
    this.reason,
  });
  final String id;
  final ReservationStatus toStatus;
  final ReservationStatus? fromStatus;
  final DateTime createdAt;
  final String? reason;
  Map<String, dynamic> toJson() => {
    'id': id,
    'from_status': fromStatus == null ? null : _v(fromStatus!),
    'to_status': _v(toStatus),
    'created_at': createdAt.toUtc().toIso8601String(),
    'reason': reason,
  };
  factory StatusHistoryEntry.fromJson(Map<String, dynamic> j) =>
      StatusHistoryEntry(
        id: j['id'] as String,
        toStatus: _e(j['to_status'] as String, ReservationStatus.values),
        fromStatus: j['from_status'] == null
            ? null
            : _e(j['from_status'] as String, ReservationStatus.values),
        createdAt: DateTime.parse(j['created_at'] as String),
        reason: j['reason'] as String?,
      );
}

@immutable
class Reservation {
  const Reservation({
    required this.id,
    required this.referenceCode,
    required this.trip,
    required this.status,
    required this.participants,
    required this.answers,
    required this.statusHistory,
    required this.submittedAt,
    this.waitlistPosition,
  });
  final String id, referenceCode;
  final TripSummary trip;
  final ReservationStatus status;
  final List<Participant> participants;
  final List<Answer> answers;
  final List<StatusHistoryEntry> statusHistory;
  final DateTime submittedAt;
  final int? waitlistPosition;
  Map<String, dynamic> toJson() => {
    'id': id,
    'reference_code': referenceCode,
    'trip': trip.toJson(),
    'status': _v(status),
    'participants': participants.map((x) => x.toJson()).toList(),
    'answers': answers.map((x) => x.toJson()).toList(),
    'status_history': statusHistory.map((x) => x.toJson()).toList(),
    'submitted_at': submittedAt.toUtc().toIso8601String(),
    'waitlist_position': waitlistPosition,
  };
  factory Reservation.fromJson(Map<String, dynamic> j) => Reservation(
    id: j['id'] as String,
    referenceCode: j['reference_code'] as String,
    trip: TripSummary.fromJson(Map<String, dynamic>.from(j['trip'] as Map)),
    status: _e(j['status'] as String, ReservationStatus.values),
    participants: (j['participants'] as List? ?? const [])
        .map((x) => Participant.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(growable: false),
    answers: (j['answers'] as List? ?? const [])
        .map((x) => Answer.fromJson(Map<String, dynamic>.from(x as Map)))
        .toList(growable: false),
    statusHistory: (j['status_history'] as List? ?? const [])
        .map(
          (x) =>
              StatusHistoryEntry.fromJson(Map<String, dynamic>.from(x as Map)),
        )
        .toList(growable: false),
    submittedAt: DateTime.parse(j['submitted_at'] as String),
    waitlistPosition: j['waitlist_position'] as int?,
  );
}

@immutable
class Announcement {
  const Announcement({
    required this.id,
    required this.tripId,
    required this.title,
    required this.body,
    required this.publishedAt,
    this.isUrgent = false,
  });
  final String id, tripId, title, body;
  final DateTime publishedAt;
  final bool isUrgent;
  Map<String, dynamic> toJson() => {
    'id': id,
    'trip_id': tripId,
    'title': title,
    'body': body,
    'published_at': publishedAt.toUtc().toIso8601String(),
    'is_urgent': isUrgent,
  };
  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
    id: j['id'] as String,
    tripId: j['trip_id'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    publishedAt: DateTime.parse(j['published_at'] as String),
    isUrgent: j['is_urgent'] as bool? ?? false,
  );
}

@immutable
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.pushStatus,
    this.readAt,
    this.relatedTripId,
    this.relatedReservationId,
    this.relatedAnnouncementId,
  });
  final String id, type, title, body;
  final DateTime createdAt;
  final NotificationPushStatus pushStatus;
  final DateTime? readAt;
  final String? relatedTripId, relatedReservationId, relatedAnnouncementId;
  bool get isRead => readAt != null;
  Map<String, dynamic> toJson() => {
    'id': id,
    'notification_type': type,
    'title': title,
    'body': body,
    'created_at': createdAt.toUtc().toIso8601String(),
    'push_status': _v(pushStatus),
    'read_at': readAt?.toUtc().toIso8601String(),
    'related_trip_id': relatedTripId,
    'related_reservation_id': relatedReservationId,
    'related_announcement_id': relatedAnnouncementId,
  };
  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
    id: j['id'] as String,
    type: j['notification_type'] as String,
    title: j['title'] as String,
    body: j['body'] as String,
    createdAt: DateTime.parse(j['created_at'] as String),
    pushStatus: _e(
      j['push_status'] as String? ?? 'queued',
      NotificationPushStatus.values,
    ),
    readAt: j['read_at'] == null
        ? null
        : DateTime.parse(j['read_at'] as String),
    relatedTripId: j['related_trip_id'] as String?,
    relatedReservationId: j['related_reservation_id'] as String?,
    relatedAnnouncementId: j['related_announcement_id'] as String?,
  );
}

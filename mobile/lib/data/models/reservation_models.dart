import 'registration_models.dart';

const activeReservationStatuses = {
  'pending_review',
  'confirmed',
  'waitlisted',
  'cancellation_requested',
};

class AnswerAttachment {
  const AnswerAttachment(this.id, this.filename, this.mimeType, this.sizeBytes);
  final String id;
  final String filename;
  final String mimeType;
  final int? sizeBytes;

  factory AnswerAttachment.fromJson(Map<String, dynamic> json) =>
      AnswerAttachment(
        json['id'] as String,
        json['filename'] as String,
        json['mime_type'] as String,
        json['size_bytes'] as int?,
      );
}

class ReservationAnswer {
  const ReservationAnswer({
    required this.fieldId,
    required this.participantOrder,
    required this.value,
    required this.fileIds,
    this.files = const [],
  });
  final String fieldId;
  final int? participantOrder;
  final dynamic value;
  final List<String> fileIds;
  final List<AnswerAttachment> files;

  factory ReservationAnswer.fromJson(Map<String, dynamic> json) =>
      ReservationAnswer(
        fieldId: json['field_id'].toString(),
        participantOrder: (json['participant_order'] as num?)?.toInt(),
        value: json['value'],
        files: json['files'] is List
            ? (json['files'] as List)
                  .map((f) => AnswerAttachment.fromJson(f))
                  .toList()
            : [
                for (final id in json['file_ids'] ?? [])
                  AnswerAttachment(
                    id,
                    'Attachment',
                    'application/octet-stream',
                    null,
                  ),
              ],
        fileIds: (json['file_ids'] as List<dynamic>? ?? const [])
            .map((item) => item.toString())
            .toList(growable: false),
      );
}

class ReservationListItem {
  const ReservationListItem({
    required this.id,
    required this.referenceCode,
    required this.tripId,
    required this.status,
    required this.seatCount,
    required this.submittedAt,
    this.tripTitle,
  });

  final String id;
  final String referenceCode;
  final String tripId;
  final String status;
  final int seatCount;
  final DateTime submittedAt;
  final String? tripTitle;

  factory ReservationListItem.fromJson(Map<String, dynamic> json) =>
      ReservationListItem(
        id: json['id'] as String,
        referenceCode: json['reference_code'] as String,
        tripId: json['trip_id'] as String,
        status: json['status'] as String,
        seatCount: (json['seat_count'] as num).toInt(),
        submittedAt: DateTime.parse(json['submitted_at'] as String),
        tripTitle: json['trip_title'] as String?,
      );
}

class ReservationTripSummary {
  const ReservationTripSummary({
    required this.id,
    required this.title,
    this.coverImageUrl,
    required this.destinationCity,
    required this.startsAt,
    required this.endsAt,
    this.departureCity,
    this.departureLocation,
    this.destinationLocation,
    this.agencyName,
    this.agencyContactPhone,
    this.description,
    this.pricePerPersonDzd,
    this.scheduleDescription,
    this.requirementsDescription,
  });

  final String id;
  final String title;
  final String? coverImageUrl;
  final String destinationCity;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? departureCity;
  final String? departureLocation;
  final String? destinationLocation;
  final String? agencyName;
  final String? agencyContactPhone;
  final String? description;
  final String? pricePerPersonDzd;
  final String? scheduleDescription;
  final String? requirementsDescription;

  factory ReservationTripSummary.fromJson(Map<String, dynamic> json) =>
      ReservationTripSummary(
        id: json['id'] as String,
        title: json['title'] as String,
        coverImageUrl: json['cover_image_url'] as String?,
        destinationCity: json['destination_city'] as String,
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: DateTime.parse(json['ends_at'] as String),
        departureCity: json['departure_city'] as String?,
        departureLocation: json['departure_location'] as String?,
        destinationLocation: json['destination_location'] as String?,
        agencyName: json['agency_name'] as String?,
        agencyContactPhone: json['agency_contact_phone_e164'] as String?,
        description: json['description'] as String?,
        pricePerPersonDzd: json['price_per_person_dzd']?.toString(),
        scheduleDescription: json['schedule_description'] as String?,
        requirementsDescription: json['requirements_description'] as String?,
      );
}

class ReservationParticipant {
  const ReservationParticipant({
    required this.fullName,
    required this.isPrimary,
    this.phone,
    this.email,
    this.dateOfBirth,
  });

  final String fullName;
  final bool isPrimary;
  final String? phone;
  final String? email;
  final String? dateOfBirth;

  factory ReservationParticipant.fromJson(Map<String, dynamic> json) =>
      ReservationParticipant(
        fullName: json['full_name'] as String,
        isPrimary: json['is_primary'] as bool,
        phone: json['phone_e164'] as String?,
        email: json['email'] as String?,
        dateOfBirth: json['date_of_birth'] as String?,
      );
}

class ReservationPasses {
  const ReservationPasses({
    this.canShareLocation = false,
    required this.state,
    required this.tripTitle,
    required this.startsAt,
    required this.endsAt,
    required this.participants,
  });

  final String state;
  final String tripTitle;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool canShareLocation;
  final List<ReservationPassParticipant> participants;

  factory ReservationPasses.fromJson(Map<String, dynamic> json) =>
      ReservationPasses(
        canShareLocation: json['can_share_location'] == true,
        state: json['state'] as String,
        tripTitle: json['trip_title'] as String,
        startsAt: DateTime.parse(json['trip_starts_at'] as String),
        endsAt: DateTime.parse(json['trip_ends_at'] as String),
        participants: (json['participants'] as List<dynamic>)
            .map(
              (item) => ReservationPassParticipant.fromJson(
                item as Map<String, dynamic>,
              ),
            )
            .toList(growable: false),
      );
}

class ReservationPassParticipant {
  const ReservationPassParticipant({
    required this.id,
    required this.fullName,
    required this.isPrimary,
    this.code,
    this.checkedInAt,
  });

  final String id;
  final String fullName;
  final bool isPrimary;
  final String? code;
  final DateTime? checkedInAt;

  factory ReservationPassParticipant.fromJson(Map<String, dynamic> json) =>
      ReservationPassParticipant(
        id: json['participant_id'] as String,
        fullName: json['full_name'] as String,
        isPrimary: json['is_primary'] as bool,
        code: json['code'] as String?,
        checkedInAt: json['checked_in_at'] == null
            ? null
            : DateTime.parse(json['checked_in_at'] as String),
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
    this.formVersionId,
    this.form,
    this.answers = const [],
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
  final String? formVersionId;
  final RegistrationForm? form;
  final List<ReservationAnswer> answers;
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
    formVersionId: json['form_version_id']?.toString(),
    form: json['form'] is Map<String, dynamic>
        ? RegistrationForm.fromJson(json['form'] as Map<String, dynamic>)
        : null,
    answers: (json['answers'] as List<dynamic>? ?? const [])
        .map((item) => ReservationAnswer.fromJson(item as Map<String, dynamic>))
        .toList(growable: false),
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

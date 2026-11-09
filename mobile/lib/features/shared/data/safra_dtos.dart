import '../domain/safra_models.dart';

/// Transport objects keep API wire keys and parsing outside the domain layer.
final class TripSummaryDto {
  const TripSummaryDto(this.json);
  final Map<String, dynamic> json;

  factory TripSummaryDto.fromJson(Map<String, dynamic> json) =>
      TripSummaryDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  TripSummary toDomain() => TripSummary.fromJson(json);
}

final class TripDetailDto {
  const TripDetailDto(this.json);
  final Map<String, dynamic> json;

  factory TripDetailDto.fromJson(Map<String, dynamic> json) =>
      TripDetailDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  TripDetail toDomain() => TripDetail.fromJson(json);
}

final class DynamicFormVersionDto {
  const DynamicFormVersionDto(this.json);
  final Map<String, dynamic> json;

  factory DynamicFormVersionDto.fromJson(Map<String, dynamic> json) =>
      DynamicFormVersionDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  DynamicFormVersion toDomain() => DynamicFormVersion.fromJson(json);
}

final class ReservationDto {
  const ReservationDto(this.json);
  final Map<String, dynamic> json;

  factory ReservationDto.fromJson(Map<String, dynamic> json) =>
      ReservationDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  Reservation toDomain() => Reservation.fromJson(json);
}

final class AnnouncementDto {
  const AnnouncementDto(this.json);
  final Map<String, dynamic> json;

  factory AnnouncementDto.fromJson(Map<String, dynamic> json) =>
      AnnouncementDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  Announcement toDomain() => Announcement.fromJson(json);
}

final class NotificationDto {
  const NotificationDto(this.json);
  final Map<String, dynamic> json;

  factory NotificationDto.fromJson(Map<String, dynamic> json) =>
      NotificationDto(Map<String, dynamic>.from(json));

  Map<String, dynamic> toJson() => Map<String, dynamic>.from(json);
  NotificationItem toDomain() => NotificationItem.fromJson(json);
}

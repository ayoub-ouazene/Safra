import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/shared/data/fake_repositories.dart';
import 'package:mobile/features/shared/data/safra_dtos.dart';
import 'package:mobile/features/shared/domain/safra_models.dart';

void main() {
  test('trip summary serializes and restores typed values', () {
    final restored = TripSummary.fromJson(FakeSafraData.trip.toJson());
    expect(restored.id, FakeSafraData.trip.id);
    expect(restored.pricePerPersonDzd, 18500);
    expect(restored.departure.wilayaCode, '16');
  });
  test('DTOs map transport data into domain models', () {
    final dto = TripSummaryDto.fromJson(FakeSafraData.trip.toJson());
    final domain = dto.toDomain();
    expect(dto.toJson()['category_code'], 'sahara');
    expect(domain, isA<TripSummary>());

    final formDto = DynamicFormVersionDto.fromJson(FakeSafraData.form.toJson());
    expect(formDto.toDomain().id, FakeSafraData.form.id);
  });

  test('dynamic form preserves field type and scope', () {
    final restored = DynamicFormVersion.fromJson(FakeSafraData.form.toJson());
    expect(restored.fields.single.fieldType, FormFieldType.text);
    expect(restored.fields.single.answerScope, AnswerScope.participant);
  });
  test('wire enum values use API snake case', () {
    expect(FakeSafraData.form.toJson()['fields'][0]['field_type'], 'text');
    final reservation = ReservationStatus.pendingReview;
    expect(reservation.toString().split('.').last, 'pendingReview');
    expect(FakeSafraData.trip.toJson()['status'], 'published');
  });

  test('fake trip repository applies search filters', () async {
    final repo = FakeTripRepository();
    expect((await repo.searchTrips(departureWilayaCode: '16')).length, 1);
    expect((await repo.searchTrips(departureWilayaCode: '01')).length, 0);
    expect((await repo.searchTrips(maxPriceDzd: 1000)).length, 0);
  });

  test('fake reservation submission is idempotent', () async {
    final repo = FakeReservationRepository();
    const participant = Participant(
      id: 'p1',
      fullName: 'Amina Benali',
      isPrimary: true,
    );
    final first = await repo.submitReservation(
      tripId: 'trip-1',
      formVersionId: 'form-1',
      participants: const [participant],
      answers: const [],
      idempotencyKey: 'same-key',
    );
    final second = await repo.submitReservation(
      tripId: 'trip-1',
      formVersionId: 'form-1',
      participants: const [participant],
      answers: const [],
      idempotencyKey: 'same-key',
    );
    expect(second.id, first.id);
    expect((await repo.getMyReservations()).length, 1);
  });
}

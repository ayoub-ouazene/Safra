import 'package:dio/dio.dart';
import '../../l10n/localized_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/network/api_client.dart';

import '../../providers/reservation_providers.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/trip_models.dart';
import '../../providers/api_providers.dart';
import '../companions/participant_draft.dart';
import 'request_submitted_page.dart';

class ReviewReservationPage extends StatelessWidget {
  const ReviewReservationPage({
    super.key,
    required this.tripId,
    required this.formVersionId,
    required this.trip,
    required this.participants,
    required this.participantAnswersByOrder,
    required this.bookingAnswers,
    required this.bookingFileIds,
  });

  final String tripId;
  final String formVersionId;
  final Trip trip;
  final List<ParticipantDraft> participants;
  final List<List<Map<String, dynamic>>> participantAnswersByOrder;
  final List<Map<String, dynamic>> bookingAnswers;
  final Map<String, List<String>> bookingFileIds;

  @override
  Widget build(BuildContext context) => SizedBox(
    child: _ReviewContent(
      tripId: tripId,
      formVersionId: formVersionId,
      trip: trip,
      participants: participants,
      participantAnswersByOrder: participantAnswersByOrder,
      bookingAnswers: bookingAnswers,
      bookingFileIds: bookingFileIds,
    ),
  );
}

class _ReviewContent extends ConsumerStatefulWidget {
  const _ReviewContent({
    required this.tripId,
    required this.formVersionId,
    required this.trip,
    required this.participants,
    required this.participantAnswersByOrder,
    required this.bookingAnswers,
    required this.bookingFileIds,
  });
  final String tripId;
  final String formVersionId;
  final Trip trip;
  final List<ParticipantDraft> participants;
  final List<List<Map<String, dynamic>>> participantAnswersByOrder;
  final List<Map<String, dynamic>> bookingAnswers;
  final Map<String, List<String>> bookingFileIds;

  @override
  ConsumerState<_ReviewContent> createState() => _ReviewContentState();
}

class _ReviewContentState extends ConsumerState<_ReviewContent> {
  final String idempotencyKey = const Uuid().v4();
  bool submitting = false;
  String? error;

  Future<void> _submit() async {
    if (submitting) return;

    setState(() {
      submitting = true;
      error = null;
    });
    try {
      final answers = [
        ...widget.participantAnswersByOrder.asMap().entries.expand(
          (entry) => entry.value.map(
            (answer) => {...answer, 'participant_order': entry.key + 1},
          ),
        ),
      ];
      final result = await ref
          .read(reservationsRepositoryProvider)
          .submit(
            tripId: widget.tripId,
            formVersionId: widget.formVersionId,
            participants: widget.participants
                .map(
                  (person) => {
                    'full_name': person.fullName.trim(),
                    'phone_e164': person.phone,
                    'email': person.email,
                    'date_of_birth': person.dateOfBirth,
                  },
                )
                .toList(growable: false),
            bookingAnswers: widget.bookingAnswers
                .map((answer) {
                  final fieldId = answer['field_id'] as String;
                  return {
                    ...answer,
                    'file_ids':
                        widget.bookingFileIds[fieldId] ??
                        answer['file_ids'] ??
                        const <String>[],
                  };
                })
                .toList(growable: false),
            participantAnswers: answers,
            idempotencyKey: idempotencyKey,
          );
      if (!mounted) return;
      ref.invalidate(myReservationsProvider);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RequestSubmittedPage(
            reservationId: result.id,
            tripTitle: widget.trip.title,
            referenceCode: result.referenceCode,
            status: result.status,
            seatCount: result.seatCount,
          ),
        ),
      );
    } on DioException catch (failure) {
      final data = failure.response?.data;
      final problem = data is Map ? data['error'] : null;
      if (mounted) {
        setState(
          () => error =
              problem is Map && problem['code'] == 'FORM_VERSION_INVALID'
              ? 'The agency updated its questions. Return to trip details and start a new reservation.'
              : problem is Map && problem['message'] is String
              ? problem['message'] as String
              : 'Unable to submit the request. Check your connection and try again.',
        );
      }
    } on ApiException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'The request could not be submitted. Check required answers and uploaded files, then try again.',
        );
      }
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total =
        (double.tryParse(widget.trip.pricePerPersonDzd) ?? 0) *
        widget.participants.length;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Review Reservation', showBack: true),
          const SizedBox(height: 20),
          _ReviewCard(
            title: 'Trip',
            text:
                '${widget.trip.title}\n${widget.trip.departureCity} to ${widget.trip.destinationCity} · ${widget.trip.durationDays} days',
          ),
          _ReviewCard(
            title: 'Participants',
            text: widget.participants.map((p) => p.fullName).join('\n'),
            translateContent: false,
          ),
          _ReviewCard(
            title: 'Total',
            text:
                '${total.toStringAsFixed(2)} DZD · ${widget.participants.length} participant(s)',
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: LocalizedText(
                error!,
                style: const TextStyle(color: SafraColors.error),
              ),
            ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: submitting ? null : _submit,
            child: submitting
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SafraColors.surface,
                    ),
                  )
                : const LocalizedText('Submit Reservation Request'),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.title,
    required this.text,
    this.translateContent = true,
  });
  final String title;
  final String text;
  final bool translateContent;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: SafraSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LocalizedText(
            title,
            style: SafraTypography.cardTitle.copyWith(
              color: SafraColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          LocalizedText(
            text,
            translate: translateContent,
            style: SafraTypography.body,
          ),
        ],
      ),
    ),
  );
}

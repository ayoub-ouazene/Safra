import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../data/models/trip_models.dart';
import '../../data/repositories/reservations_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/localized_text.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/trip_providers.dart';
import '../companions/participant_draft.dart';
import 'request_submitted_page.dart';
import 'reservation_details_page.dart';

/// Shares the return route and idempotency key across a booking draft's steps.
class ReservationSubmissionAttempt {
  ReservationSubmissionAttempt({this.returnRoute});

  final Route<dynamic>? returnRoute;
  String? _payload;
  String? _key;

  String keyFor(Map<String, Object> payload) {
    final encoded = jsonEncode(payload);
    if (_payload == encoded && _key != null) return _key!;
    _payload = encoded;
    return _key = const Uuid().v4();
  }
}

class ReviewReservationPage extends ConsumerStatefulWidget {
  const ReviewReservationPage({
    super.key,
    required this.tripId,
    required this.formVersionId,
    required this.trip,
    required this.participants,
    required this.participantAnswersByOrder,
    required this.bookingAnswers,
    required this.bookingFileIds,
    this.attempt,
  });

  final String tripId;
  final String formVersionId;
  final Trip trip;
  final List<ParticipantDraft> participants;
  final List<List<Map<String, dynamic>>> participantAnswersByOrder;
  final List<Map<String, dynamic>> bookingAnswers;
  final Map<String, List<String>> bookingFileIds;
  final ReservationSubmissionAttempt? attempt;

  @override
  ConsumerState<ReviewReservationPage> createState() =>
      _ReviewReservationPageState();
}

class _ReviewReservationPageState extends ConsumerState<ReviewReservationPage> {
  late final _attempt = widget.attempt ?? ReservationSubmissionAttempt();
  bool _submitting = false;
  String? _error;
  ReservationSubmissionConflict? _conflict;
  ReservationDetails? _completed;

  bool get _canSubmit =>
      !_submitting &&
      _completed == null &&
      (_conflict == null ||
          _conflict?.kind == ReservationConflictKind.stateChanged);

  void _refreshBookingState(String? id) {
    ref.invalidate(myReservationsProvider);
    ref.invalidate(tripDetailsProvider(widget.tripId));
    if (id != null) ref.invalidate(reservationDetailsProvider(id));
  }

  void _viewReservation(String id) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReservationDetailsPage(reservationId: id),
      ),
    );
  }

  void _finish(ReservationDetails result, {bool showReceipt = false}) {
    final tripTitle = widget.trip.title;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => showReceipt
            ? RequestSubmittedPage(
                reservationId: result.id,
                tripTitle: tripTitle,
                referenceCode: result.referenceCode,
                status: result.status,
                seatCount: result.seatCount,
              )
            : ReservationDetailsPage(reservationId: result.id),
      ),
      (previous) =>
          identical(previous, _attempt.returnRoute) || previous.isFirst,
    );
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _submitting = true;
      _error = null;
      _conflict = null;
    });
    try {
      final participants = widget.participants
          .map(
            (person) => {
              'full_name': person.fullName.trim(),
              'phone_e164': person.phone,
            },
          )
          .toList(growable: false);
      final bookingAnswers = widget.bookingAnswers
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
          .toList(growable: false);
      final participantAnswers = widget.participantAnswersByOrder
          .asMap()
          .entries
          .expand(
            (entry) => entry.value.map(
              (answer) => {...answer, 'participant_order': entry.key + 1},
            ),
          )
          .toList(growable: false);
      final key = _attempt.keyFor({
        'trip_id': widget.tripId,
        'form_version_id': widget.formVersionId,
        'participants': participants,
        'booking_answers': bookingAnswers,
        'participant_answers': participantAnswers,
      });
      final result = await ref
          .read(reservationsRepositoryProvider)
          .submit(
            tripId: widget.tripId,
            formVersionId: widget.formVersionId,
            participants: participants,
            bookingAnswers: bookingAnswers,
            participantAnswers: participantAnswers,
            idempotencyKey: key,
          );
      if (!mounted) return;
      _refreshBookingState(result.id);
      _completed = result;
      // A leaving or covered route can still be mounted when the response arrives.
      if (ModalRoute.of(context)?.isCurrent != true) return;
      _finish(result, showReceipt: result.status == 'pending_review');
    } on ReservationSubmissionConflict catch (conflict) {
      if (!mounted) return;
      _refreshBookingState(conflict.reservationId);
      setState(() => _conflict = conflict);
    } on DioException catch (failure) {
      final data = failure.response?.data;
      final problem = data is Map ? data['error'] : null;
      if (mounted) {
        setState(
          () => _error =
              problem is Map && problem['code'] == 'FORM_VERSION_INVALID'
              ? 'The agency updated its questions. Return to trip details and start a new reservation.'
              : problem is Map && problem['message'] is String
              ? problem['message'] as String
              : 'Unable to submit the request. Check your connection and try again.',
        );
      }
    } on ApiException catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'The request could not be submitted. Check required answers and uploaded files, then try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conflict = _conflict;
    final completed = _completed;
    final total =
        (double.tryParse(widget.trip.pricePerPersonDzd) ?? 0) *
        widget.participants.length;
    return PopScope(
      canPop: !_submitting && completed == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop &&
            completed != null &&
            ModalRoute.of(context)?.isCurrent == true) {
          _finish(completed, showReceipt: completed.status == 'pending_review');
        }
      },
      child: Scaffold(
        appBar: const SafraPageAppBar(title: 'Review'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            SafraSpacing.screen,
            12,
            SafraSpacing.screen,
            24,
          ),
          children: [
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
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: LocalizedText(
                  _error!,
                  style: const TextStyle(color: SafraColors.error),
                ),
              ),
            if (conflict != null)
              _ReservationConflictCard(
                conflict: conflict,
                onView: conflict.reservationId == null
                    ? null
                    : () => _viewReservation(conflict.reservationId!),
              ),
            const SizedBox(height: 12),
            if (completed != null)
              ElevatedButton(
                onPressed: () => _finish(completed),
                child: const LocalizedText('View trip & reservation details'),
              )
            else if (conflict == null ||
                conflict.kind == ReservationConflictKind.stateChanged)
              ElevatedButton(
                onPressed: _canSubmit ? _submit : null,
                child: _submitting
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
      ),
    );
  }
}

class _ReservationConflictCard extends StatelessWidget {
  const _ReservationConflictCard({required this.conflict, this.onView});

  final ReservationSubmissionConflict conflict;
  final VoidCallback? onView;

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ??
        lookupAppLocalizations(const Locale('en'));
    final message = switch (conflict.kind) {
      ReservationConflictKind.active => l10n.reservationConflictActive,
      ReservationConflictKind.keyReused => l10n.reservationConflictKey,
      ReservationConflictKind.stateChanged => l10n.reservationConflictState,
    };
    final status = switch (conflict.status) {
      'pending_review' => l10n.uiPendingReview,
      'confirmed' => l10n.uiConfirmed2,
      'waitlisted' => l10n.uiWaitlisted,
      'cancellation_requested' => l10n.uiCancellationRequested,
      _ => null,
    };
    return Semantics(
      liveRegion: true,
      child: SafraSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: SafraTypography.cardTitle),
            if (status != null) ...[
              const SizedBox(height: 6),
              Text(
                l10n.reservationStatus(status),
                style: SafraTypography.secondary,
              ),
            ],
            if (onView != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onView,
                child: Text(
                  l10n.reservationConflictView,
                  style: TextStyle(
                    fontFamily: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.fontFamily,
                  ),
                ),
              ),
            ],
          ],
        ),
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

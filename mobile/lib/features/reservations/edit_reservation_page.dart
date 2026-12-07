import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/reservation_providers.dart';
import '../booking_form/dynamic_answers.dart';
import '../companions/participant_draft.dart';

class EditReservationPage extends ConsumerStatefulWidget {
  const EditReservationPage({super.key, required this.reservation});
  final ReservationDetails reservation;
  @override
  ConsumerState<EditReservationPage> createState() => _EditReservationState();
}

class _EditReservationState extends ConsumerState<EditReservationPage> {
  final formKey = GlobalKey<FormState>();
  late final List<ParticipantDraft> participants;
  late final ParticipantDraft booking;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    final reservation = widget.reservation;
    participants = reservation.participants
        .map(
          (person) => ParticipantDraft(
            fullName: person.fullName,
            phone: person.phone,
            email: person.email,
            dateOfBirth: person.dateOfBirth,
          ),
        )
        .toList();
    booking = ParticipantDraft(fullName: '');
    for (final answer in reservation.answers) {
      final draft = answer.participantOrder == null
          ? booking
          : participants[answer.participantOrder! - 1];
      if (answer.value != null) draft.answers[answer.fieldId] = answer.value;
      if (answer.fileIds.isNotEmpty) {
        draft.fileIdsByField[answer.fieldId] = List.of(answer.fileIds);
      }
    }
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate() || saving) return;
    final reservation = widget.reservation;
    final fields = reservation.form!.fields;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref
          .read(reservationsRepositoryProvider)
          .edit(
            reservationId: reservation.id,
            formVersionId: reservation.formVersionId!,
            participants: [
              for (final person in participants)
                {
                  'full_name': person.fullName.trim(),
                  'phone_e164': person.phone,
                  'email': person.email,
                  'date_of_birth': person.dateOfBirth,
                },
            ],
            bookingAnswers: answerPayload(
              fields.where((f) => f.answerScope == 'booking').toList(),
              booking,
            ),
            participantAnswers: [
              for (var i = 0; i < participants.length; i++)
                for (final answer in answerPayload(
                  fields.where((f) => f.answerScope == 'participant').toList(),
                  participants[i],
                ))
                  {...answer, 'participant_order': i + 1},
            ],
          );
      if (!mounted) return;
      ref.invalidate(reservationDetailsProvider(reservation.id));
      ref.invalidate(myReservationsProvider);
      Navigator.of(context).pop();
    } on ApiException catch (failure) {
      if (mounted) setState(() => error = failure.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not update reservation. Review required answers and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservation = widget.reservation;
    final fields = reservation.form!.fields;
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(SafraSpacing.screen),
            children: [
              const SafraPageHeader(title: 'Edit request', showBack: true),
              const SizedBox(height: 12),
              LocalizedText(
                reservation.trip.title,
                style: SafraTypography.sectionHeading,
              ),
              const SizedBox(height: 12),
              const LocalizedText(
                'Editing keeps the same participants and form version. The agency will review your updated details.',
                style: SafraTypography.secondary,
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < participants.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: SafraSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LocalizedText(
                          i == 0 ? 'Primary traveler' : 'Companion $i',
                          style: SafraTypography.cardTitle,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          initialValue: participants[i].fullName,
                          decoration: InputDecoration(
                            labelText: translateUi(context, 'Full name *'),
                          ),
                          validator: (text) =>
                              text == null || text.trim().isEmpty
                              ? translateUi(context, 'Enter a full name.')
                              : null,
                          onChanged: (text) => participants[i].fullName = text,
                        ),
                        const SizedBox(height: 10),
                        DynamicAnswers(
                          tripId: reservation.trip.id,
                          fields: fields
                              .where((f) => f.answerScope == 'participant')
                              .toList(),
                          draft: participants[i],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (fields.any((f) => f.answerScope == 'booking')) ...[
                SafraSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LocalizedText(
                        reservation.form!.title,
                        style: SafraTypography.cardTitle,
                      ),
                      const SizedBox(height: 14),
                      DynamicAnswers(
                        tripId: reservation.trip.id,
                        fields: fields
                            .where((f) => f.answerScope == 'booking')
                            .toList(),
                        draft: booking,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
              if (error != null)
                LocalizedText(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: saving ? null : save,
                child: LocalizedText(saving ? 'Saving…' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

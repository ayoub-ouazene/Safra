import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/trip_models.dart';
import '../../providers/form_providers.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../companions/participant_draft.dart';
import '../companions/participants_page.dart';
import '../reservations/review_reservation_page.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/widgets/offline_banner.dart';
import 'dynamic_answers.dart';

class RegistrationFormPage extends ConsumerStatefulWidget {
  const RegistrationFormPage({
    super.key,
    required this.tripId,
    required this.trip,
  });
  final String tripId;
  final Trip trip;
  @override
  ConsumerState<RegistrationFormPage> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends ConsumerState<RegistrationFormPage> {
  final formKey = GlobalKey<FormState>();
  final primary = ParticipantDraft(fullName: '');
  final booking = ParticipantDraft(fullName: '');
  bool accepted = false;
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(publicRegistrationFormProvider(widget.tripId));
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            const SafraPageHeader(title: 'Trip Registration', showBack: true),
            const SizedBox(height: 16),
            SafraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(
                    widget.trip.title,
                    style: SafraTypography.sectionHeading,
                  ),
                  const SizedBox(height: 8),
                  LocalizedText(
                    '${widget.trip.departureCity} → ${widget.trip.destinationCity}',
                  ),
                  LocalizedText(
                    '${widget.trip.pricePerPersonDzd} DZD per traveler',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (state.isLoading)
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * .45).clamp(
                  220.0,
                  500.0,
                ),
                child: const Center(child: CircularProgressIndicator()),
              )
            else if (state.hasError) ...[
              if (state.error is OfflineCacheMiss)
                SafraOfflineEmptyCard(
                  onRetry: () => ref.invalidate(
                    publicRegistrationFormProvider(widget.tripId),
                  ),
                )
              else ...[
                const LocalizedText(
                  'Unable to load the agency registration form.',
                ),
                OutlinedButton(
                  onPressed: () => ref.invalidate(
                    publicRegistrationFormProvider(widget.tripId),
                  ),
                  child: const LocalizedText('Retry'),
                ),
              ],
            ] else if (state.value == null)
              const LocalizedText(
                'No published registration form is available.',
              )
            else
              Builder(
                builder: (context) {
                  final form = state.value!;
                  final bookingFields = form.fields
                      .where((f) => f.answerScope == 'booking')
                      .toList();
                  final participantFields = form.fields
                      .where((f) => f.answerScope == 'participant')
                      .toList();
                  final companions =
                      widget.trip.allowCompanions &&
                      widget.trip.maxParticipantsPerReservation > 1;
                  return Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LocalizedText(
                          form.title,
                          translate: false,
                          style: SafraTypography.sectionHeading,
                        ),
                        if (form.instructions != null)
                          LocalizedText(form.instructions!, translate: false),
                        const SizedBox(height: 16),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: translateUi(
                              context,
                              'Primary participant full name *',
                            ),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Enter your full name.'
                              : null,
                          onChanged: (v) => primary.fullName = v.trim(),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: translateUi(context, 'Phone (+213…)'),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (v) =>
                              v == null ||
                                  v.isEmpty ||
                                  RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(v)
                              ? null
                              : 'Use international phone format.',
                          onChanged: (v) => primary.phone = v.trim().isEmpty
                              ? null
                              : v.trim(),
                        ),
                        const SizedBox(height: 16),
                        DynamicAnswers(
                          tripId: widget.tripId,
                          fields: bookingFields,
                          draft: booking,
                        ),
                        DynamicAnswers(
                          tripId: widget.tripId,
                          fields: participantFields,
                          draft: primary,
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const LocalizedText(
                            'I confirm these details are accurate',
                          ),
                          value: accepted,
                          onChanged: (v) =>
                              setState(() => accepted = v ?? false),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: accepted
                              ? () {
                                  if (!formKey.currentState!.validate()) return;
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => companions
                                          ? ParticipantsPage(
                                              tripId: widget.tripId,
                                              formVersionId: form.id,
                                              trip: widget.trip,
                                              primary: primary,
                                              primaryAnswers: answerPayload(
                                                participantFields,
                                                primary,
                                              ),
                                              bookingAnswers: answerPayload(
                                                bookingFields,
                                                booking,
                                              ),
                                              bookingFileIds:
                                                  booking.fileIdsByField,
                                              participantLimit: widget
                                                  .trip
                                                  .maxParticipantsPerReservation,
                                              participantFields:
                                                  participantFields,
                                            )
                                          : ReviewReservationPage(
                                              tripId: widget.tripId,
                                              formVersionId: form.id,
                                              trip: widget.trip,
                                              participants: [primary],
                                              participantAnswersByOrder: [
                                                answerPayload(
                                                  participantFields,
                                                  primary,
                                                ),
                                              ],
                                              bookingAnswers: answerPayload(
                                                bookingFields,
                                                booking,
                                              ),
                                              bookingFileIds:
                                                  booking.fileIdsByField,
                                            ),
                                    ),
                                  );
                                }
                              : null,
                          child: LocalizedText(
                            companions
                                ? 'Continue to participants'
                                : 'Review reservation',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

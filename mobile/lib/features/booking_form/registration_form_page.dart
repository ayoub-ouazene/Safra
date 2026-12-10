import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/trip_models.dart';
import '../../data/models/registration_models.dart';
import '../../providers/form_providers.dart';
import '../profile/profile_cubit.dart';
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
import '../profile/traveler_contact_fields.dart'
    show calendarDate, displayAlgerianPhone;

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
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  int _prefillRevision = 0;
  bool accepted = false;

  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _registerAsMe(
    List<RegistrationFormField> participantFields,
    List<RegistrationFormField> bookingFields,
  ) {
    final profile = context.read<ProfileCubit>().state.travelerProfile;
    if (profile == null) return;
    final email = context.read<ProfileCubit>().state.identity?.email;
    setState(() {
      _nameController.text = profile.fullName;
      _phoneController.text = displayAlgerianPhone(profile.phone);
      primary.fullName = profile.fullName;
      primary.phone = profile.phone;
      primary.email = email;
      primary.dateOfBirth = profile.birthDate == null
          ? null
          : calendarDate(profile.birthDate!);
      for (final (fields, draft) in [
        (participantFields, primary),
        (bookingFields, booking),
      ]) {
        for (final field in fields) {
          final label = field.label.toLowerCase();
          if (label.contains('emergency') || label.contains('companion')) {
            continue;
          }
          if (field.fieldType == 'email' && email != null) {
            draft.answers[field.id] = email;
          } else if (field.fieldType == 'phone' &&
              profile.phone != null &&
              (label.contains('phone') ||
                  label.contains('téléphone') ||
                  label.contains('هاتف'))) {
            draft.answers[field.id] = formPhoneAnswer(profile.phone!);
          } else if (field.fieldType == 'date' &&
              primary.dateOfBirth != null &&
              (label.contains('birth') ||
                  label.contains('naissance') ||
                  label.contains('ميلاد'))) {
            draft.answers[field.id] = primary.dateOfBirth;
          } else if (field.fieldType == 'text' &&
              (label.contains('full name') ||
                  label.contains('identity name') ||
                  label.contains('nom complet') ||
                  label.contains('الاسم الكامل'))) {
            draft.answers[field.id] = profile.fullName;
          }
        }
      }
      _prefillRevision++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(publicRegistrationFormProvider(widget.tripId));
    final profileState = context.watch<ProfileCubit>().state;
    return Scaffold(
      appBar: const SafraPageAppBar(title: 'Trip Registration'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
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
                        OutlinedButton.icon(
                          onPressed:
                              profileState.travelerProfile == null ||
                                  profileState.status ==
                                      ProfileStatus.initial ||
                                  profileState.status == ProfileStatus.loading
                              ? null
                              : () => _registerAsMe(
                                  participantFields,
                                  bookingFields,
                                ),
                          icon: const Icon(Icons.person_outline),
                          label: const LocalizedText('Register as me'),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _nameController,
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
                          controller: _phoneController,
                          decoration: InputDecoration(
                            labelText: translateUi(context, 'Phone number'),
                          ),
                          keyboardType: TextInputType.phone,
                          validator: (v) =>
                              v == null ||
                                  v.isEmpty ||
                                  normalizedFormPhone(v) != null
                              ? null
                              : translateUi(
                                  context,
                                  'Enter a valid Algerian phone number',
                                ),
                          onChanged: (v) => primary.phone = v.trim().isEmpty
                              ? null
                              : normalizedFormPhone(v) ?? v.trim(),
                        ),
                        const SizedBox(height: 16),
                        DynamicAnswers(
                          key: ValueKey('booking-$_prefillRevision'),
                          tripId: widget.tripId,
                          fields: bookingFields,
                          draft: booking,
                        ),
                        DynamicAnswers(
                          key: ValueKey('participant-$_prefillRevision'),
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

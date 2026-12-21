import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../data/models/registration_models.dart';
import '../../data/models/trip_models.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../booking_form/dynamic_answers.dart';
import '../booking_form/registration_contact_question.dart';
import '../reservations/review_reservation_page.dart';
import 'participant_draft.dart';

class ParticipantsPage extends StatefulWidget {
  const ParticipantsPage({
    super.key,
    required this.tripId,
    required this.formVersionId,
    required this.trip,
    required this.primary,
    required this.primaryAnswers,
    required this.bookingAnswers,
    required this.bookingFileIds,
    required this.participantLimit,
    this.participantFields = const [],
    this.attempt,
  });
  final String tripId;
  final String formVersionId;
  final Trip trip;
  final ParticipantDraft primary;
  final List<Map<String, dynamic>> primaryAnswers;
  final List<Map<String, dynamic>> bookingAnswers;
  final Map<String, List<String>> bookingFileIds;
  final int participantLimit;
  final List<RegistrationFormField> participantFields;
  final ReservationSubmissionAttempt? attempt;
  @override
  State<ParticipantsPage> createState() => _ParticipantsState();
}

class _ParticipantsState extends State<ParticipantsPage> {
  final formKey = GlobalKey<FormState>();
  final companions = <ParticipantDraft>[];
  late final _attempt = widget.attempt ?? ReservationSubmissionAttempt();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: const SafraPageAppBar(title: 'Participants'),
    body: SafeArea(
      child: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          children: [
            LocalizedText('Travel together', style: SafraTypography.pageTitle),
            LocalizedText(
              'Up to ${widget.participantLimit} travelers, including you. Each companion answers the same participant questions.',
            ),
            const SizedBox(height: 16),
            SafraSurfaceCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.person_outline),
                title: LocalizedText(widget.primary.fullName, translate: false),
                subtitle: const LocalizedText('Primary traveler'),
              ),
            ),
            for (final person in companions)
              Padding(
                key: ObjectKey(person),
                padding: const EdgeInsets.only(top: 16),
                child: SafraSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: LocalizedText(
                              'Companion ${companions.indexOf(person) + 1}',
                              style: SafraTypography.cardTitle,
                            ),
                          ),
                          IconButton(
                            tooltip: translateUi(context, 'Remove companion'),
                            onPressed: () =>
                                setState(() => companions.remove(person)),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      TextFormField(
                        initialValue: person.fullName,
                        decoration: RegistrationContactQuestion.companionName
                            .decoration(context),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? translateUi(context, 'Enter a full name.')
                            : null,
                        onChanged: (v) => person.fullName = v.trim(),
                      ),
                      const SizedBox(height: 16),
                      DynamicAnswers(
                        tripId: widget.tripId,
                        fields: widget.participantFields,
                        draft: person,
                      ),
                    ],
                  ),
                ),
              ),
            if (companions.length + 1 < widget.participantLimit)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: OutlinedButton.icon(
                  onPressed: () => setState(
                    () => companions.add(ParticipantDraft(fullName: '')),
                  ),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const LocalizedText('Add companion'),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ReviewReservationPage(
                      attempt: _attempt,
                      tripId: widget.tripId,
                      formVersionId: widget.formVersionId,
                      trip: widget.trip,
                      participants: [widget.primary, ...companions],
                      participantAnswersByOrder: [
                        widget.primaryAnswers,
                        ...companions.map(
                          (p) => answerPayload(widget.participantFields, p),
                        ),
                      ],
                      bookingAnswers: widget.bookingAnswers,
                      bookingFileIds: widget.bookingFileIds,
                    ),
                  ),
                );
              },
              child: const LocalizedText('Review Reservation'),
            ),
          ],
        ),
      ),
    ),
  );
}

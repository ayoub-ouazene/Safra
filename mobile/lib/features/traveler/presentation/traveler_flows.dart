import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_providers.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../shared/domain/repositories.dart';
import '../../shared/domain/safra_models.dart';

String _status(ReservationStatus value) => value.name.replaceAllMapped(
  RegExp(r'([A-Z])'),
  (m) => ' ${m.group(1)!.toLowerCase()}',
);

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.tripId});
  final String tripId;
  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) => FutureBuilder<TripDetail>(
    future: ref.read(tripRepositoryProvider).getTrip(tripId),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      if (snapshot.hasError || !snapshot.hasData)
        return const Scaffold(body: Center(child: Text('Trip unavailable')));
      final trip = snapshot.data!;
      return Scaffold(
        appBar: AppBar(title: const Text('Trip details')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (trip.coverImage != null)
              Image.asset(
                trip.coverImage!.url,
                height: 210,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 120,
                  child: Icon(Icons.image_not_supported_outlined, size: 48),
                ),
              ),
            const SizedBox(height: 16),
            Text(trip.title, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(
              '${trip.agency.name} · ${trip.agency.verificationStatus == VerificationStatus.verified ? 'Manually verified' : 'Verification pending'}',
            ),
            const SizedBox(height: 8),
            Text(
              'Verification is a manual Safra status, not a safety guarantee.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            Card(
              color: SafraColors.sage,
              child: Padding(
                padding: const EdgeInsets.all(SafraSpacing.md),
                child: Column(
                  children: [
                    _InfoRow(
                      'Route',
                      '${trip.departure.city} → ${trip.destination.city}',
                    ),
                    _InfoRow(
                      'Dates',
                      '${trip.startsAt.toLocal().toString().split(' ').first} – ${trip.endsAt.toLocal().toString().split(' ').first}',
                    ),
                    _InfoRow('Duration', '${trip.durationDays} days'),
                    _InfoRow('Places remaining', '${trip.availableSeats}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${trip.pricePerPersonDzd.toStringAsFixed(0)} DZD / person',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: SafraColors.primary,
              ),
            ),
            _Section('About this trip', trip.description),
            _Bullets('Included', trip.includedServices),
            _Bullets('Not included', trip.excludedServices),
            if (trip.scheduleDescription != null)
              _Section('Schedule', trip.scheduleDescription!),
            if (trip.requirementsDescription != null)
              _Section('Requirements', trip.requirementsDescription!),
            const SizedBox(height: 16),
            FilledButton(
              onPressed:
                  trip.status != TripStatus.published ||
                      trip.availableSeats == 0
                  ? null
                  : () => context.push('/trips/${trip.id}/book'),
              child: Text(
                trip.status == TripStatus.cancelled
                    ? 'Trip cancelled'
                    : 'Request a reservation',
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        SizedBox(
          width: 130,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.body);
  final String title, body;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(c).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(body),
      ],
    ),
  );
}

class _Bullets extends StatelessWidget {
  const _Bullets(this.title, this.items);
  final String title;
  final List<String> items;
  @override
  Widget build(BuildContext c) => _Section(
    title,
    items.isEmpty
        ? 'None listed'
        : items.map((x) => '• $x').join('\n'),
  );
}

final class MockFileStorage implements FileStorage {
  @override
  Future<FileMetadata> pickAndStore({required String fieldId}) async =>
      FileMetadata(
        id: 'file-$fieldId',
        name: 'attachment.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1024,
        objectKey: 'mock/$fieldId/attachment.pdf',
      );
}

final class BookingDraft {
  BookingDraft({required this.form, required this.answers});
  final DynamicFormVersion form;
  final List<Answer> answers;
}

final Map<String, BookingDraft> bookingDrafts = {};

class ReservationSubmittedScreen extends StatelessWidget {
  const ReservationSubmittedScreen({super.key, required this.reservationId});
  final String reservationId;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Request submitted')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle,
              size: 72,
              color: SafraColors.primary,
            ),
            const SizedBox(height: 16),
            const Text('Your request has been submitted.'),
            const SizedBox(height: 8),
            Text('Reference: $reservationId'),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => context.go('/reservations/$reservationId'),
              child: const Text('View request'),
            ),
          ],
        ),
      ),
    ),
  );
}

class DynamicRegistrationScreen extends ConsumerStatefulWidget {
  const DynamicRegistrationScreen({super.key, required this.tripId});
  final String tripId;
  @override
  ConsumerState<DynamicRegistrationScreen> createState() =>
      _DynamicRegistrationState();
}

class _DynamicRegistrationState
    extends ConsumerState<DynamicRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _values = {};
  DynamicFormVersion? _form;
  FileStorage get _fileStorage => MockFileStorage();
  @override
  Widget build(BuildContext context) => FutureBuilder<DynamicFormVersion>(
    future: ref.read(tripRepositoryProvider).getRegistrationForm(widget.tripId),
    builder: (context, snapshot) {
      if (!snapshot.hasData)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      _form ??= snapshot.data;
      final form = _form!;
      return Scaffold(
        appBar: AppBar(title: Text(form.title)),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (form.instructions != null)
                Card(
                  color: SafraColors.paleYellow,
                  child: Padding(
                    padding: const EdgeInsets.all(SafraSpacing.md),
                    child: Text(form.instructions!),
                  ),
                ),
              const SizedBox(height: 20),
              ...form.fields.map(_field),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) {
                    bookingDrafts[widget.tripId] = BookingDraft(
                      form: form,
                      answers: [
                        for (final field in form.fields.where(
                          (f) => f.answerScope == AnswerScope.booking,
                        ))
                          if (_values[field.id] != null)
                            Answer(
                              id: 'answer-${field.id}',
                              fieldId: field.id,
                              value: _values[field.id],
                            ),
                      ],
                    );
                    context.push('/trips/${widget.tripId}/book/companions');
                  }
                },
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      );
    },
  );
  Widget _field(DynamicFormField field) {
    final requiredMark = field.isRequired ? ' *' : '';
    if (field.fieldType == FormFieldType.singleChoice)
      return DropdownButtonFormField<String>(
        decoration: InputDecoration(labelText: field.label + requiredMark),
        items: field.options
            .map((x) => DropdownMenuItem(value: x, child: Text(x)))
            .toList(),
        onChanged: (v) => _values[field.id] = v,
        validator: field.isRequired
            ? (v) => v == null ? 'Required' : null
            : null,
      );
    if (field.fieldType == FormFieldType.multipleChoice)
      return FormField<List<String>>(
        validator: field.isRequired
            ? (v) => v == null || v.isEmpty ? 'Select at least one' : null
            : null,
        builder: (state) => InputDecorator(
          decoration: InputDecoration(
            labelText: field.label + requiredMark,
            errorText: state.errorText,
          ),
          child: Column(
            children: field.options
                .map(
                  (option) => CheckboxListTile(
                    value: (_values[field.id] as List<String>? ?? []).contains(
                      option,
                    ),
                    title: Text(option),
                    onChanged: (checked) {
                      final List<String> list = [
                        ...(_values[field.id] as List<String>? ?? <String>[]),
                      ];
                      checked == true ? list.add(option) : list.remove(option);
                      _values[field.id] = list;
                      state.didChange(list);
                    },
                  ),
                )
                .toList(),
          ),
        ),
      );
    if (field.fieldType == FormFieldType.boolean)
      return FormField<bool>(
        initialValue: false,
        validator: field.isRequired
            ? (v) => v == true ? null : 'Required'
            : null,
        builder: (state) => CheckboxListTile(
          title: Text(field.label + requiredMark),
          value: _values[field.id] as bool? ?? false,
          onChanged: (v) {
            _values[field.id] = v;
            state.didChange(v);
            setState(() {});
          },
          subtitle: state.errorText == null
              ? null
              : Text(
                  state.errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
        ),
      );
    if (field.fieldType == FormFieldType.date)
      return TextFormField(
        decoration: InputDecoration(
          labelText: field.label + requiredMark,
          helperText: field.helpText,
        ),
        readOnly: true,
        controller: TextEditingController(
          text: _values[field.id]?.toString() ?? '',
        ),
        onTap: () async {
          final d = await showDatePicker(
            context: context,
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
            initialDate: DateTime.now(),
          );
          if (d != null)
            setState(
              () => _values[field.id] = d.toIso8601String().split('T').first,
            );
        },
        validator: field.isRequired
            ? (v) => (v == null || v.isEmpty) ? 'Required' : null
            : null,
      );
    if (field.fieldType == FormFieldType.file)
      return FormField<FileMetadata>(
        validator: field.isRequired
            ? (v) => v == null ? 'Required' : null
            : null,
        builder: (state) => ListTile(
          title: Text(field.label + requiredMark),
          subtitle: Text(
            (_values[field.id] as FileMetadata?)?.name ?? 'No file selected',
          ),
          trailing: OutlinedButton(
            onPressed: () async {
              final file = await _fileStorage.pickAndStore(fieldId: field.id);
              _values[field.id] = file;
              state.didChange(file);
              setState(() {});
            },
            child: const Text('Choose'),
          ),
        ),
      );
    return TextFormField(
      decoration: InputDecoration(
        labelText: field.label + requiredMark,
        helperText: field.helpText,
      ),
      keyboardType: field.fieldType == FormFieldType.number
          ? TextInputType.number
          : field.fieldType == FormFieldType.email
          ? TextInputType.emailAddress
          : TextInputType.text,
      maxLines: field.fieldType == FormFieldType.textarea ? 4 : 1,
      onChanged: (v) => _values[field.id] = v,
      validator: field.isRequired
          ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
          : null,
    );
  }
}

class CompanionScreen extends ConsumerStatefulWidget {
  const CompanionScreen({super.key, required this.tripId});
  final String tripId;
  @override
  ConsumerState<CompanionScreen> createState() => _CompanionState();
}

class _CompanionState extends ConsumerState<CompanionScreen> {
  final _name = TextEditingController();
  final List<Participant> _companions = [];
  bool _submitting = false;
  @override
  Widget build(BuildContext context) => FutureBuilder<TripDetail>(
    future: ref.read(tripRepositoryProvider).getTrip(widget.tripId),
    builder: (context, snapshot) {
      if (!snapshot.hasData)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      final trip = snapshot.data!;
      return Scaffold(
        appBar: AppBar(title: const Text('Add companions')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              'Primary traveler',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Text('You are the primary traveler for this request.'),
            for (final person in _companions)
              ListTile(
                title: Text(person.fullName),
                trailing: IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => setState(() => _companions.remove(person)),
                ),
              ),
            if (!trip.allowCompanions)
              const Text('This trip does not allow companions.'),
            if (trip.allowCompanions &&
                _companions.length + 1 < trip.maxParticipantsPerReservation)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Companion full name',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      if (_name.text.trim().isNotEmpty)
                        setState(() {
                          _companions.add(
                            Participant(
                              id: 'companion-${_companions.length}',
                              fullName: _name.text.trim(),
                              isPrimary: false,
                            ),
                          );
                          _name.clear();
                        });
                    },
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            Text(
              '${_companions.length + 1}/${trip.maxParticipantsPerReservation} participants',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submitting
                  ? null
                  : () async {
                      setState(() => _submitting = true);
                      final people = [
                        const Participant(
                          id: 'primary',
                          fullName: 'Current traveler',
                          isPrimary: true,
                        ),
                        ..._companions,
                      ];
                      final draft = bookingDrafts[widget.tripId];
                      if (draft == null) {
                        setState(() => _submitting = false);
                        return;
                      }
                      final answers = [
                        ...draft.answers,
                        for (final person in people)
                          for (final field in draft.form.fields.where(
                            (f) => f.answerScope == AnswerScope.participant,
                          ))
                            if (field.fieldType == FormFieldType.text &&
                                field.fieldKey == 'full_name')
                              Answer(
                                id: 'answer-${person.id}-${field.id}',
                                fieldId: field.id,
                                value: person.fullName,
                                participantId: person.id,
                              ),
                      ];
                      try {
                        final reservation = await ref
                            .read(reservationRepositoryProvider)
                            .submitReservation(
                              tripId: widget.tripId,
                              formVersionId: draft.form.id,
                              participants: people,
                              answers: answers,
                              idempotencyKey:
                                  'request-${DateTime.now().millisecondsSinceEpoch}',
                            );
                        if (context.mounted)
                          context.go(
                            '/reservations/${reservation.id}/submitted',
                          );
                      } catch (e) {
                        if (context.mounted)
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(e.toString())));
                        setState(() => _submitting = false);
                      }
                    },
              child: Text(_submitting ? 'Submitting…' : 'Submit request'),
            ),
          ],
        ),
      );
    },
  );
}

class ReservationsScreen extends ConsumerWidget {
  const ReservationsScreen({super.key});
  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) => FutureBuilder<List<Reservation>>(
    future: ref.read(reservationRepositoryProvider).getMyReservations(),
    builder: (context, snapshot) {
      if (!snapshot.hasData)
        return const Center(child: CircularProgressIndicator());
      final items = snapshot.data!;
      if (items.isEmpty)
        return const Center(child: Text('No reservations yet'));
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final reservation in items)
            Card(
              child: ListTile(
                title: Text(reservation.trip.title),
                subtitle: Text(
                  '${reservation.referenceCode} · ${_status(reservation.status)}',
                ),
                onTap: () => context.push('/reservations/${reservation.id}'),
              ),
            ),
        ],
      );
    },
  );
}

class ReservationDetailScreen extends ConsumerWidget {
  const ReservationDetailScreen({super.key, required this.reservationId});
  final String reservationId;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      FutureBuilder<Reservation>(
        future: ref
            .read(reservationRepositoryProvider)
            .getReservation(reservationId),
        builder: (context, s) {
          if (!s.hasData)
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          final r = s.data!;
          return Scaffold(
            appBar: AppBar(title: const Text('Reservation')),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  r.referenceCode,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(_status(r.status)),
                Text('${r.participants.length} participant(s)'),
                ...r.statusHistory.map(
                  (h) => ListTile(
                    title: Text(_status(h.toStatus)),
                    subtitle: Text(h.createdAt.toLocal().toString()),
                  ),
                ),
                if (r.status != ReservationStatus.cancelledByTraveler)
                  FilledButton(
                    onPressed: () =>
                        context.push('/reservations/${r.id}/withdraw'),
                    child: const Text('Withdraw request'),
                  ),
              ],
            ),
          );
        },
      );
}

class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key, required this.reservationId});
  final String reservationId;
  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawState();
}

class _WithdrawState extends ConsumerState<WithdrawScreen> {
  final reason = TextEditingController();
  bool busy = false;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Withdraw reservation')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text(
            'This action is sent to Safra and the agency. No refund is handled in the app.',
          ),
          TextField(
            controller: reason,
            decoration: const InputDecoration(labelText: 'Optional reason'),
            maxLines: 3,
          ),
          const Spacer(),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    try {
                      await ref
                          .read(reservationRepositoryProvider)
                          .withdrawReservation(
                            widget.reservationId,
                            reason: reason.text,
                          );
                      if (c.mounted)
                        c.go('/reservations/${widget.reservationId}');
                    } catch (_) {
                      if (c.mounted)
                        ScaffoldMessenger.of(c).showSnackBar(
                          const SnackBar(
                            content: Text('Could not withdraw. Try again.'),
                          ),
                        );
                      setState(() => busy = false);
                    }
                  },
            child: const Text('Confirm withdrawal'),
          ),
        ],
      ),
    ),
  );
}

class AnnouncementsScreen extends ConsumerWidget {
  const AnnouncementsScreen({super.key, required this.tripId});
  final String tripId;
  @override
  Widget build(BuildContext c, WidgetRef ref) =>
      FutureBuilder<List<Announcement>>(
        future: ref.read(announcementRepositoryProvider).getForTrip(tripId),
        builder: (c, s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!s.hasData) const Center(child: CircularProgressIndicator()),
            ...?s.data?.map(
              (a) => Card(
                child: ListTile(
                  title: Text(a.title),
                  subtitle: Text(a.body),
                  trailing: Text(
                    a.publishedAt.toLocal().toString().split(' ').first,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) =>
      FutureBuilder<List<NotificationItem>>(
        future: ref.read(notificationRepositoryProvider).getInbox(),
        builder: (c, s) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (!s.hasData) const Center(child: CircularProgressIndicator()),
            ...?s.data?.map(
              (n) => Card(
                child: ListTile(
                  title: Text(n.title),
                  subtitle: Text(n.body),
                  onTap: () =>
                      ref.read(notificationRepositoryProvider).markRead(n.id),
                ),
              ),
            ),
          ],
        ),
      );
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) => FutureBuilder<TravelerProfile>(
    future: ref.read(profileRepositoryProvider).getProfile(),
    builder: (c, s) => ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!s.hasData) const Center(child: CircularProgressIndicator()),
        if (s.hasData) ...[
          Text(s.data!.fullName, style: Theme.of(c).textTheme.headlineSmall),
          Text(s.data!.email ?? ''),
          Text(s.data!.phone ?? ''),
          const Divider(),
          const ListTile(
            title: Text('Language'),
            subtitle: Text('Device preference'),
          ),
          const ListTile(
            title: Text('Theme'),
            subtitle: Text('Device preference'),
          ),
          OutlinedButton(
            onPressed: () => showAboutDialog(
              context: c,
              applicationName: 'Safra',
              applicationVersion: 'MVP',
            ),
            child: const Text('About Safra'),
          ),
        ],
      ],
    ),
  );
}

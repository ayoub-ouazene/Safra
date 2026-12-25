import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_client_provider.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/l10n.dart';
import '../../providers/offline_cache_providers.dart';
import '../agency/public_agency_profile_page.dart';

class ReportAgencyPage extends ConsumerStatefulWidget {
  const ReportAgencyPage({required this.agencyId, super.key});
  final String agencyId;

  @override
  ConsumerState<ReportAgencyPage> createState() => _ReportAgencyPageState();
}

class _ReportAgencyPageState extends ConsumerState<ReportAgencyPage> {
  final _form = GlobalKey<FormState>();
  final _description = TextEditingController();
  String? _category;
  String? _submissionKey;
  (String, String)? _lastAttempt;
  String? _error;
  bool _sending = false;
  bool _sent = false;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || _sent || !(_form.currentState?.validate() ?? false)) return;
    if (ref.read(offlineAccountProvider)?.role != 'traveler') return;
    final body = _description.text.trim();
    final attempt = (_category!, body);
    // Reuse the key after a timeout: the server may already have saved it.
    if (_lastAttempt != attempt) {
      _submissionKey = const Uuid().v4();
      _lastAttempt = attempt;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(apiClientProvider)
          .post(
            '/agencies/${widget.agencyId}/reports',
            data: {
              'category': _category,
              'description': body,
              'idempotency_key': _submissionKey,
            },
          );
      if (!mounted) return;
      setState(() => _sent = true);
      _description.clear();
    } catch (error) {
      if (!mounted) return;
      final code = error is ApiException ? error.code : null;
      setState(() {
        _error = switch (code) {
          'REPORT_LIMIT_REACHED' => context.l10n.agencyReportRateLimit,
          'AGENCY_NOT_FOUND' => context.l10n.publicAgencyUnavailable,
          _ => context.l10n.agencyReportFailed,
        };
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/agencies/${widget.agencyId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canReport = ref.watch(offlineAccountProvider)?.role == 'traveler';
    final offline =
        ref.watch(connectionStatusProvider) == SafraConnection.offline;
    final request = (widget.agencyId, null as String?);
    final profile = ref.watch(publicAgencyProfileProvider(request));
    return Scaffold(
      appBar: SafraPageAppBar(
        title: l10n.agencyReportTitle,
        fallbackPath: '/traveler',
      ),
      body: !canReport
          ? const SizedBox.shrink()
          : _sent
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(SafraSpacing.screen),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: const BoxDecoration(
                        color: SafraColors.sage,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.task_alt_rounded,
                        size: 44,
                        color: SafraColors.primary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      l10n.agencyReportSentTitle,
                      textAlign: TextAlign.center,
                      style: SafraTypography.pageTitle,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.agencyReportSentBody,
                      textAlign: TextAlign.center,
                      style: SafraTypography.secondary,
                    ),
                    const SizedBox(height: 28),
                    FilledButton(
                      onPressed: _close,
                      child: Text(l10n.agencyReportDone),
                    ),
                  ],
                ),
              ),
            )
          : profile.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(SafraSpacing.screen),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.publicAgencyUnavailable,
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(
                          publicAgencyProfileProvider(request),
                        ),
                        child: Text(l10n.agencyReportRetry),
                      ),
                    ],
                  ),
                ),
              ),
              data: (agency) => Form(
                key: _form,
                child: ListView(
                  padding: const EdgeInsets.all(SafraSpacing.screen),
                  children: [
                    Text(
                      l10n.agencyReportIntro,
                      style: SafraTypography.secondary,
                    ),
                    const SizedBox(height: 20),
                    SafraSurfaceCard(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.business_outlined,
                            color: SafraColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              agency.name,
                              style: SafraTypography.cardTitle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.agencyReportCategory,
                      ),
                      items:
                          {
                                'safety': l10n.agencyReportSafety,
                                'misleading_listing':
                                    l10n.agencyReportMisleading,
                                'payment': l10n.agencyReportPayment,
                                'conduct': l10n.agencyReportConduct,
                                'other': l10n.agencyReportOther,
                              }.entries
                              .map(
                                (entry) => DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(
                                    entry.value,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                      onChanged: _sending
                          ? null
                          : (value) => setState(() => _category = value),
                      validator: (value) => value == null
                          ? l10n.agencyReportChooseCategory
                          : null,
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _description,
                      enabled: !_sending,
                      minLines: 6,
                      maxLines: 12,
                      maxLength: 4000,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.agencyReportDescription,
                        alignLabelWithHint: true,
                        hintText: l10n.agencyReportHint,
                      ),
                      validator: (value) =>
                          (value?.trim().runes.length ?? 0) < 20
                          ? l10n.agencyReportDescriptionShort
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lock_outline,
                          size: 17,
                          color: SafraColors.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.agencyReportPrivacy,
                            style: SafraTypography.caption,
                          ),
                        ),
                      ],
                    ),
                    if (offline || _error != null) ...[
                      const SizedBox(height: 20),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          offline ? l10n.agencyReportOffline : _error!,
                          style: const TextStyle(color: SafraColors.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: _sending || offline ? null : _submit,
                      icon: _sending
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_outlined, size: 18),
                      label: Text(
                        _sending
                            ? l10n.agencyReportSending
                            : l10n.agencyReportSubmit,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }
}

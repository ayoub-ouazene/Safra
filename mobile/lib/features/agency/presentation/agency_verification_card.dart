import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n.dart';
import '../../../core/network/api_client.dart';
import '../../../providers/api_providers.dart';
import '../agency_models.dart';
import '../agency_provider.dart';

class AgencyVerificationCard extends ConsumerStatefulWidget {
  const AgencyVerificationCard({super.key, required this.profile});
  final AgencyProfile profile;

  @override
  ConsumerState<AgencyVerificationCard> createState() =>
      _AgencyVerificationCardState();
}

class _AgencyVerificationCardState
    extends ConsumerState<AgencyVerificationCard> {
  final _documents = <({String id, String name, String kind})>[];
  String _kind = 'business_registration';
  bool _busy = false;
  String? _error;

  Future<void> _addDocument() async {
    if (_busy || _documents.length >= 5) return;
    final files = await FilePicker.pickFiles();
    if (!mounted || files.isEmpty) return;
    final file = files.first;
    final mime = switch (file.extension?.toLowerCase()) {
      'pdf' => 'application/pdf',
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
    final size = await file.length();
    if (mime == null || size < 1 || size > 10 * 1024 * 1024) {
      setState(() => _error = context.l10n.agencyVerificationFileInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(filesRepositoryProvider)
          .uploadAgencyVerificationFile(
            filename: file.name,
            mimeType: mime,
            bytes: await file.readAsBytes(),
          );
      if (!mounted) return;
      setState(() => _documents.add((id: id, name: file.name, kind: _kind)));
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.agencyVerificationUploadFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || _documents.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(agencyRepositoryProvider).submitVerification([
        for (final item in _documents)
          {'file_asset_id': item.id, 'kind': item.kind},
      ]);
      ref.invalidate(agencyProfileProvider);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'VERIFICATION_PENDING' ||
          error.code == 'ALREADY_VERIFIED') {
        ref.invalidate(agencyProfileProvider);
        return;
      }
      setState(() {
        _error = error.code == 'DOCUMENT_INVALID'
            ? context.l10n.agencyVerificationDocumentInvalid
            : context.l10n.agencyVerificationSubmitFailed;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.agencyVerificationSubmitFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = widget.profile.verificationStatus;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.agencyVerificationTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(switch (status) {
              'verified' => l10n.agencyVerificationVerified,
              'under_review' => l10n.agencyVerificationPending,
              'rejected' => l10n.agencyVerificationRejected,
              _ => l10n.agencyVerificationUnverified,
            }),
            if (status == 'rejected' && widget.profile.reviewNote != null)
              Text(widget.profile.reviewNote!),
            if (status != 'verified' && status != 'under_review') ...[
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _kind,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: l10n.agencyVerificationDocumentType,
                ),
                items: [
                  DropdownMenuItem(
                    value: 'business_registration',
                    child: Text(l10n.agencyVerificationBusinessRegistration),
                  ),
                  DropdownMenuItem(
                    value: 'operating_license',
                    child: Text(l10n.agencyVerificationOperatingLicense),
                  ),
                  DropdownMenuItem(
                    value: 'other',
                    child: Text(l10n.agencyVerificationOther),
                  ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _kind = value);
                      },
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : _addDocument,
                icon: const Icon(Icons.attach_file_outlined),
                label: Text(l10n.agencyVerificationAddDocument),
              ),
              for (var i = 0; i < _documents.length; i++)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.description_outlined),
                  title: Text(
                    _documents[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: l10n.agencyVerificationRemoveDocument,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _documents.removeAt(i)),
                    icon: const Icon(Icons.close),
                  ),
                ),
              if (_documents.isNotEmpty) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: Text(l10n.agencyVerificationSubmit),
                ),
              ],
              if (_busy) const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

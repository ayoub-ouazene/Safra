import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client_provider.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/formatters.dart';
import '../../l10n/l10n.dart';

class AgencyReview {
  const AgencyReview(this.rating, this.comment);

  factory AgencyReview.fromJson(Map<String, dynamic> json) =>
      AgencyReview(json['rating'] as int, json['comment'] as String?);

  final int rating;
  final String? comment;
}

typedef ReviewPage = ({double? average, int total, List<AgencyReview> items});
const _pageSize = 5;
final _reviews = FutureProvider.autoDispose.family<ReviewPage, (String, int)>((
  ref,
  key,
) async {
  final response = await ref
      .watch(apiClientProvider)
      .get(
        '/agencies/${key.$1}/reviews',
        queryParameters: {'offset': key.$2, 'limit': _pageSize},
      );
  final json = response.data as Map<String, dynamic>;
  return (
    average: (json['average'] as num?)?.toDouble(),
    total: json['total'] as int,
    items: (json['items'] as List)
        .cast<Map<String, dynamic>>()
        .map(AgencyReview.fromJson)
        .toList(),
  );
});

class AgencyReviewsCard extends ConsumerStatefulWidget {
  const AgencyReviewsCard({required this.agencyId, super.key});
  final String agencyId;

  @override
  ConsumerState<AgencyReviewsCard> createState() => _AgencyReviewsCardState();
}

class _AgencyReviewsCardState extends ConsumerState<AgencyReviewsCard> {
  int offset = 0;

  @override
  void didUpdateWidget(AgencyReviewsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.agencyId != widget.agencyId) offset = 0;
  }

  @override
  Widget build(BuildContext context) {
    final provider = _reviews((widget.agencyId, offset));
    final page = ref.watch(provider);
    if (page.valueOrNull?.total == 0 ||
        (offset == 0 && page.isLoading && !page.hasValue)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SafraSurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.reviewsTitle, style: SafraTypography.cardTitle),
            const SizedBox(height: 8),
            page.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.reviewError),
                  TextButton(
                    onPressed: () => ref.invalidate(provider),
                    child: Text(l10n.uiRetry),
                  ),
                ],
              ),
              data: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (data.average case final average?)
                    Text(
                      l10n.reviewSummary(
                        localizedNumber(context, (average * 10).round() / 10),
                        localizedNumber(context, data.total),
                      ),
                    ),
                  for (final review in data.items) ...[
                    const Divider(),
                    Semantics(
                      label: l10n.reviewStars(
                        localizedNumber(context, review.rating),
                      ),
                      child: ExcludeSemantics(
                        child: Text(
                          '★' * review.rating + '☆' * (5 - review.rating),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    if (review.comment case final comment?) Text(comment),
                  ],
                  Wrap(
                    children: [
                      if (offset > 0)
                        TextButton(
                          onPressed: () => setState(() => offset -= _pageSize),
                          child: Text(l10n.reviewPrevious),
                        ),
                      if (offset + _pageSize < data.total)
                        TextButton(
                          onPressed: () => setState(() => offset += _pageSize),
                          child: Text(l10n.reviewNext),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AgencyReviewEditor extends ConsumerStatefulWidget {
  const AgencyReviewEditor({
    required this.reservationId,
    required this.agencyId,
    super.key,
  });
  final String reservationId;
  final String agencyId;

  @override
  ConsumerState<AgencyReviewEditor> createState() => _AgencyReviewEditorState();
}

class _AgencyReviewEditorState extends ConsumerState<AgencyReviewEditor> {
  final _comment = TextEditingController();
  int _rating = 0;
  bool _existing = false;
  bool _loading = true;
  bool _loadFailed = false;
  bool _saveFailed = false;
  bool _saving = false;
  String get _path => '/me/reservations/${widget.reservationId}/agency-review';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final response = await ref.read(apiClientProvider).get(_path);
      if (!mounted) return;
      if (response.data case final Map<String, dynamic> json) {
        final review = AgencyReview.fromJson(json);
        _existing = true;
        _rating = review.rating;
        _comment.text = review.comment ?? '';
      }
    } catch (_) {
      if (mounted) _loadFailed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _rating == 0) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await ref
          .read(apiClientProvider)
          .put(
            _path,
            data: {'rating': _rating, 'comment': _comment.text.trim()},
          );
      if (!mounted) return;
      ref.invalidate(_reviews((widget.agencyId, 0)));
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      scrollable: true,
      title: Text(_existing ? l10n.reviewEdit : l10n.reviewAction),
      content: _loading
          ? const LinearProgressIndicator()
          : _loadFailed
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.reviewError),
                TextButton(onPressed: _load, child: Text(l10n.uiRetry)),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        tooltip: l10n.reviewStars(localizedNumber(context, i)),
                        isSelected: i <= _rating,
                        selectedIcon: Icon(
                          Icons.star,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        icon: const Icon(Icons.star_border),
                        onPressed: _saving
                            ? null
                            : () => setState(() => _rating = i),
                      ),
                  ],
                ),
                TextField(
                  controller: _comment,
                  enabled: !_saving,
                  maxLength: 1500,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: l10n.reviewComment),
                ),
                if (_saveFailed) Text(l10n.reviewSaveError),
              ],
            ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: Text(l10n.uiCancel),
        ),
        FilledButton(
          onPressed: _loading || _saving || _loadFailed || _rating == 0
              ? null
              : _save,
          child: Text(l10n.uiSaveChanges),
        ),
      ],
    );
  }
}

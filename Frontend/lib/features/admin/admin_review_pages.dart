import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/status_views.dart';
import '../../models/review.dart';
import '../../services/admin_api.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/async_view.dart';
import '../shared/rating_widgets.dart';
import 'admin_scaffold.dart';

/// `/admin/bewertungen?sterne=1..5`: average, distribution and all ratings.
class AdminReviewsPage extends StatelessWidget {
  const AdminReviewsPage({super.key, this.rating});

  final int? rating;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.reviews,
      title: l10n.adminNavReviews,
      child: AsyncView<({List<Review> items, ReviewSummary summary, bool hasMore})>(
        load: () => api.reviews(rating: rating),
        builder: (context, data, _) {
          final text = Theme.of(context).textTheme;
          final muted = text.bodySmall?.copyWith(color: context.palette.textMuted);
          final s = data.summary;
          final max = s.distribution.values.fold<int>(1, (a, b) => b > a ? b : a);
          return AdminBody(
            children: [
              FormSection(
                child: Wrap(
                  spacing: 32,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.average == null ? l10n.kpiRatingNone : l10n.adminReviewsAverage(formatNumber(s.average!)),
                          key: const ValueKey('reviews-average'),
                          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (s.average != null) StarRating(rating: s.average!.round(), size: 24),
                        Text(l10n.adminReviewsCount(s.count), style: muted),
                      ],
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: Column(
                        children: [
                          for (var stars = 5; stars >= 1; stars--)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  SizedBox(width: 24, child: Text('$stars', textAlign: TextAlign.right)),
                                  const Icon(Icons.star_rounded, size: 16, color: BrovialColors.yellow),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: s.distribution[stars]! / max,
                                        minHeight: 10,
                                        color: BrovialColors.yellow,
                                        backgroundColor: context.palette.surfaceMuted,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 36, child: Text('${s.distribution[stars]}', key: ValueKey('review-dist-$stars'), textAlign: TextAlign.right)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const ValueKey('review-filter-all'),
                    label: Text(l10n.adminReviewsAll),
                    selected: rating == null,
                    onSelected: (_) => context.go('/admin/bewertungen'),
                  ),
                  for (var stars = 5; stars >= 1; stars--)
                    ChoiceChip(
                      key: ValueKey('review-filter-$stars'),
                      label: Text(l10n.reviewStars(stars)),
                      selected: rating == stars,
                      onSelected: (_) => context.go('/admin/bewertungen?sterne=$stars'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (data.items.isEmpty)
                ErrorView(title: l10n.adminReviewsEmpty, icon: Icons.star_outline)
              else
                for (final r in data.items) ...[
                  Card(
                    key: ValueKey('admin-review-${r.id}'),
                    margin: EdgeInsets.zero,
                    child: InkWell(
                      onTap: () => context.go('/admin/anfragen/${r.requestId}'),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            StarRating(rating: r.rating),
                            if (r.comment != null) ...[const SizedBox(height: 6), Text(r.comment!)],
                            const SizedBox(height: 6),
                            Text([r.customerName, r.requestNumber, r.requestTitle, formatDate(r.createdAt)].whereType<String>().join(' · '), style: muted),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}

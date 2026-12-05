import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../models/review.dart';
import '../../services/requests_api.dart';
import '../request_form/steps/step_widgets.dart';

/// 1–5 filled stars (read-only), announced as "4 Sterne".
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 20});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.reviewStars(rating),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var s = 1; s <= 5; s++)
            Icon(s <= rating ? Icons.star_rounded : Icons.star_outline_rounded, size: size, color: s <= rating ? BrovialColors.yellow : context.palette.textSubtle),
        ],
      ),
    );
  }
}

/// Five tappable stars; each is a button "N Sterne".
class StarPicker extends StatelessWidget {
  const StarPicker({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      children: [
        for (var s = 1; s <= 5; s++)
          IconButton(
            key: ValueKey('star-$s'),
            tooltip: l10n.reviewStars(s),
            isSelected: s <= value,
            iconSize: 36,
            onPressed: () => onChanged(s),
            icon: Icon(Icons.star_outline_rounded, color: context.palette.textSubtle),
            selectedIcon: const Icon(Icons.star_rounded, color: BrovialColors.yellow),
          ),
      ],
    );
  }
}

/// Customer card on a completed request: rate once, then show the rating.
class ReviewCard extends StatefulWidget {
  const ReviewCard({super.key, required this.requestId, required this.review, required this.canReview});

  final int requestId;
  final Review? review;
  final bool canReview;

  @override
  State<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends State<ReviewCard> {
  late Review? _review = widget.review;
  final _comment = TextEditingController();
  int _rating = 0;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = context.l10n;
    if (_rating < 1) {
      setState(() => _error = l10n.reviewNeedStars);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final review = await context.read<RequestsApi>().review(widget.requestId, rating: _rating, comment: _comment.text);
      if (!mounted) return;
      setState(() => _review = review);
      messenger.showSnackBar(SnackBar(content: Text(l10n.reviewThanks)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fieldErrors['rating'] ?? e.fieldErrors['comment'] ?? describeError(l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = Theme.of(context).textTheme.bodySmall?.copyWith(color: context.palette.textMuted);
    final review = _review;
    if (review != null) {
      return FormSection(
        key: const ValueKey('review-given'),
        title: l10n.reviewTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StarRating(rating: review.rating, size: 28),
            if (review.comment != null) ...[const SizedBox(height: 8), Text(review.comment!)],
            const SizedBox(height: 8),
            Text(l10n.reviewGiven(formatDate(review.createdAt)), style: muted),
          ],
        ),
      );
    }
    if (!widget.canReview) return const SizedBox.shrink();
    return FormSection(
      key: const ValueKey('review-form'),
      title: l10n.reviewPrompt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StarPicker(value: _rating, onChanged: (v) => setState(() => _rating = v)),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('review-comment'),
            controller: _comment,
            minLines: 2,
            maxLines: 6,
            maxLength: 2000,
            decoration: InputDecoration(labelText: l10n.reviewComment, counterText: ''),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, key: const ValueKey('review-error'), style: TextStyle(color: context.palette.error)),
          ],
          const SizedBox(height: 8),
          Text(l10n.reviewOnce, style: muted),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(key: const ValueKey('review-submit'), onPressed: _busy ? null : _submit, child: Text(l10n.reviewSubmit)),
          ),
        ],
      ),
    );
  }
}

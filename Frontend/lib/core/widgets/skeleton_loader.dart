import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../layout/breakpoints.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/theme_context.dart';

/// Shape of the placeholder while data loads.
enum SkeletonVariant {
  /// Stacked cards (lists of requests, offers, customers …).
  list,

  /// Card grid (services, references).
  grid,

  /// Title, paragraphs and a block (detail pages).
  detail,
}

/// Grey placeholder shapes in the layout of the content that is loading,
/// with a soft shimmer (static when the system asks to reduce motion).
/// Screen readers hear "Wird geladen …".
class SkeletonLoader extends StatelessWidget {
  const SkeletonLoader({super.key, this.variant = SkeletonVariant.list, this.count});

  final SkeletonVariant variant;

  /// Number of cards (list: 3, grid: one row per breakpoint × 2).
  final int? count;

  @override
  Widget build(BuildContext context) {
    final body = switch (variant) {
      SkeletonVariant.list => _list(count ?? 3),
      SkeletonVariant.grid => _grid(count),
      SkeletonVariant.detail => _detail(),
    };
    return Semantics(
      label: context.l10n.loadingLabel,
      liveRegion: true,
      excludeSemantics: true,
      child: Shimmer(child: body),
    );
  }

  Widget _list(int count) => Column(
        key: const ValueKey('skeleton-list'),
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) Gap.h12,
            const _SkeletonCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 96, height: 10),
                        Gap.h12,
                        FractionallySizedBox(widthFactor: 0.7, child: SkeletonBox(height: 16)),
                        Gap.h8,
                        FractionallySizedBox(widthFactor: 0.45, child: SkeletonBox(height: 12)),
                      ],
                    ),
                  ),
                  Gap.w16,
                  SkeletonBox(width: 64, height: 24, radius: AppRadius.value),
                ],
              ),
            ),
          ],
        ],
      );

  Widget _grid(int? count) => LayoutBuilder(
        key: const ValueKey('skeleton-grid'),
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final columns = w >= Breakpoints.expanded ? 4 : (w >= 700 ? 3 : (w >= 480 ? 2 : 1));
          final n = count ?? columns * 2;
          const gap = AppSpacing.s16;
          final cardWidth = (w - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (var i = 0; i < n; i++)
                SizedBox(
                  width: cardWidth,
                  child: const _SkeletonCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonBox(width: 48, height: 48, radius: AppRadius.value),
                        Gap.h16,
                        FractionallySizedBox(widthFactor: 0.6, child: SkeletonBox(height: 16)),
                        Gap.h8,
                        SkeletonBox(height: 12),
                        Gap.h8,
                        FractionallySizedBox(widthFactor: 0.8, child: SkeletonBox(height: 12)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );

  Widget _detail() => const Column(
        key: ValueKey('skeleton-detail'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FractionallySizedBox(widthFactor: 0.5, child: SkeletonBox(height: 24)),
          Gap.h16,
          SkeletonBox(height: 12),
          Gap.h8,
          SkeletonBox(height: 12),
          Gap.h8,
          FractionallySizedBox(widthFactor: 0.7, child: SkeletonBox(height: 12)),
          Gap.h24,
          SkeletonBox(height: 160, radius: AppRadius.value),
        ],
      );
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: AppSpacing.cardCompact,
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: AppRadius.all,
        border: Border.all(color: p.border),
      ),
      child: child,
    );
  }
}

/// One placeholder bar or block.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, required this.height, this.radius = AppRadius.value});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: context.palette.surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Moves a light band across [child] (once per 1.4 s). Static when the user
/// reduced motion.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (AppMotion.reduced(context)) return widget.child;
    final highlight = context.isDark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.55);
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value * 3 - 1; // band travels from left to right
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) => LinearGradient(
            begin: Alignment(t - 0.6, 0),
            end: Alignment(t + 0.6, 0),
            colors: [Colors.transparent, highlight, Colors.transparent],
          ).createShader(rect),
          child: child,
        );
      },
    );
  }
}

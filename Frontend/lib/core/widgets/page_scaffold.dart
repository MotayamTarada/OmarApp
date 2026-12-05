import 'package:flutter/material.dart';

import '../layout/breakpoints.dart';
import '../theme/app_spacing.dart';
import 'app_footer.dart';
import 'page_header.dart';

/// Standard inner page: optional dark [PageHeader], content centered at a
/// readable max width with responsive side padding, and the footer at the end.
/// Scrolls as a whole; use [slivers]-free [child] content (Column, Wrap …).
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.headerTrailing,
    this.maxWidth = Breakpoints.maxContentWidth,
    this.footer = true,
  });

  final Widget child;

  /// Shows a [PageHeader] when set.
  final String? title;
  final String? subtitle;
  final Widget? headerTrailing;

  /// 880 for reading pages (legal texts, forms), the content width otherwise.
  final double maxWidth;
  final bool footer;

  @override
  Widget build(BuildContext context) {
    final compact = Breakpoints.isCompact(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) PageHeader(title: title!, subtitle: subtitle, trailing: headerTrailing),
          ContentWidth(
            maxWidth: maxWidth,
            verticalPadding: compact ? AppSpacing.s24 : AppSpacing.s48,
            child: child,
          ),
          if (footer) const AppFooter(),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';

/// Heading of a form step with an optional hint and error line.
class StepTitle extends StatelessWidget {
  const StepTitle({super.key, required this.title, this.hint, this.errorText});

  final String title;
  final String? hint;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: text.headlineSmall)),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
        ],
        if (errorText != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              errorText!,
              style: text.bodyMedium?.copyWith(
                color: context.palette.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// White card section with a title row.
class FormSection extends StatelessWidget {
  const FormSection({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.trailing,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 600;
    return Card(
      // Forms inside: keep every field its own screen-reader node.
      semanticContainer: false,
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(
                    child: Text(title!, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 20)),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 20),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

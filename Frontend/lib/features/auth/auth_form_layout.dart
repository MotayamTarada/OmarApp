import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/brovial_card.dart';
import '../../core/widgets/info_banner.dart';

export '../../core/widgets/info_banner.dart';

/// Layout shared by login and registration: the form in a card; from 960 px
/// a dark brand panel with the app's promises sits beside it.
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.notice,
    this.maxWidth = 460,
  });

  final String title;
  final String subtitle;
  final Widget child;

  /// Optional info line above the form, e.g. "Bitte melden Sie sich an".
  final String? notice;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < Breakpoints.medium;
    // Large text: form only, so the panel's copy never runs out of room.
    final split = width >= 960 && MediaQuery.textScalerOf(context).scale(1) <= 1.3;

    final form = BrovialCard(
      padding: EdgeInsets.all(compact ? AppSpacing.s24 : 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(title, style: text.headlineSmall)),
          Gap.h8,
          Text(subtitle, style: text.bodyMedium?.copyWith(color: context.palette.textMuted, height: 1.5)),
          if (notice != null) ...[
            Gap.h16,
            InfoBanner(message: notice!, icon: Icons.lock_outline_rounded),
          ],
          Gap.h24,
          child,
        ],
      ),
    );

    return ColoredBox(
      color: context.palette.surfaceSubtle,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.s16 : AppSpacing.s24,
            vertical: compact ? AppSpacing.s24 : AppSpacing.s48,
          ),
          child: split
              ? ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth + 440),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final panelWidth = c.maxWidth - maxWidth - AppSpacing.s24;
                      // The form decides the height; the panel fills it.
                      return Stack(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(width: panelWidth + AppSpacing.s24),
                              SizedBox(width: maxWidth, child: form),
                            ],
                          ),
                          Positioned(left: 0, top: 0, bottom: 0, width: panelWidth, child: const _BrandPanel()),
                        ],
                      );
                    },
                  ),
                )
              : ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: form),
        ),
      ),
    );
  }
}

/// Dark panel next to the form on wide screens: tagline and three promises.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = context.palette;
    final text = context.textStyles;
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(color: p.ink, borderRadius: AppRadius.lgAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // No second logo: the app bar right above already shows it.
          Text(
            l10n.homeHeroEyebrow.toUpperCase(),
            style: text.labelLarge?.copyWith(color: BrovialColors.yellow, letterSpacing: 1.6, fontWeight: FontWeight.w700),
          ),
          const Spacer(),
          Text(l10n.appTagline, style: text.headlineMedium?.copyWith(color: p.onInk)),
          Gap.h24,
          for (final bullet in [l10n.homeHeroBullet1, l10n.homeHeroBullet2, l10n.homeHeroBullet3]) ...[
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: BrovialColors.yellow, size: 20),
                Gap.w12,
                Expanded(child: Text(bullet, style: text.bodyLarge?.copyWith(color: p.onInkMuted))),
              ],
            ),
            Gap.h12,
          ],
        ],
      ),
    );
  }
}

/// Password field with a show/hide toggle.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    required this.showLabel,
    required this.hideLabel,
    this.validator,
    this.helperText,
    this.errorText,
    this.autofillHints,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String showLabel;
  final String hideLabel;
  final FormFieldValidator<String>? validator;
  final String? helperText;
  final String? errorText;
  final Iterable<String>? autofillHints;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      validator: widget.validator,
      forceErrorText: widget.errorText,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      decoration: InputDecoration(
        labelText: widget.label,
        helperText: widget.helperText,
        suffixIcon: IconButton(
          tooltip: _obscure ? widget.showLabel : widget.hideLabel,
          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

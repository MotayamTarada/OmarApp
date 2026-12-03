import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/info_banner.dart';

export '../../core/widgets/info_banner.dart';

/// Centered card layout shared by login and registration.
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
    final text = Theme.of(context).textTheme;
    final compact = MediaQuery.sizeOf(context).width < 600;
    return ColoredBox(
      color: BrovialColors.grey50,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : 24,
            vertical: compact ? 24 : 48,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Card(
              semanticContainer: false,
              child: Padding(
                padding: EdgeInsets.all(compact ? 20 : 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(title, style: text.headlineSmall),
                    const SizedBox(height: 6),
                    Text(
                      subtitle,
                      style: text.bodyMedium?.copyWith(color: BrovialColors.grey700),
                    ),
                    if (notice != null) ...[
                      const SizedBox(height: 16),
                      InfoBanner(message: notice!, icon: Icons.lock_outline),
                    ],
                    const SizedBox(height: 24),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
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
          icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

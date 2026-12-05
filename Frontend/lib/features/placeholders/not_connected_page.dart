import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/not_connected_badge.dart';
import '../../core/widgets/page_header.dart';

/// Sections whose screens and API endpoints come in later build steps.
enum NotConnectedSection { admin }

/// Placeholder page with a visible "Noch nicht angebunden" badge.
// TODO(backend): replace each section with its real screen once the endpoints
// exist (see the TODO(backend) notes on the routes in app_router.dart).
class NotConnectedPage extends StatelessWidget {
  const NotConnectedPage({super.key, required this.section});

  final NotConnectedSection section;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, icon) = switch (section) {
      NotConnectedSection.admin => (l10n.navAdmin, Icons.dashboard_outlined),
    };

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: title, trailing: const NotConnectedBadge()),
          ContentWidth(
            verticalPadding: 48,
            maxWidth: 720,
            child: Column(
              children: [
                Icon(icon, size: 56, color: context.palette.textSubtle),
                const SizedBox(height: 16),
                Text(
                  l10n.notConnectedText,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: context.palette.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

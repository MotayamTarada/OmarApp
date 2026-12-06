import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/page_header.dart';
import 'widgets/service_grid.dart';

class ServicesPage extends StatelessWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.servicesTitle,
            subtitle: l10n.servicesSubtitle,
            onDark: true,
            squareCorners: true,
          ),
          const ContentWidth(verticalPadding: AppSpacing.s48, child: ServiceGrid()),
          const AppFooter(),
        ],
      ),
    );
  }
}

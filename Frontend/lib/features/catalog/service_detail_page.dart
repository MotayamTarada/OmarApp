import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/l10n/enum_labels.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_footer.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/question.dart';
import '../../providers/catalog_provider.dart';
import '../errors/not_found_page.dart';
import 'widgets/service_card.dart';

/// One service with a preview of its request-form questions.
class ServiceDetailPage extends StatefulWidget {
  const ServiceDetailPage({super.key, required this.serviceId});

  final int serviceId;

  @override
  State<ServiceDetailPage> createState() => _ServiceDetailPageState();
}

class _ServiceDetailPageState extends State<ServiceDetailPage> {
  late Future<ServiceDetail> _detail;

  @override
  void initState() {
    super.initState();
    _detail = context.read<CatalogProvider>().detail(widget.serviceId);
  }

  void _retry() {
    setState(() {
      _detail = context.read<CatalogProvider>().detail(widget.serviceId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<ServiceDetail>(
      future: _detail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingView();
        }
        final error = snapshot.error;
        if (error is ApiException && error.isNotFound) {
          return const NotFoundPage();
        }
        if (error != null || !snapshot.hasData) {
          return ErrorView(
            title: l10n.serviceDetailLoadError,
            details: describeError(l10n, error ?? 'unknown'),
            onRetry: _retry,
          );
        }

        final detail = snapshot.data!;
        final service = detail.service;
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                leading: ServiceIconTile(icon: service.icon, size: 56),
                title: service.name,
                subtitle: service.description ?? service.shortDescription,
                trailing: FilledButton.icon(
                  onPressed: () =>
                      context.go(AppRoutes.newRequestFor(service.id)),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(l10n.serviceDetailStartRequest),
                ),
              ),
              ContentWidth(
                verticalPadding: 40,
                maxWidth: 900,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.serviceDetailQuestionsTitle,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.serviceDetailQuestionsHint,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: BrovialColors.grey700),
                    ),
                    const SizedBox(height: 16),
                    for (final question in detail.questions) ...[
                      _QuestionPreview(question: question, onTap: () => context.go(AppRoutes.newRequestFor(service.id))),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.icon(
                        key: const ValueKey('service-start-request-bottom'),
                        onPressed: () => context.go(AppRoutes.newRequestFor(service.id)),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: Text(l10n.serviceDetailStartRequest),
                      ),
                    ),
                  ],
                ),
              ),
              const AppFooter(),
            ],
          ),
        );
      },
    );
  }
}

class _QuestionPreview extends StatelessWidget {
  const _QuestionPreview({required this.question, required this.onTap});

  final Question question;

  /// Starts a request for this trade (same as the header button).
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final unit = question.unit;

    final chips = <String>[
      fieldTypeLabel(l10n, question.fieldType),
      if (unit != null) l10n.questionUnit(unitLabel(l10n, unit)),
      if (question.fieldType.isChoice)
        l10n.questionOptionsCount(question.options.length),
    ];

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('question-preview-${question.id}'),
        onTap: onTap,
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(question.label, style: text.titleMedium)),
                if (question.isRequired)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      l10n.questionRequired,
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 8),
                  child: Icon(Icons.arrow_forward_rounded, size: 20, color: BrovialColors.grey700),
                ),
              ],
            ),
            if (question.helpText != null) ...[
              const SizedBox(height: 4),
              Text(
                question.helpText!,
                style: text.bodyMedium?.copyWith(color: BrovialColors.grey700),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final chip in chips) Chip(label: Text(chip))],
            ),
            if (question.options.isNotEmpty && Breakpoints.isExpanded(context)) ...[
              const SizedBox(height: 10),
              Text(
                question.options.map((o) => o.label).join(' · '),
                style: text.bodySmall?.copyWith(color: BrovialColors.grey700),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

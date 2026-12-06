import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/service_request.dart';
import '../../services/requests_api.dart';
import '../catalog/widgets/service_card.dart';
import '../errors/not_found_page.dart';
import '../request_form/steps/step_widgets.dart';
import '../shared/rating_widgets.dart';
import 'request_widgets.dart';

/// One request with everything the customer entered.
class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({super.key, required this.requestId});

  final int requestId;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  late Future<ServiceRequestDetail> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<RequestsApi>().detail(widget.requestId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<ServiceRequestDetail>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const LoadingView();
        final error = snapshot.error;
        if (error is ApiException && error.isNotFound) return const NotFoundPage();
        if (error != null || !snapshot.hasData) {
          return ErrorView(
            title: l10n.requestDetailLoadError,
            details: describeError(l10n, error ?? 'unknown'),
            onRetry: () => setState(() {
              _future = context.read<RequestsApi>().detail(widget.requestId);
            }),
          );
        }
        return _Detail(request: snapshot.data!);
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.request});

  final ServiceRequestDetail request;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final s = request.summary;
    final muted = text.bodyMedium?.copyWith(color: context.palette.textMuted);
    final address = [request.street, [request.zip, s.city].whereType<String>().join(' ')]
        .whereType<String>()
        .where((p) => p.trim().isNotEmpty)
        .join(', ');

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: s.title,
            subtitle: s.number,
            trailing: RequestStatusChip(status: s.status),
          ),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('request-chat'),
                      onPressed: () => context.go(AppRoutes.chat(request.id)),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: Text(l10n.chatOpen),
                    ),
                    if (const {RequestStatus.neu, RequestStatus.angebotErstellt}.contains(s.status))
                      FilledButton.icon(
                        key: const ValueKey('request-inspection'),
                        onPressed: () => context.go(AppRoutes.bookAppointment(request.id, inspection: true)),
                        icon: const Icon(Icons.home_work_outlined),
                        label: Text(Localizations.localeOf(context).languageCode == 'de'
                            ? 'Kostenlose Besichtigung vor Ort anfragen'
                            : 'Request a free on-site inspection'),
                      ),
                    if (const {RequestStatus.angenommen, RequestStatus.geplant, RequestStatus.inArbeit}.contains(s.status))
                      FilledButton.icon(
                        key: const ValueKey('request-book'),
                        onPressed: () => context.go(AppRoutes.bookAppointment(request.id)),
                        icon: const Icon(Icons.event_available_outlined),
                        label: Text(l10n.appointmentRequest),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FormSection(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.requestAddress, style: text.labelLarge),
                      Text(address, style: text.bodyLarge),
                      const SizedBox(height: 12),
                      Text(l10n.requestCreatedOn(formatDate(s.createdAt)), style: muted),
                      if (s.preferredDate != null)
                        Text(l10n.requestPreferredDate(formatDate(s.preferredDate!)), style: muted),
                      if (request.description != null) ...[
                        const SizedBox(height: 16),
                        Text(l10n.requestDescription, style: text.labelLarge),
                        Text(request.description!, style: text.bodyLarge),
                      ],
                    ],
                  ),
                ),
                if (request.review != null || request.canReview) ...[
                  const SizedBox(height: 16),
                  ReviewCard(requestId: request.id, review: request.review, canReview: request.canReview),
                ],
                for (final service in request.services) ...[
                  const SizedBox(height: 16),
                  FormSection(
                    leading: ServiceIconTile(icon: service.service.icon, size: 40),
                    title: service.service.name,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (service.service.note != null) ...[
                          Text(l10n.requestNote(service.service.note!), style: muted),
                          const SizedBox(height: 12),
                        ],
                        if (service.answers.isEmpty) Text(l10n.requestNoAnswers, style: muted),
                        for (final answer in service.answers)
                          AnswerRow(label: answer.label, value: formatSubmittedAnswer(l10n, answer)),
                      ],
                    ),
                  ),
                ],
                if (request.media.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FormSection(
                    title: l10n.requestMediaTitle,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final m in request.media) RequestMediaTile(key: ValueKey('request-media-${m.id}'), media: m),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label/value pair: side by side on wide screens, stacked on phones.
class AnswerRow extends StatelessWidget {
  const AnswerRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final labelWidget = Text(label, style: text.bodyMedium?.copyWith(color: context.palette.textMuted));
    final valueWidget = Text(value, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Breakpoints.isCompact(context)
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [labelWidget, valueWidget])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 2, child: labelWidget),
                const SizedBox(width: 16),
                Expanded(flex: 3, child: valueWidget),
              ],
            ),
    );
  }
}

/// Uploaded file: photos load through the authenticated API and open full
/// size on tap; videos show name and size.
class RequestMediaTile extends StatefulWidget {
  const RequestMediaTile({super.key, required this.media});

  final RequestMedia media;

  @override
  State<RequestMediaTile> createState() => _RequestMediaTileState();
}

class _RequestMediaTileState extends State<RequestMediaTile> {
  Future<Uint8List>? _bytes;

  @override
  void initState() {
    super.initState();
    if (!widget.media.isVideo) {
      _bytes = context.read<RequestsApi>().downloadMedia(widget.media.url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final m = widget.media;
    const size = 132.0;

    Widget box(Widget child) => ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.square(
            dimension: size,
            child: ColoredBox(color: context.palette.surfaceMuted, child: child),
          ),
        );

    final Widget preview;
    if (m.isVideo) {
      preview = box(
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.videocam_outlined, size: 36),
              const SizedBox(height: 6),
              Text(m.originalName, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: text.bodySmall),
              Text(formatBytes(m.sizeBytes), style: text.bodySmall?.copyWith(color: context.palette.textMuted)),
            ],
          ),
        ),
      );
    } else {
      preview = FutureBuilder<Uint8List>(
        future: _bytes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return box(Center(child: Text(l10n.mediaPreviewError, textAlign: TextAlign.center, style: text.bodySmall)));
          }
          if (!snapshot.hasData) {
            return box(const Center(child: SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))));
          }
          final bytes = snapshot.data!;
          return Semantics(
            container: true,
            button: true,
            label: l10n.mediaOpenImage(m.originalName),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openImage(context, bytes),
              child: box(Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 400, gaplessPlayback: true)),
            ),
          );
        },
      );
    }
    return preview;
  }

  void _openImage(BuildContext context, Uint8List bytes) {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: BrovialColors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            InteractiveViewer(child: Center(child: Image.memory(bytes))),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton.filled(
                tooltip: l10n.mediaClose,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

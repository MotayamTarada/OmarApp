import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/service_request.dart';
import '../../services/requests_api.dart';
import 'request_widgets.dart';

/// "Meine Anfragen": the customer's requests, newest first, paged.
class RequestsPage extends StatefulWidget {
  const RequestsPage({super.key});

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  final List<ServiceRequestSummary> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await context.read<RequestsApi>().list(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(page.items);
        _page = page.page;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    Widget body;
    if (_items.isEmpty && _loading) {
      body = const LoadingView();
    } else if (_items.isEmpty && _error != null) {
      body = ErrorView(
        title: l10n.requestsLoadError,
        details: describeError(l10n, _error!),
        onRetry: _loadMore,
      );
    } else if (_items.isEmpty) {
      body = ErrorView(title: l10n.requestsEmpty, icon: Icons.inbox_outlined);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in _items) ...[
            _RequestCard(item: item),
            const SizedBox(height: 12),
          ],
          if (_error != null)
            Text(describeError(l10n, _error!), style: TextStyle(color: context.palette.error)),
          if (_hasMore)
            Center(
              child: OutlinedButton(
                onPressed: _loading ? null : _loadMore,
                child: Text(l10n.requestsLoadMore),
              ),
            ),
        ],
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.navRequests,
            trailing: FilledButton.icon(
              onPressed: () => context.go(AppRoutes.newRequest),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.homeCtaStartRequest),
            ),
          ),
          ContentWidth(verticalPadding: 32, maxWidth: 900, child: body),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.item});

  final ServiceRequestSummary item;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.palette.textMuted);
    return Card(
      child: InkWell(
        onTap: () => context.go('${AppRoutes.requests}/${item.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(item.number, style: muted)),
                  RequestStatusChip(status: item.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(item.title, style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                item.services.map((s) => s.name).join(' · '),
                style: text.bodyMedium?.copyWith(color: context.palette.textMuted),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 4,
                children: [
                  Text(l10n.requestCreatedOn(formatDate(item.createdAt)), style: muted),
                  if (item.preferredDate != null)
                    Text(l10n.requestPreferredDate(formatDate(item.preferredDate!)), style: muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

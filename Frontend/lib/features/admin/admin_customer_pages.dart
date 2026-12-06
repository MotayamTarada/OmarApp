import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin.dart';
import '../../services/admin_api.dart';
import '../request_form/steps/step_widgets.dart';
import '../requests/request_widgets.dart';
import '../shared/async_view.dart';
import 'admin_scaffold.dart';

/// Customer list with search over name, email, city and company.
class AdminCustomersPage extends StatefulWidget {
  const AdminCustomersPage({super.key});

  @override
  State<AdminCustomersPage> createState() => _AdminCustomersPageState();
}

class _AdminCustomersPageState extends State<AdminCustomersPage> {
  final _search = TextEditingController();
  final List<CustomerRow> _items = [];
  int _page = 0;
  int _total = 0;
  bool _hasMore = true;
  bool _loading = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      if (reset) {
        _items.clear();
        _page = 0;
      }
    });
    try {
      final result = await context.read<AdminApi>().customers(search: _search.text, page: _page + 1);
      if (!mounted) return;
      setState(() {
        _items.addAll(result.items);
        _page++;
        _total = result.total;
        _hasMore = result.hasMore;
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
    Widget list;
    if (_items.isEmpty && _loading) {
      list = const LoadingView();
    } else if (_items.isEmpty && _error != null) {
      list = ErrorView(title: l10n.loadError, details: describeError(l10n, _error!), onRetry: () => _load(reset: true));
    } else if (_items.isEmpty) {
      list = ErrorView(title: l10n.adminNoCustomers, icon: Icons.person_search_outlined);
    } else {
      list = Card(
        child: Column(
          children: [
            for (final c in _items)
              ListTile(
                key: ValueKey('admin-customer-${c.id}'),
                minTileHeight: 64,
                leading: CircleAvatar(
                  backgroundColor: c.isActive ? BrovialColors.highlight : context.palette.border,
                  foregroundColor: c.isActive ? BrovialColors.black : context.palette.textMuted,
                  child: Text(c.name.isEmpty ? '?' : c.name.characters.first.toUpperCase()),
                ),
                title: Text(c.isGuest ? '${c.name} (${l10n.adminGuestBadge})' : c.name),
                subtitle: Text([c.email, if (c.company != null) c.company!, if (c.city != null) c.city!].join(' · ')),
                trailing: Text(c.isActive ? l10n.adminRequestsCount(c.requestCount) : l10n.adminInactive),
                onTap: () => context.go('/admin/kunden/${c.id}'),
              ),
          ],
        ),
      );
    }

    return AdminScaffold(
      section: AdminSection.customers,
      title: l10n.adminNavCustomers,
      child: AdminBody(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('customer-search'),
                  controller: _search,
                  maxLength: 100,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _load(reset: true),
                  decoration: InputDecoration(
                    hintText: l10n.adminSearchCustomers,
                    prefixIcon: const Icon(Icons.search),
                    counterText: '',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: () => _load(reset: true), child: Text(l10n.adminSearch)),
            ],
          ),
          const SizedBox(height: 8),
          if (_items.isNotEmpty) Text(l10n.adminCustomersCount(_total), style: TextStyle(color: context.palette.textMuted)),
          const SizedBox(height: 8),
          list,
          if (_hasMore && _items.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(child: OutlinedButton(onPressed: _loading ? null : _load, child: Text(l10n.requestsLoadMore))),
          ],
        ],
      ),
    );
  }
}

class AdminCustomerDetailPage extends StatelessWidget {
  const AdminCustomerDetailPage({super.key, required this.customerId});

  final int customerId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AsyncView<CustomerDetail>(
      load: () => api.customer(customerId),
      builder: (context, c, _) {
        final text = Theme.of(context).textTheme;
        final muted = text.bodyMedium?.copyWith(color: context.palette.textMuted);
        return AdminScaffold(
          section: AdminSection.customers,
          title: c.contact.fullName,
          child: AdminBody(
            children: [
              FormSection(
                title: l10n.adminContact,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (c.contact.isGuest) Text(l10n.adminGuestBadge, key: const ValueKey('customer-guest-badge'), style: const TextStyle(fontWeight: FontWeight.w700)),
                    if (c.contact.company != null) Text(c.contact.company!),
                    SelectableText(c.contact.email),
                    if (c.contact.phone != null) SelectableText(c.contact.phone!),
                    if (c.contact.address != null) Text(c.contact.address!),
                    const SizedBox(height: 8),
                    Text(l10n.adminCustomerSince(formatDate(c.createdAt)), style: muted),
                    if (!c.isActive) Text(l10n.adminInactive, style: TextStyle(color: context.palette.error)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 24,
                runSpacing: 8,
                children: [
                  Text('${l10n.adminPaid}: ${formatEuro(c.paidCents)}', key: const ValueKey('customer-paid'), style: text.titleMedium),
                  Text('${l10n.adminOutstanding}: ${formatEuro(c.outstandingCents)}', style: text.titleMedium),
                ],
              ),
              const SizedBox(height: 16),
              FormSection(
                title: l10n.adminNavRequests,
                child: c.requests.isEmpty
                    ? Text(l10n.requestsEmpty, style: muted)
                    : Column(
                        children: [
                          for (final r in c.requests)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(r.title),
                              subtitle: Text('${r.number} · ${formatDate(r.createdAt)}'),
                              trailing: RequestStatusChip(status: r.status),
                              onTap: () => context.go('/admin/anfragen/${r.id}'),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

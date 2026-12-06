import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/status_views.dart';
import '../../models/admin.dart';
import '../../models/admin_catalog.dart';
import '../../services/admin_api.dart';
import '../chat/chat_pages.dart' show ChatThread;
import '../requests/request_widgets.dart';
import '../shared/async_view.dart';
import 'admin_scaffold.dart';

/// Admin inbox (`/admin/nachrichten?filter=unread`): every request with
/// messages, newest first, with unread counts.
class AdminMessagesPage extends StatefulWidget {
  const AdminMessagesPage({super.key, this.unreadOnly = false});

  final bool unreadOnly;

  @override
  State<AdminMessagesPage> createState() => _AdminMessagesPageState();
}

class _AdminMessagesPageState extends State<AdminMessagesPage> {
  late bool _unreadOnly = widget.unreadOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AdminScaffold(
      section: AdminSection.messages,
      title: l10n.adminNavMessages,
      child: AsyncView<({List<Conversation> items, int unreadTotal})>(
        key: ValueKey(_unreadOnly),
        load: () => api.conversations(unreadOnly: _unreadOnly),
        builder: (context, data, reload) {
          final text = Theme.of(context).textTheme;
          return RefreshIndicator(
            onRefresh: () async => reload(),
            child: AdminBody(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ChoiceChip(
                      key: const ValueKey('inbox-all'),
                      label: Text(l10n.inboxAll),
                      selected: !_unreadOnly,
                      onSelected: (_) => setState(() => _unreadOnly = false),
                    ),
                    ChoiceChip(
                      key: const ValueKey('inbox-unread'),
                      label: Text(l10n.inboxUnread),
                      selected: _unreadOnly,
                      onSelected: (_) => setState(() => _unreadOnly = true),
                    ),
                    const SizedBox(width: 8),
                    Text(l10n.inboxUnreadTotal(data.unreadTotal), key: const ValueKey('inbox-total'), style: text.bodyMedium?.copyWith(color: context.palette.textMuted)),
                  ],
                ),
                const SizedBox(height: 12),
                if (data.items.isEmpty)
                  ErrorView(title: _unreadOnly ? l10n.inboxEmptyUnread : l10n.inboxEmpty, icon: Icons.forum_outlined)
                else
                  Card(
                    child: Column(
                      children: [
                        for (final c in data.items)
                          ListTile(
                            key: ValueKey('conversation-${c.requestId}'),
                            minTileHeight: 72,
                            leading: CircleAvatar(
                              backgroundColor: c.unread > 0 ? BrovialColors.highlight : context.palette.surfaceMuted,
                              foregroundColor: c.unread > 0 ? BrovialColors.black : context.palette.text,
                              child: const Icon(Icons.chat_bubble_outline, size: 20),
                            ),
                            title: Text(
                              '${c.customerName} · ${c.requestNumber}',
                              style: c.unread > 0 ? const TextStyle(fontWeight: FontWeight.w800) : null,
                            ),
                            subtitle: Text(
                              c.lastFromCustomer ? c.lastBody : l10n.inboxFromBrovial(c.lastBody),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(_when(c.lastMessageAt), style: text.labelSmall?.copyWith(color: context.palette.textMuted)),
                                if (c.unread > 0) ...[
                                  const SizedBox(height: 4),
                                  Badge(
                                    key: ValueKey('unread-${c.requestId}'),
                                    label: Text(l10n.inboxUnreadBadge(c.unread)),
                                    backgroundColor: BrovialColors.highlight,
                                    textColor: BrovialColors.black,
                                  ),
                                ],
                              ],
                            ),
                            onTap: () => context.go('/admin/anfragen/${c.requestId}/chat'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Today: "14:05", otherwise "27.11.2026".
  static String _when(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day ? formatTime(d) : formatDate(d);
  }
}

/// Admin chat of one request (`/admin/anfragen/:id/chat`).
class AdminChatPage extends StatelessWidget {
  const AdminChatPage({super.key, required this.requestId, this.pollInterval = const Duration(seconds: 10)});

  final int requestId;
  final Duration pollInterval;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<AdminApi>();
    return AsyncView<AdminRequestDetail>(
      load: () => api.request(requestId),
      builder: (context, detail, _) {
        final r = detail.request;
        final wide = Breakpoints.isExpanded(context);
        return AdminScaffold(
          section: AdminSection.messages,
          title: l10n.adminChatTitle(r.number),
          actions: [RequestStatusChip(status: r.summary.status)],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: wide ? 32 : 16),
                child: Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      [detail.customer?.fullName, r.summary.title].whereType<String>().join(' · '),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: context.palette.textMuted),
                    ),
                    TextButton.icon(
                      key: const ValueKey('chat-open-request'),
                      onPressed: () => context.go('/admin/anfragen/${r.id}'),
                      icon: const Icon(Icons.assignment_outlined),
                      label: Text(l10n.adminOpenRequest),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(child: ChatThread(requestId: r.id, pollInterval: pollInterval)),
            ],
          ),
        );
      },
    );
  }
}

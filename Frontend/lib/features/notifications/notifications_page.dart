import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/chat_message.dart';
import '../../providers/notifications_provider.dart';

/// All notifications; tapping one marks it read and opens its page.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NotificationsProvider>().refresh();
    });
  }

  IconData _icon(String type) => switch (type) {
        'offer_sent' || 'offer_accepted' || 'offer_declined' => Icons.request_quote_outlined,
        'appointment_requested' || 'appointment_confirmed' || 'appointment_rescheduled' || 'appointment_cancelled' => Icons.event_outlined,
        'appointment_completed' => Icons.task_alt,
        'message' => Icons.chat_bubble_outline,
        'invoice_created' => Icons.receipt_long_outlined,
        _ => Icons.notifications_none,
      };

  void _open(AppNotification n) {
    final provider = context.read<NotificationsProvider>();
    provider.markRead(n);
    final link = n.link;
    // Only in-app paths are followed (they come from our own server).
    if (link != null && link.startsWith('/') && !link.startsWith('//')) context.go(link);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = context.watch<NotificationsProvider>();
    Widget body;
    if (provider.items.isEmpty && provider.isLoading) {
      body = const LoadingView();
    } else if (provider.items.isEmpty) {
      body = ErrorView(title: l10n.notificationsEmpty, icon: Icons.notifications_none);
    } else {
      body = Card(
        child: Column(
          children: [
            for (final n in provider.items)
              ListTile(
                key: ValueKey('notification-${n.id}'),
                minTileHeight: 64,
                leading: Icon(_icon(n.type), color: context.palette.text),
                title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w800)),
                subtitle: Text(
                  [if (n.body != null) n.body!, '${formatDate(n.createdAt)} ${formatTime(n.createdAt)}'].join('\n'),
                ),
                isThreeLine: n.body != null,
                trailing: n.isRead ? null : const Icon(Icons.circle, size: 10, color: BrovialColors.yellow),
                onTap: () => _open(n),
              ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.navNotifications,
            subtitle: l10n.notificationsUnread(provider.unread),
            trailing: provider.unread > 0
                ? OutlinedButton(
                    onPressed: provider.markAllRead,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: BrovialColors.white,
                      side: const BorderSide(color: BrovialColors.white),
                    ),
                    child: Text(l10n.notificationsMarkAll),
                  )
                : null,
          ),
          ContentWidth(verticalPadding: 32, maxWidth: 900, child: body),
        ],
      ),
    );
  }
}

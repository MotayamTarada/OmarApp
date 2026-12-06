import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/formatting.dart';
import '../../core/l10n/l10n.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_context.dart';
import '../../core/widgets/info_banner.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_views.dart';
import '../../models/chat_message.dart';
import '../../models/service_request.dart';
import '../../services/customer_api.dart';
import '../../services/requests_api.dart';
import '../shared/async_view.dart';

/// "Nachrichten": the customer's requests, each opening its chat.
class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final api = context.read<RequestsApi>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navMessages, subtitle: l10n.messagesHint),
          ContentWidth(
            verticalPadding: 32,
            maxWidth: 900,
            child: AsyncView<RequestPage>(
              load: () => api.list(perPage: 50),
              builder: (context, page, _) {
                if (page.items.isEmpty) return ErrorView(title: l10n.requestsEmpty, icon: Icons.chat_bubble_outline);
                return Card(
                  child: Column(
                    children: [
                      for (final r in page.items)
                        ListTile(
                          key: ValueKey('conversation-${r.id}'),
                          minTileHeight: 64,
                          leading: const Icon(Icons.chat_bubble_outline),
                          title: Text(r.title),
                          subtitle: Text(r.number),
                          trailing: r.unreadMessages > 0
                              ? Badge(
                                  label: Text('${r.unreadMessages}'),
                                  backgroundColor: BrovialColors.highlight,
                                  textColor: BrovialColors.black,
                                  child: const Icon(Icons.chevron_right),
                                )
                              : const Icon(Icons.chevron_right),
                          onTap: () => context.go('/anfragen/${r.id}/chat'),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Chat of one request with BROVIAL. Polls for new messages while open.
class ChatPage extends StatelessWidget {
  const ChatPage({super.key, required this.requestId, this.pollInterval = const Duration(seconds: 10)});

  final int requestId;
  final Duration pollInterval;

  @override
  Widget build(BuildContext context) {
    final api = context.read<RequestsApi>();
    return AsyncView<ServiceRequestDetail>(
      load: () => api.detail(requestId),
      builder: (context, request, _) => ChatThread(
        requestId: request.id,
        pollInterval: pollInterval,
        header: PageHeader(title: context.l10n.chatTitle(request.number), subtitle: request.summary.title),
      ),
    );
  }
}

/// Messages of one request plus the input row; polls for new messages while
/// open. Used by the customer chat and the admin chat (the API decides which
/// messages are "own" and marks the other side's messages as read).
class ChatThread extends StatefulWidget {
  const ChatThread({super.key, required this.requestId, this.pollInterval = const Duration(seconds: 10), this.header});

  final int requestId;
  final Duration pollInterval;
  final Widget? header;

  @override
  State<ChatThread> createState() => _ChatThreadState();
}

class _ChatThreadState extends State<ChatThread> {
  final _messages = <ChatMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  ChatApi get _api => context.read<ChatApi>();

  @override
  void initState() {
    super.initState();
    unawaited(_poll());
    _timer = Timer.periodic(widget.pollInterval, (_) => unawaited(_poll()));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final afterId = _messages.isEmpty ? 0 : _messages.last.id;
      final fresh = await _api.messages(widget.requestId, afterId: afterId);
      if (!mounted) return;
      setState(() {
        _messages.addAll(fresh.where((m) => !_messages.any((e) => e.id == m.id)));
        _loading = false;
        _error = null;
      });
      if (fresh.isNotEmpty) _scrollToEnd();
    } catch (e) {
      if (mounted) setState(() => _error = describeError(context.l10n, e));
    }
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final sent = await _api.send(widget.requestId, body);
      if (!mounted) return;
      setState(() {
        if (!_messages.any((m) => m.id == sent.id)) _messages.add(sent);
        _input.clear();
        _error = null;
      });
      _scrollToEnd();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.fieldErrors['body'] ?? describeError(context.l10n, e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        ?widget.header,
        Expanded(
          child: _loading
              ? const LoadingView()
              : _messages.isEmpty
                  ? ErrorView(title: l10n.chatEmpty, icon: Icons.forum_outlined)
                  : ListView.builder(
                      controller: _scroll,
                      padding: EdgeInsets.symmetric(
                        horizontal: Breakpoints.pagePadding(MediaQuery.sizeOf(context).width),
                        vertical: 16,
                      ),
                      itemCount: _messages.length,
                      itemBuilder: (context, i) => _Bubble(message: _messages[i]),
                    ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: InfoBanner(key: const ValueKey('chat-error'), message: _error!, icon: Icons.error_outline, isError: true),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.palette.surfaceRaised,
            border: Border(top: BorderSide(color: context.palette.border)),
          ),
          child: SafeArea(
            top: false,
            child: ContentWidth(
              maxWidth: 900,
              verticalPadding: 10,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('chat-input'),
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 2000,
                      textInputAction: TextInputAction.newline,
                      decoration: InputDecoration(hintText: l10n.chatInputHint, counterText: ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const ValueKey('chat-send'),
                    tooltip: l10n.chatSend,
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final own = message.isOwn;
    final maxWidth = MediaQuery.sizeOf(context).width * (Breakpoints.isCompact(context) ? 0.8 : 0.6);
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          key: ValueKey('message-${message.id}'),
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: own ? BrovialColors.highlight : context.palette.surfaceMuted,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(own ? 16 : 4),
              bottomRight: Radius.circular(own ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!own) Text(message.senderName, style: text.labelMedium?.copyWith(fontWeight: FontWeight.w800)),
              SelectableText(message.body, style: text.bodyMedium),
              const SizedBox(height: 4),
              Text(
                [
                  '${formatDate(message.createdAt)} ${formatTime(message.createdAt)}',
                  if (own && message.isRead) context.l10n.chatRead,
                ].join(' · '),
                style: text.labelSmall?.copyWith(color: context.palette.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

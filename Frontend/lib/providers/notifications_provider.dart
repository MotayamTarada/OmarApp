import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../services/customer_api.dart';
import 'auth_provider.dart';

/// Unread count and list of in-app notifications. Refreshes while someone is
/// logged in (every [interval]) and clears on logout.
class NotificationsProvider extends ChangeNotifier {
  NotificationsProvider(this._api, this._auth, {this.interval = const Duration(seconds: 60)}) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final NotificationsApi _api;
  final AuthProvider _auth;
  final Duration interval;

  List<AppNotification> _items = const [];
  int _unread = 0;
  bool _loading = false;
  Object? _error;
  Timer? _timer;
  bool _disposed = false;
  bool _wasLoggedIn = false;

  List<AppNotification> get items => _items;
  int get unread => _unread;
  bool get isLoading => _loading;
  Object? get error => _error;

  void _onAuthChanged() {
    final loggedIn = _auth.isAuthenticated;
    if (loggedIn == _wasLoggedIn) return;
    _wasLoggedIn = loggedIn;
    _timer?.cancel();
    if (loggedIn) {
      unawaited(refresh());
      _timer = Timer.periodic(interval, (_) => unawaited(refresh()));
    } else {
      _items = const [];
      _unread = 0;
      _error = null;
      _notify();
    }
  }

  Future<void> refresh() async {
    if (!_auth.isAuthenticated || _loading) return;
    _loading = true;
    try {
      final result = await _api.list();
      _items = result.items;
      _unread = result.unread;
      _error = null;
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    _items = [for (final i in _items) i.id == n.id ? i.read() : i];
    _unread = (_unread - 1).clamp(0, 1 << 30);
    _notify();
    try {
      await _api.markRead(n.id);
    } catch (_) {
      // Next refresh shows the server state again.
    }
  }

  Future<void> markAllRead() async {
    _items = [for (final i in _items) i.read()];
    _unread = 0;
    _notify();
    try {
      await _api.markAllRead();
    } catch (_) {}
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}

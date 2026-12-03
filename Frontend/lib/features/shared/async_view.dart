import 'package:flutter/material.dart';

import '../../core/api/api_exception.dart';
import '../../core/l10n/l10n.dart';
import '../../core/widgets/status_views.dart';
import '../errors/not_found_page.dart';

/// Loads data once (and again on [AsyncViewState.reload]) and shows loading,
/// error-with-retry, 404 or the [builder] content.
class AsyncView<T> extends StatefulWidget {
  const AsyncView({super.key, required this.load, required this.builder, this.errorTitle});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, VoidCallback reload) builder;
  final String? errorTitle;

  @override
  State<AsyncView<T>> createState() => AsyncViewState<T>();
}

class AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  void reload() {
    // Block body: an arrow closure would return the Future, which setState rejects.
    setState(() {
      _future = widget.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const LoadingView();
        final error = snapshot.error;
        if (error is ApiException && error.isNotFound) return const NotFoundPage();
        if (error != null || !snapshot.hasData) {
          return ErrorView(
            title: widget.errorTitle ?? l10n.loadError,
            details: describeError(l10n, error ?? 'unknown'),
            onRetry: reload,
          );
        }
        return widget.builder(context, snapshot.data as T, reload);
      },
    );
  }
}

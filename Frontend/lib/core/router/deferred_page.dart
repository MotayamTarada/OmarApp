import 'package:flutter/widgets.dart';

import '../l10n/l10n.dart';
import '../widgets/status_views.dart';

/// A group of pages compiled into its own file (`deferred as` import).
///
/// On the web the file is downloaded the first time [load] runs; afterwards
/// the pages build instantly. On Android/iOS (and in tests) loading is
/// immediate.
class DeferredLibrary {
  DeferredLibrary(this._loadLibrary);

  final Future<void> Function() _loadLibrary;
  bool _loaded = false;

  bool get isLoaded => _loaded;

  /// Loads the library. Dart downloads a deferred file only once (concurrent
  /// calls share it); after a failure (e.g. offline) the next call tries again.
  Future<void> load() async {
    if (_loaded) return;
    await _loadLibrary();
    _loaded = true;
  }
}

/// Shows [builder]'s page once [library] is loaded: a spinner while its file
/// downloads, an error with retry if that fails.
class DeferredPage extends StatefulWidget {
  const DeferredPage({super.key, required this.library, required this.builder});

  final DeferredLibrary library;
  final WidgetBuilder builder;

  @override
  State<DeferredPage> createState() => _DeferredPageState();
}

class _DeferredPageState extends State<DeferredPage> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (!widget.library.isLoaded) _load();
  }

  void _load() {
    widget.library.load().then(
      (_) {
        if (mounted) setState(() => _failed = false);
      },
      onError: (Object _) {
        if (mounted) setState(() => _failed = true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.library.isLoaded) return widget.builder(context);
    if (_failed) {
      final l10n = context.l10n;
      return ErrorView(
        title: l10n.pageLoadError,
        details: l10n.pageLoadErrorDetails,
        onRetry: () {
          setState(() => _failed = false);
          _load();
        },
      );
    }
    return const LoadingView();
  }
}

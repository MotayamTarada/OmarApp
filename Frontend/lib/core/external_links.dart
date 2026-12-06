import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/l10n.dart';

/// Opens URLs outside the app (browser / PDF viewer). An interface so tests
/// can record the URL instead of launching anything.
abstract interface class ExternalLinks {
  /// Returns false if no app could open the URL.
  Future<bool> open(Uri uri);
}

class UrlLauncherLinks implements ExternalLinks {
  const UrlLauncherLinks();

  @override
  Future<bool> open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Open a contact action, with a copy fallback on devices without a handler.
Future<void> openContactLink(BuildContext context, Uri uri, String value) async {
  final links = context.read<ExternalLinks>();
  final messenger = ScaffoldMessenger.of(context);
  final copied = context.l10n.contactCopied(value);
  try {
    if (await links.open(uri)) return;
  } on PlatformException {
    // A handler was unavailable. Let the user copy the contact information.
  }
  await Clipboard.setData(ClipboardData(text: value));
  if (messenger.mounted) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copied)));
  }
}

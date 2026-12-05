import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/formatting.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/theme_context.dart';
import '../../../core/widgets/info_banner.dart';
import '../../../models/media_attachment.dart';
import '../request_form_controller.dart';
import '../steps/step_widgets.dart';
import 'media_picker_service.dart';

/// Photo/video picker with type, size and count limits and image previews.
/// The files are uploaded (POST /requests/{id}/media) after the request was
/// created; see RequestFormController.uploadAll.
class MediaSection extends StatefulWidget {
  const MediaSection({super.key, required this.controller});

  final RequestFormController controller;

  @override
  State<MediaSection> createState() => _MediaSectionState();
}

class _MediaSectionState extends State<MediaSection> {
  List<String> _messages = const [];
  bool _busy = false;

  Future<void> _add({required bool camera}) async {
    final l10n = context.l10n;
    final picker = context.read<MediaPickerService>();
    final remaining = MediaLimits.maxFiles - widget.controller.media.length;
    if (remaining <= 0) {
      setState(() => _messages = [l10n.mediaErrorCount(MediaLimits.maxFiles)]);
      return;
    }

    setState(() => _busy = true);
    try {
      final files = camera
          ? [?await picker.takePhoto()]
          : await picker.pickMedia(limit: remaining);
      final messages = await widget.controller.addMedia(files, l10n);
      if (mounted) setState(() => _messages = messages);
    } catch (_) {
      if (mounted) setState(() => _messages = [l10n.mediaPickError]);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final media = widget.controller.media;
    final picker = context.read<MediaPickerService>();
    final full = media.length >= MediaLimits.maxFiles;

    return FormSection(
      title: l10n.mediaTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.mediaHint(
              MediaLimits.maxFiles,
              MediaLimits.maxImageBytes ~/ (1024 * 1024),
              MediaLimits.maxVideoBytes ~/ (1024 * 1024),
            ),
            style: text.bodyMedium?.copyWith(color: context.palette.textMuted),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _busy || full ? null : () => _add(camera: false),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(l10n.mediaAdd),
              ),
              if (picker.supportsCamera)
                OutlinedButton.icon(
                  onPressed: _busy || full ? null : () => _add(camera: true),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.mediaCamera),
                ),
              Text(
                l10n.mediaCount(media.length, MediaLimits.maxFiles),
                style: text.bodySmall?.copyWith(color: context.palette.textMuted),
              ),
            ],
          ),
          for (final message in _messages) ...[
            const SizedBox(height: 12),
            InfoBanner(message: message, icon: Icons.error_outline, isError: true),
          ],
          if (media.isNotEmpty) const SizedBox(height: 12),
          for (final item in media)
            ListTile(
              key: ValueKey('media-${item.name}-${item.sizeBytes}'),
              contentPadding: EdgeInsets.zero,
              minTileHeight: 72,
              leading: MediaThumbnail(attachment: item),
              title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '${item.kind == MediaKind.image ? l10n.mediaImage : l10n.mediaVideo} · ${formatBytes(item.sizeBytes)}',
              ),
              trailing: IconButton(
                tooltip: l10n.mediaRemove(item.name),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => widget.controller.removeMedia(item),
              ),
            ),
        ],
      ),
    );
  }
}

/// 56 px square preview: the decoded thumbnail for photos, an icon for
/// videos (and for photos whose preview is not ready or failed).
class MediaThumbnail extends StatelessWidget {
  const MediaThumbnail({super.key, required this.attachment, this.size = 56});

  final MediaAttachment attachment;
  final double size;

  @override
  Widget build(BuildContext context) {
    final thumbnail = attachment.thumbnail;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox.square(
        dimension: size,
        child: thumbnail != null
            ? RawImage(image: thumbnail, fit: BoxFit.cover)
            : ColoredBox(
                color: context.palette.surfaceMuted,
                child: Icon(
                  attachment.kind == MediaKind.image ? Icons.image_outlined : Icons.videocam_outlined,
                  color: context.palette.text,
                ),
              ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/platform_meta.dart';
import '../../features/generate/domain/entities/post_image.dart';

/// Deep-links / native share for each platform. Platforms without a
/// text-capable web composer first copy the text, then open the app.
abstract final class ShareTargets {
  static Future<void> shareText(BuildContext context, String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }

  /// Shares a generated post image through the OS share sheet — from there
  /// users can attach it to any platform composer or save to gallery.
  static Future<void> shareImage(
    BuildContext context,
    GeneratedImage image, {
    String name = 'postpilot-image',
  }) async {
    final extension = image.mimeType.contains('jpeg') ? 'jpg' : 'png';
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            image.bytes,
            mimeType: image.mimeType,
            name: '$name-$extension.${image.aspect.replaceAll(':', 'x')}',
          ),
        ],
      ),
    );
  }

  /// Opens the platform's composer with [text] pre-filled where possible,
  /// otherwise copies to clipboard and opens the platform's feed.
  static Future<void> openComposer(
    BuildContext context,
    PostPlatform platform,
    String text,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final Uri? uri = switch (platform) {
      PostPlatform.x =>
        Uri.parse('https://x.com/intent/post?text=${Uri.encodeComponent(text)}'),
      PostPlatform.threads => Uri.parse(
          'https://www.threads.net/intent/post?text=${Uri.encodeComponent(text)}',
        ),
      PostPlatform.linkedin ||
      PostPlatform.instagram ||
      PostPlatform.facebook => null,
    };

    if (uri != null) {
      final ok = await _launch(uri);
      if (!ok && context.mounted) {
        await _copyFallback(context, platform, text);
      }
      return;
    }
    await _copyFallback(context, platform, text);
    messenger.hideCurrentSnackBar();
  }

  static Future<void> _copyFallback(
    BuildContext context,
    PostPlatform platform,
    String text,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    await ClipboardCopy.copy(text);
    final opened = await _launch(Uri.parse(platformFeedUrl(platform)));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          opened
              ? 'Copied! Paste it in the ${platform.label} composer.'
              : 'Copied to clipboard.',
        ),
      ),
    );
  }

  static Future<bool> _launch(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static String platformFeedUrl(PostPlatform platform) => switch (platform) {
        PostPlatform.x => 'https://x.com/compose/post',
        PostPlatform.linkedin => 'https://www.linkedin.com/feed/',
        PostPlatform.instagram => 'https://www.instagram.com/',
        PostPlatform.threads => 'https://www.threads.net/',
        PostPlatform.facebook => 'https://www.facebook.com/',
      };
}

/// Clipboard indirection so tests can stub it.
class ClipboardCopy {
  static Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));
}

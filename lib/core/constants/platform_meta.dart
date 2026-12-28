import 'package:material_ui/material_ui.dart';

/// Supported publishing platforms.
enum PostPlatform { x, linkedin, instagram, threads, facebook }

extension PostPlatformX on PostPlatform {
  /// Key used inside Gemini JSON responses and Firestore documents.
  String get key => switch (this) {
        PostPlatform.x => 'x',
        PostPlatform.linkedin => 'linkedin',
        PostPlatform.instagram => 'instagram',
        PostPlatform.threads => 'threads',
        PostPlatform.facebook => 'facebook',
      };

  String get label => switch (this) {
        PostPlatform.x => 'X',
        PostPlatform.linkedin => 'LinkedIn',
        PostPlatform.instagram => 'Instagram',
        PostPlatform.threads => 'Threads',
        PostPlatform.facebook => 'Facebook',
      };

  /// Hard character limit for a single text block on this platform.
  int get charLimit => switch (this) {
        PostPlatform.x => 280,
        PostPlatform.threads => 500,
        PostPlatform.linkedin => 3000,
        PostPlatform.instagram => 2200,
        PostPlatform.facebook => 63206,
      };

  Color get color => switch (this) {
        PostPlatform.x => const Color(0xFF111111),
        PostPlatform.linkedin => const Color(0xFF0A66C2),
        PostPlatform.instagram => const Color(0xFFE1306C),
        PostPlatform.threads => const Color(0xFF101010),
        PostPlatform.facebook => const Color(0xFF1877F2),
      };

  IconData get icon => switch (this) {
        PostPlatform.x => Icons.tag,
        PostPlatform.linkedin => Icons.business_center_outlined,
        PostPlatform.instagram => Icons.camera_alt_outlined,
        PostPlatform.threads => Icons.chat_bubble_outline,
        PostPlatform.facebook => Icons.thumb_up_alt_outlined,
      };

  static PostPlatform fromKey(String key) => PostPlatform.values.firstWhere(
        (p) => p.key == key,
        orElse: () => PostPlatform.x,
      );

  static PostPlatform? tryFromKey(String? key) {
    if (key == null) return null;
    for (final p in PostPlatform.values) {
      if (p.key == key) return p;
    }
    return null;
  }
}

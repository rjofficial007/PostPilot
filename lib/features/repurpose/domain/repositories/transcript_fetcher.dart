/// Fetches the source text for a YouTube link (transcript, falling back to
/// title + description).
abstract class TranscriptFetcher {
  Future<String> fetch(String url);
}

/// Extracts a YouTube video id from common URL shapes.
String? extractYouTubeVideoId(String url) {
  final patterns = [
    RegExp(r'youtu\.be/([A-Za-z0-9_-]{11})'),
    RegExp(r'[?&]v=([A-Za-z0-9_-]{11})'),
    RegExp(r'/shorts/([A-Za-z0-9_-]{11})'),
    RegExp(r'/embed/([A-Za-z0-9_-]{11})'),
    RegExp(r'/live/([A-Za-z0-9_-]{11})'),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) return match.group(1);
  }
  return null;
}

/// True when the input looks like a YouTube URL.
bool isYouTubeUrl(String input) =>
    RegExp(r'^(https?://)?(www\.|m\.)?(youtube\.com|youtu\.be)/',
            caseSensitive: false)
        .hasMatch(input.trim());

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/error/app_exceptions.dart';
import '../domain/repositories/transcript_fetcher.dart';

/// Scrapes captions for a YouTube video without any API key:
///  1. resolve the video id,
///  2. pull the watch page HTML and locate `captionTracks`,
///  3. fetch the best track (English → Hindi → first) as json3,
///  4. join the cue texts.
///
/// Falls back to the video's title + description when captions are missing.
/// Works on mobile/desktop; browsers' CORS blocks this on web — the UI
/// suggests pasting blog text there instead.
class YouTubeTranscriptFetcher implements TranscriptFetcher {
  YouTubeTranscriptFetcher({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  @override
  Future<String> fetch(String url) async {
    final videoId = extractYouTubeVideoId(url);
    if (videoId == null) {
      throw const SourceFetchException(
        "That doesn't look like a YouTube link. Try a youtu.be or "
        'youtube.com/watch URL.',
      );
    }

    final html = await _get(
      Uri.parse('https://www.youtube.com/watch?v=$videoId&hl=en'),
    );

    final transcript = await _tryTranscript(html);
    if (transcript != null && transcript.trim().length > 200) {
      return transcript.trim();
    }
    final fallback = _titleAndDescription(html);
    if (fallback.trim().length > 40) {
      return fallback.trim();
    }
    throw const SourceFetchException(
      'Could not read captions for this video. Paste your script or blog '
      'text instead.',
    );
  }

  Future<String?> _tryTranscript(String html) async {
    final tracks = _extractCaptionTracks(html);
    if (tracks.isEmpty) return null;

    Map<String, dynamic>? pick;
    for (final want in ['en', 'hi']) {
      for (final track in tracks) {
        final lang = (track['languageCode'] as String? ?? '').toLowerCase();
        if (lang.startsWith(want)) {
          pick = track;
          break;
        }
      }
      if (pick != null) break;
    }
    pick ??= tracks.first;
    final baseUrl = pick['baseUrl'] as String?;
    if (baseUrl == null || baseUrl.isEmpty) return null;

    final trackUrl = baseUrl.replaceAll(r'\/', '/');
    final body = await _get(Uri.parse('$trackUrl&fmt=json3'));
    return _parseJson3(body);
  }

  List<Map<String, dynamic>> _extractCaptionTracks(String html) {
    const marker = '"captionTracks":';
    final start = html.indexOf(marker);
    if (start < 0) return const [];
    final arrayStart = html.indexOf('[', start);
    if (arrayStart < 0) return const [];

    // Bracket-match the JSON array (quote-aware).
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = arrayStart; i < html.length; i++) {
      final ch = html[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }
      if (ch == '"') {
        inString = true;
      } else if (ch == '[') {
        depth++;
      } else if (ch == ']') {
        depth--;
        if (depth == 0) {
          final raw = html.substring(arrayStart, i + 1);
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              return decoded
                  .whereType<Map>()
                  .map((m) => Map<String, dynamic>.from(m))
                  .toList();
            }
          } on FormatException {
            return const [];
          }
          return const [];
        }
      }
    }
    return const [];
  }

  String _parseJson3(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return '';
    }
    if (decoded is! Map<String, dynamic>) return '';
    final events = decoded['events'];
    if (events is! List) return '';
    final buffer = StringBuffer();
    for (final event in events) {
      if (event is! Map) continue;
      final segs = event['segs'];
      if (segs is! List) continue;
      for (final seg in segs) {
        if (seg is Map) {
          buffer.write(seg['utf8'] ?? '');
        }
      }
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ') // strip [Music], [Applause]
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _titleAndDescription(String html) {
    final titleMatch =
        RegExp(r'<title>(.*?)</title>', dotAll: true).firstMatch(html);
    final descMatch = RegExp(
      r'"shortDescription":"((?:[^"\\]|\\.)*)"',
    ).firstMatch(html);
    final title = titleMatch?.group(1)?.replaceAll('&amp;', '&') ?? '';
    final description =
        descMatch?.group(1)?.replaceAll(r'\n', '\n') ?? '';
    return 'Title: $title\n\nDescription: $description';
  }

  Future<String> _get(Uri uri) async {
    try {
      final response = await _client
          .get(
            uri,
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
                  'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 '
                  'Safari/537.36',
              'Accept-Language': 'en-US,en;q=0.9,hi;q=0.8',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw SourceFetchException(
          'YouTube returned HTTP ${response.statusCode}.',
        );
      }
      return response.body;
    } on SourceFetchException {
      rethrow;
    } catch (e) {
      throw SourceFetchException(
        'Could not reach YouTube. Check your connection or paste the text.',
        e,
      );
    }
  }
}

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../../../core/error/app_exceptions.dart';

/// Fetches a pasted URL and extracts readable article text (used for
/// "paste a link" input and blog repurposing). Mobile/desktop only — on
/// web, browsers' CORS rules block arbitrary hosts, so users paste text
/// directly instead.
class ArticleExtractor {
  ArticleExtractor({http.Client? client, this.maxChars = 15000})
      : _client = client ?? http.Client();

  final http.Client _client;
  final int maxChars;

  static final _urlPattern = RegExp(
    r'^https?://[^\s]+\.[^\s]{2,}',
    caseSensitive: false,
  );

  bool isProbablyUrl(String input) => _urlPattern.hasMatch(input.trim());

  Future<String> extractFromUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw const SourceFetchException(
        "That doesn't look like a valid link. Paste a full https:// URL or "
        'switch to the Idea tab.',
      );
    }
    try {
      final response = await _client
          .get(
            uri.replace(scheme: 'https'),
            headers: {
              'User-Agent':
                  'Mozilla/5.0 (compatible; PostPilotBot/1.0; +https://postpilot.app)',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw SourceFetchException(
          'Could not read that page (HTTP ${response.statusCode}). Paste the '
          'article text instead.',
        );
      }
      final document = html_parser.parse(response.body);
      // Strip non-content nodes before extracting text.
      document.querySelectorAll('script, style, nav, footer, header, aside, '
              'noscript, iframe, form')
          .forEach((node) => node.remove());
      final bodyText =
          document.body?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
      if (bodyText.length < 80) {
        throw const SourceFetchException(
          'Could not find readable text on that page. Paste the article '
          'text instead.',
        );
      }
      return bodyText.length > maxChars
          ? bodyText.substring(0, maxChars)
          : bodyText;
    } on SourceFetchException {
      rethrow;
    } catch (e) {
      throw SourceFetchException(
        'Could not fetch that link. Check it in a browser, or paste the '
        'article text instead.',
        e,
      );
    }
  }
}

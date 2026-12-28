import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/features/repurpose/domain/repositories/transcript_fetcher.dart';

void main() {
  group('YouTube URL parsing', () {
    test('extracts ids from every common URL shape', () {
      const id = 'dQw4w9WgXcQ';
      expect(
        extractYouTubeVideoId('https://www.youtube.com/watch?v=$id'),
        id,
      );
      expect(extractYouTubeVideoId('https://youtu.be/$id'), id);
      expect(
        extractYouTubeVideoId('https://www.youtube.com/shorts/$id'),
        id,
      );
      expect(
        extractYouTubeVideoId('https://www.youtube.com/embed/$id'),
        id,
      );
      expect(
        extractYouTubeVideoId('https://www.youtube.com/live/$id?feature=share'),
        id,
      );
      expect(
        extractYouTubeVideoId(
          'https://m.youtube.com/watch?t=120&v=$id',
        ),
        id,
      );
    });

    test('returns null for non-YouTube links and garbage', () {
      expect(extractYouTubeVideoId('https://example.com/watch?v=12345'), isNull);
      expect(extractYouTubeVideoId('not a url'), isNull);
      expect(extractYouTubeVideoId(''), isNull);
    });

    test('isYouTubeUrl discriminates correctly', () {
      expect(isYouTubeUrl('https://youtu.be/dQw4w9WgXcQ'), isTrue);
      expect(isYouTubeUrl('youtube.com/watch?v=x'), isTrue);
      expect(isYouTubeUrl('https://vimeo.com/12345'), isFalse);
      expect(isYouTubeUrl('just some blog text'), isFalse);
    });
  });
}

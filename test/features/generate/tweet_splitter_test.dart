import 'package:flutter_test/flutter_test.dart';
import 'package:postpilot/features/generate/domain/services/tweet_splitter.dart';

void main() {
  const splitter = TweetSplitter();

  group('TweetSplitter', () {
    test('passes short text through unchanged', () {
      const text = 'Shipped UPI autoretries today 🚀';
      expect(splitter.split(text), [text]);
    });

    test('returns empty list for empty input', () {
      expect(splitter.split(''), isEmpty);
      expect(splitter.split('   '), isEmpty);
    });

    test('splits long text into tweets all within 280 chars', () {
      final text =
          List.generate(12, (i) => 'Sentence number $i explains a specific '
              'lesson from building the payments retry system this week.')
              .join(' ');
      final tweets = splitter.split(text);

      expect(tweets.length, greaterThan(1));
      for (final tweet in tweets) {
        expect(tweet.length, lessThanOrEqualTo(280),
            reason: 'Tweet exceeded limit: ${tweet.length} chars');
      }
      // No words lost.
      final joinedWords =
          tweets.map((t) => t.replaceAll(RegExp(r'^\d+/\d+\s'), '')).join(' ');
      for (final word in text.split(' ')) {
        expect(joinedWords.contains(word), isTrue,
            reason: 'Missing word: $word');
      }
      // Numbered.
      expect(tweets.first, startsWith('1/'));
      expect(tweets.last, startsWith('${tweets.length}/'));
    });

    test('prefers paragraph boundaries', () {
      final text = '${'A' * 150}\n\n${'B' * 150}\n\n${'C' * 150}';
      final tweets = splitter.split(text);
      expect(tweets.length, 3);
      expect(tweets[0].contains('AAAA'), isTrue);
      expect(tweets[1].contains('BBBB'), isTrue);
      expect(tweets[2].contains('CCCC'), isTrue);
    });

    test('hard-cuts a single enormous word within the limit', () {
      final text = 'X' * 700;
      final tweets = splitter.split(text);
      expect(tweets.length, greaterThan(1));
      for (final tweet in tweets) {
        expect(tweet.length, lessThanOrEqualTo(280));
      }
    });

    test('exact 280-char input stays a single tweet', () {
      final text = 'Y' * 280;
      expect(splitter.split(text), [text]);
    });
  });
}

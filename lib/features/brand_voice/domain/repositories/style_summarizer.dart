/// AI abstraction that distills 5–10 sample posts into a reusable style
/// summary. Implemented with Gemini; swappable like every provider.
abstract class StyleSummarizer {
  Future<String> summarize({required List<String> samplePosts});
}

/// Enforces X's 280-character limit per tweet. Long text is split into
/// numbered thread chunks on paragraph, sentence, then word boundaries —
/// never mid-word unless a single word exceeds the budget.
class TweetSplitter {
  const TweetSplitter({this.maxLength = 280});

  static const int defaultMaxLength = 280;

  final int maxLength;

  /// Returns a list of tweets, each guaranteed ≤ [maxLength] characters.
  /// A single short input passes through unchanged.
  List<String> split(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [];
    if (trimmed.length <= maxLength) return [trimmed];

    // Room for the "12/34 " numbering prefix.
    final estimatedCount =
        (trimmed.length / (maxLength * 0.7)).ceil().clamp(2, 99);
    final prefixBudget = '${estimatedCount}99 '.length;
    final budget = maxLength - prefixBudget - 2;

    final chunks = _splitByBoundaries(trimmed, budget);
    final count = chunks.length;
    return [
      for (var i = 0; i < count; i++) '${i + 1}/$count ${chunks[i]}',
    ];
  }

  List<String> _splitByBoundaries(String text, int budget) {
    final chunks = <String>[];

    void push(String piece) {
      final p = piece.trim();
      if (p.isEmpty) return;
      if (p.length <= budget) {
        chunks.add(p);
        return;
      }
      // Piece still too long — go one level finer.
      final finer = _splitFiner(p, budget);
      chunks.addAll(finer);
    }

    // Level 1: paragraphs.
    final paragraphs = text.split(RegExp(r'\n\s*\n'));
    if (paragraphs.length > 1) {
      for (final p in paragraphs) {
        push(p);
      }
      return chunks;
    }

    // Level 2: sentences.
    final sentences =
        text.split(RegExp(r'(?<=[.!?।])\s+')).where((s) => s.trim().isNotEmpty);
    for (final s in sentences) {
      push(s);
    }
    if (chunks.isEmpty) push(text);
    return chunks;
  }

  List<String> _splitFiner(String text, int budget) {
    // Level 3: comma/clause boundaries, then words, then hard cut.
    final clauses = text.split(RegExp(r'(?<=[,;:—])\s+'));
    if (clauses.length > 1) {
      return _greedyPack(clauses, budget);
    }
    final words = text.split(RegExp(r'\s+'));
    if (words.length > 1) {
      return _greedyPack(words, budget);
    }
    // Single enormous word — hard cut.
    final out = <String>[];
    for (var i = 0; i < text.length; i += budget) {
      out.add(text.substring(i, (i + budget).clamp(0, text.length)));
    }
    return out;
  }

  /// Packs fragments into ≤ budget chunks without breaking any fragment.
  List<String> _greedyPack(List<String> fragments, int budget) {
    final chunks = <String>[];
    final current = StringBuffer();
    for (final fragment in fragments) {
      final f = fragment.trim();
      if (f.isEmpty) continue;
      if (f.length > budget) {
        // Flush what we have, then recurse on the oversized fragment.
        if (current.isNotEmpty) {
          chunks.add(current.toString().trim());
          current.clear();
        }
        chunks.addAll(_splitFiner(f, budget));
        continue;
      }
      if (current.isEmpty) {
        current.write(f);
      } else if (current.length + 1 + f.length <= budget) {
        current
          ..write(' ')
          ..write(f);
      } else {
        chunks.add(current.toString().trim());
        current
          ..clear()
          ..write(f);
      }
    }
    if (current.isNotEmpty) chunks.add(current.toString().trim());
    return chunks;
  }
}

/// X (Twitter) prompt rules. Enforced again client-side by TweetSplitter.
String xPrompt() => '''
## X (Twitter)
- Choose ONE format: single post OR thread.
- Single post → fill "singleText" (≤ 280 characters INCLUDING spaces,
  emojis and hashtags).
- Thread → fill "threadTweets" with 3–7 tweets. EVERY tweet ≤ 280
  characters. Tweet 1 must hook hard; each tweet should stand alone;
  end the last tweet with a takeaway or question.
- At most 1–2 hashtags in total, only if genuinely useful.
- No URLs unless they come from the user's idea.
''';

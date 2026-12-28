/// Instagram prompt rules.
String instagramPrompt() => '''
## Instagram
- Fill "caption" (≤ 220 words): hook first line, short punchy lines, a
  few relevant emojis, a CTA (save this / share with a friend / comment).
- Fill "hashtags" with EXACTLY 15 hashtags: 5 broad, 5 niche, 5 highly
  specific. No repetitions, no banned/spammy tags.
- Fill "carouselSlides" with 5–7 slides. Slide format:
  "1. <Slide title> — <1–2 lines of slide text>". Slide 1 is the hook,
  the last slide is the CTA.
''';

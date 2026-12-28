import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../generate/presentation/generate_providers.dart';
import '../../repurpose/domain/repositories/transcript_fetcher.dart';
import 'gemini_content_planner.dart';
import 'youtube_transcript_fetcher.dart';
import '../domain/repositories/content_planner.dart';

final transcriptFetcherProvider = Provider<TranscriptFetcher>(
  (ref) => YouTubeTranscriptFetcher(),
);

final contentPlannerProvider = Provider<ContentPlanner>((ref) {
  return GeminiContentPlanner(ref.watch(geminiClientProvider));
});

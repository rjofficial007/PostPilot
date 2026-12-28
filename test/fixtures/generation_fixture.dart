import 'dart:convert';

import 'package:postpilot/core/constants/language.dart';
import 'package:postpilot/core/constants/platform_meta.dart';
import 'package:postpilot/core/constants/tone.dart';
import 'package:postpilot/features/generate/domain/entities/generation.dart';

/// Canonical Gemini-shaped JSON used across parser and widget tests.
const String fullPostsJson = r'''
{
  "posts": [
    {
      "platform": "x",
      "threadTweets": [
        "Everyone ships UPI. Almost nobody ships UPI that survives a bank outage. Here is what we learned building autoretries: 1/",
        "We saw 4.2% of payments silently fail at peak hours. The culprit: gateway timeouts treated as final failures. 2/",
        "Fix: idempotent retry keys + a 90s reconciliation window. Charge success rate went from 95.8% to 99.1%. 3/"
      ],
      "hashtags": ["#BuildInPublic"]
    },
    {
      "platform": "linkedin",
      "hook": "We increased payment success by 3.3 points in one week.",
      "body": "Most teams treat a gateway timeout as a failure. It is not. It is an unknown. We built a reconciliation window with idempotent retry keys and watched the unknowns collapse into successes. The lesson: in payments, the state you cannot see is the state that costs you money.",
      "takeaway": "Treat 'unknown' as a first-class payment status.",
      "hashtags": ["#Payments", "#Fintech", "#BuildInPublic"]
    },
    {
      "platform": "instagram",
      "caption": "3.3 points. That is what one week of fixing payment retries bought us. Swipe to see exactly how we did it →",
      "hashtags": ["#fintech", "#startupindia", "#upi", "#payments", "#buildinpublic", "#androiddev", "#flutterdev", "#saas", "#founderlife", "#techindia", "#coding", "#productbuild", "#startupstory", "#softwareengineering", "#makergrind"],
      "carouselSlides": [
        "1. The problem — 4.2% silent failures",
        "2. Root cause — timeouts treated as final",
        "3. The fix — idempotent retry keys",
        "4. Results — 95.8% → 99.1%",
        "5. Save this for your next payments build"
      ]
    },
    {
      "platform": "threads",
      "message": "Your UPI 'declined' payment might actually have SUCCEEDED at the bank. We found 4.2% were ghosts. Reconciliation window = fixed. 🤯"
    },
    {
      "platform": "facebook",
      "message": "Last week we shipped payment autoretries. The wild part? 4.2% of 'failed' payments were actually stuck in an unknown state at the bank. Once we added a reconciliation window, success rate jumped from 95.8% to 99.1%. Have you audited your declined payments lately?"
    }
  ]
}
''';

/// A single X post that is far beyond 280 chars — parser must thread it.
const String oversizedSingleTweetJson = r'''
{
  "posts": [
    {
      "platform": "x",
      "singleText": "We rebuilt our entire payments stack around one idea: that an unknown state is worse than a failure. Gateway timeouts used to be treated as final declines, silently dropping 4.2% of checkout revenue every single month during peak hours. Now every timeout enters a reconciliation window with idempotent retry keys and settles within ninety seconds. Charge success climbed from 95.8 percent to 99.1 percent. The lesson generalizes: in payment systems, visibility is revenue."
    }
  ]
}
''';

/// All five platform posts from the canonical fixture.
List<GeneratedPost> buildAllFixturePosts() {
  final decoded = jsonDecode(fullPostsJson) as Map<String, dynamic>;
  return (decoded['posts'] as List)
      .map((p) => GeneratedPost.fromJson(Map<String, dynamic>.from(p as Map)))
      .toList();
}

GenerationResult buildFixtureResult({
  List<String> platforms = const ['x', 'linkedin'],
}) {
  final all = buildAllFixturePosts();
  final wanted =
      all.where((p) => platforms.contains(p.platform.key)).toList();
  return GenerationResult(
    id: 'fixture-1',
    request: GenerateRequest(
      idea: 'We shipped UPI autoretries',
      platforms: platforms
          .map((k) => PostPlatformX.tryFromKey(k) ?? PostPlatform.x)
          .toList(),
      tone: ToneX.fromName('casual'),
      language: AppLanguageX.fromName('english'),
    ),
    posts: wanted,
    createdAt: DateTime.parse('2026-11-29T10:00:00.000Z'),
  );
}

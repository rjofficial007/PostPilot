import '../../../../core/constants/language.dart';
import '../../../../core/constants/platform_meta.dart';
import '../../../../core/constants/tone.dart';

/// What kind of generation produced this result.
enum GenerationKind { posts, plan }

/// A creator's generation request.
class GenerateRequest {
  const GenerateRequest({
    required this.idea,
    required this.platforms,
    required this.tone,
    required this.language,
    this.kind = GenerationKind.posts,
    this.sourceTitle,
  });

  /// The raw idea, extracted article text, or transcript.
  final String idea;
  final List<PostPlatform> platforms;
  final Tone tone;
  final AppLanguage language;
  final GenerationKind kind;

  /// e.g. YouTube video title when the idea was repurposed.
  final String? sourceTitle;

  Map<String, dynamic> toJson() => {
        'idea': idea,
        'platforms': platforms.map((p) => p.key).toList(),
        'tone': tone.name,
        'language': language.name,
        'kind': kind.name,
        if (sourceTitle != null) 'sourceTitle': sourceTitle,
      };

  factory GenerateRequest.fromJson(Map<String, dynamic> json) {
    return GenerateRequest(
      idea: (json['idea'] ?? '') as String,
      platforms: ((json['platforms'] as List?) ?? const [])
          .map((k) => PostPlatformX.tryFromKey(k.toString()))
          .whereType<PostPlatform>()
          .toList(),
      tone: ToneX.fromName(json['tone'] as String?),
      language: AppLanguageX.fromName(json['language'] as String?),
      kind: (json['kind'] ?? GenerationKind.posts.name) as String ==
              GenerationKind.plan.name
          ? GenerationKind.plan
          : GenerationKind.posts,
      sourceTitle: json['sourceTitle'] as String?,
    );
  }
}

/// One platform-native post. Optional fields are filled according to the
/// platform's native format (see [PostPlatformX]).
class GeneratedPost {
  const GeneratedPost({
    required this.platform,
    this.singleText,
    this.threadTweets,
    this.hook,
    this.body,
    this.takeaway,
    this.caption,
    this.carouselSlides,
    this.message,
    this.hashtags = const [],
    this.planDay,
    this.planTheme,
  });

  final PostPlatform platform;

  /// X — single post mode (≤ 280 chars).
  final String? singleText;

  /// X — thread mode (each tweet ≤ 280 chars).
  final List<String>? threadTweets;

  /// LinkedIn — hook, body, takeaway + 3 hashtags.
  final String? hook;
  final String? body;
  final String? takeaway;

  /// Instagram — caption + 15 hashtags + carousel outline.
  final String? caption;
  final List<String>? carouselSlides;

  /// Threads (short, conversational) and Facebook (longer, community).
  final String? message;

  final List<String> hashtags;

  /// Repurpose plans: which day of the 7-day plan this post belongs to.
  final int? planDay;
  final String? planTheme;

  /// True when any text field exceeds the platform limit (defensive — the
  /// parser already enforces limits).
  bool get needsTrim => false;

  /// Ready-to-paste text for copy/share/schedule.
  String get primaryText {
    switch (platform) {
      case PostPlatform.x:
        if (threadTweets != null && threadTweets!.isNotEmpty) {
          return threadTweets!
              .asMap()
              .entries
              .map((e) => '${e.key + 1}/ ${e.value}')
              .join('\n\n');
        }
        return singleText ?? '';
      case PostPlatform.linkedin:
        return [
          hook,
          body,
          if (takeaway != null && takeaway!.isNotEmpty) takeaway,
          if (hashtags.isNotEmpty) hashtags.join(' '),
        ].whereType<String>().where((s) => s.isNotEmpty).join('\n\n');
      case PostPlatform.instagram:
        return [
          caption ?? '',
          if (hashtags.isNotEmpty) hashtags.join(' '),
        ].where((s) => s.isNotEmpty).join('\n\n');
      case PostPlatform.threads:
      case PostPlatform.facebook:
        return message ?? '';
    }
  }

  /// Short human label of the post's native format.
  String get formatLabel {
    if (planDay != null) return 'Day $planDay';
    return switch (platform) {
      PostPlatform.x => (threadTweets?.length ?? 0) > 1
          ? 'Thread · ${threadTweets!.length} tweets'
          : 'Single post',
      PostPlatform.linkedin => 'Hook + body + takeaway',
      PostPlatform.instagram => carouselSlides != null &&
              carouselSlides!.isNotEmpty
          ? 'Caption · ${carouselSlides!.length}-slide carousel'
          : 'Caption',
      PostPlatform.threads => 'Conversational post',
      PostPlatform.facebook => 'Community post',
    };
  }

  Map<String, dynamic> toJson() => {
        'platform': platform.key,
        if (singleText != null) 'singleText': singleText,
        if (threadTweets != null) 'threadTweets': threadTweets,
        if (hook != null) 'hook': hook,
        if (body != null) 'body': body,
        if (takeaway != null) 'takeaway': takeaway,
        if (caption != null) 'caption': caption,
        if (carouselSlides != null) 'carouselSlides': carouselSlides,
        if (message != null) 'message': message,
        'hashtags': hashtags,
        if (planDay != null) 'planDay': planDay,
        if (planTheme != null) 'planTheme': planTheme,
      };

  factory GeneratedPost.fromJson(Map<String, dynamic> json) {
    List<String>? stringList(String key) =>
        (json[key] as List?)?.map((e) => e.toString()).toList();

    return GeneratedPost(
      platform: PostPlatformX.tryFromKey(json['platform'] as String?) ??
          PostPlatform.x,
      singleText: json['singleText'] as String?,
      threadTweets: stringList('threadTweets'),
      hook: json['hook'] as String?,
      body: json['body'] as String?,
      takeaway: json['takeaway'] as String?,
      caption: json['caption'] as String?,
      carouselSlides: stringList('carouselSlides'),
      message: json['message'] as String?,
      hashtags: stringList('hashtags') ?? const [],
      planDay: (json['planDay'] as num?)?.toInt(),
      planTheme: json['planTheme'] as String?,
    );
  }

  GeneratedPost copyWith({
    String? singleText,
    List<String>? threadTweets,
    String? hook,
    String? body,
    String? takeaway,
    String? caption,
    List<String>? carouselSlides,
    String? message,
    List<String>? hashtags,
    int? planDay,
    String? planTheme,
  }) {
    return GeneratedPost(
      platform: platform,
      singleText: singleText ?? this.singleText,
      threadTweets: threadTweets ?? this.threadTweets,
      hook: hook ?? this.hook,
      body: body ?? this.body,
      takeaway: takeaway ?? this.takeaway,
      caption: caption ?? this.caption,
      carouselSlides: carouselSlides ?? this.carouselSlides,
      message: message ?? this.message,
      hashtags: hashtags ?? this.hashtags,
      planDay: planDay ?? this.planDay,
      planTheme: planTheme ?? this.planTheme,
    );
  }
}

/// A full generation: the request snapshot plus one post per platform.
class GenerationResult {
  const GenerationResult({
    required this.id,
    required this.request,
    required this.posts,
    required this.createdAt,
    this.favorite = false,
    this.folderId,
  });

  final String id;
  final GenerateRequest request;
  final List<GeneratedPost> posts;
  final DateTime createdAt;
  final bool favorite;
  final String? folderId;

  /// All searchable text (idea + every post's content).
  String get searchableText {
    final buffer = StringBuffer(request.idea);
    for (final post in posts) {
      buffer
        ..write(' ')
        ..write(post.primaryText)
        ..write(' ')
        ..write(post.hashtags.join(' '));
    }
    return buffer.toString().toLowerCase();
  }

  GenerationResult copyWith({
    String? id,
    GenerateRequest? request,
    List<GeneratedPost>? posts,
    DateTime? createdAt,
    bool? favorite,
    String? folderId,
  }) {
    return GenerationResult(
      id: id ?? this.id,
      request: request ?? this.request,
      posts: posts ?? this.posts,
      createdAt: createdAt ?? this.createdAt,
      favorite: favorite ?? this.favorite,
      folderId: folderId ?? this.folderId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'request': request.toJson(),
        'posts': posts.map((p) => p.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'favorite': favorite,
        if (folderId != null) 'folderId': folderId,
      };

  factory GenerationResult.fromJson(Map<String, dynamic> json) {
    return GenerationResult(
      id: (json['id'] ?? '') as String,
      request: GenerateRequest.fromJson(
        (json['request'] ?? <String, dynamic>{}) as Map<String, dynamic>,
      ),
      posts: ((json['posts'] as List?) ?? const [])
          .whereType<Map>()
          .map((p) => GeneratedPost.fromJson(Map<String, dynamic>.from(p)))
          .toList(),
      createdAt: _parseDate(json['createdAt']),
      favorite: (json['favorite'] ?? false) as bool,
      folderId: json['folderId'] as String?,
    );
  }

  static DateTime _parseDate(Object? value) {
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}

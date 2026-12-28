import '../../../../core/constants/platform_meta.dart';

enum ScheduledStatus { pending, published, cancelled }

extension ScheduledStatusX on ScheduledStatus {
  static ScheduledStatus fromName(String? name) =>
      ScheduledStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => ScheduledStatus.pending,
      );
}

/// A draft scheduled for publishing on a specific platform at a specific
/// time, optionally with a local reminder notification.
class ScheduledPost {
  const ScheduledPost({
    required this.id,
    required this.platform,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.notify,
    required this.createdAt,
    this.status = ScheduledStatus.pending,
    this.generationId,
  });

  final String id;
  final PostPlatform platform;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final bool notify;
  final ScheduledStatus status;
  final String? generationId;
  final DateTime createdAt;

  bool get isUpcoming =>
      status == ScheduledStatus.pending &&
      scheduledAt.isAfter(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'platform': platform.key,
        'title': title,
        'body': body,
        'scheduledAt': scheduledAt.toIso8601String(),
        'notify': notify,
        'status': status.name,
        if (generationId != null) 'generationId': generationId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ScheduledPost.fromJson(Map<String, dynamic> json) =>
      ScheduledPost(
        id: (json['id'] ?? '') as String,
        platform: PostPlatformX.tryFromKey(json['platform'] as String?) ??
            PostPlatform.x,
        title: (json['title'] ?? '') as String,
        body: (json['body'] ?? '') as String,
        scheduledAt: _date(json['scheduledAt']),
        notify: (json['notify'] ?? false) as bool,
        status: ScheduledStatusX.fromName(json['status'] as String?),
        generationId: json['generationId'] as String?,
        createdAt: _date(json['createdAt']),
      );

  static DateTime _date(Object? value) {
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}

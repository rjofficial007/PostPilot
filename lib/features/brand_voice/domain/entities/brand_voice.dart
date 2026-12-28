/// A distilled style profile built from the user's past posts. Its
/// [styleSummary] is injected into every generation prompt.
class BrandVoice {
  const BrandVoice({
    required this.id,
    required this.name,
    required this.styleSummary,
    required this.samplePosts,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String styleSummary;
  final List<String> samplePosts;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  BrandVoice copyWith({
    String? name,
    String? styleSummary,
    List<String>? samplePosts,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return BrandVoice(
      id: id,
      name: name ?? this.name,
      styleSummary: styleSummary ?? this.styleSummary,
      samplePosts: samplePosts ?? this.samplePosts,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'styleSummary': styleSummary,
        'samplePosts': samplePosts,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BrandVoice.fromJson(Map<String, dynamic> json) => BrandVoice(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? 'My voice') as String,
        styleSummary: (json['styleSummary'] ?? '') as String,
        samplePosts: ((json['samplePosts'] as List?) ?? const [])
            .map((e) => e.toString())
            .toList(),
        isActive: (json['isActive'] ?? false) as bool,
        createdAt: _date(json['createdAt']),
        updatedAt: _date(json['updatedAt']),
      );

  static DateTime _date(Object? value) {
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value) ?? DateTime.now().toUtc();
    }
    return DateTime.now().toUtc();
  }
}

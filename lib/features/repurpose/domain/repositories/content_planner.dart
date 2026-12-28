import '../../../../core/constants/language.dart';
import '../../../../core/constants/tone.dart';
import '../../../generate/domain/entities/plan.dart';

/// What the planner needs to build a 7-day content plan.
class PlanRequest {
  const PlanRequest({
    required this.sourceText,
    required this.platforms,
    required this.tone,
    required this.language,
    this.sourceTitle,
    this.brandVoiceSummary,
  });

  final String sourceText;
  final List<String> platforms;
  final Tone tone;
  final AppLanguage language;
  final String? sourceTitle;
  final String? brandVoiceSummary;
}

/// Domain-level abstraction over the AI planner.
abstract class ContentPlanner {
  Future<ContentPlan> createPlan(PlanRequest request);
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/app_router.dart';
import '../../../brand_voice/presentation/brand_voice_providers.dart';
import '../generate_providers.dart';

class UsageBadge extends ConsumerWidget {
  const UsageBadge({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(usageInfoProvider).when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (summary) {
            if (summary == null) return const SizedBox.shrink();
            final s = Theme.of(context).colorScheme;
            return Padding(
                padding: const EdgeInsets.only(right: 18),
                child: Tooltip(
                    message: 'Generations used today. Resets at midnight IST.',
                    child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 11, vertical: 7),
                        decoration: BoxDecoration(
                            color: s.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: s.outlineVariant)),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(
                              summary.exhausted
                                  ? Icons.block
                                  : Icons.workspace_premium,
                              color: summary.exhausted
                                  ? s.error
                                  : const Color(0xFFD99C25),
                              size: 16),
                          const SizedBox(width: 5),
                          Text('${summary.used} / ${summary.limit}',
                              style: Theme.of(context).textTheme.labelMedium)
                        ]))));
          });
}

class BrandVoiceCard extends ConsumerWidget {
  const BrandVoiceCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(activeBrandVoiceSummaryProvider).asData?.value;
    final active = summary != null && summary.isNotEmpty;
    final s = Theme.of(context).colorScheme;
    return Card(
        child: ListTile(
            dense: true,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            leading: Icon(Icons.auto_awesome_outlined, color: s.primary),
            title: const Text('My Brand Voice',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            subtitle: Text(
                active
                    ? 'Your personal writing style is active'
                    : 'Teach PostPilot your writing style',
                style: const TextStyle(fontSize: 11)),
            trailing: const Icon(Icons.chevron_right, size: 19),
            onTap: () => context.push(Routes.brandVoice)));
  }
}

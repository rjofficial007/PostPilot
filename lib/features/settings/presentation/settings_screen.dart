import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/language.dart';
import '../../../core/constants/tone.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../brand_voice/presentation/brand_voice_providers.dart';
import '../../calendar/data/notification_service.dart';
import '../../generate/presentation/generate_providers.dart';
import 'settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final settings = ref.watch(settingsControllerProvider);
    final c = ref.read(settingsControllerProvider.notifier);
    final session = ref.watch(currentSessionProvider);
    final voices = ref.watch(brandVoiceListProvider).asData?.value ?? [];
    final active = voices.where((v) => v.isActive).firstOrNull;
    final usage = ref.watch(usageInfoProvider);
    return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            children: [
              Text('Manage your PostPilot experience.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: s.onSurfaceVariant)),
              const SizedBox(height: 20),
              Card(
                  child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(children: [
                        CircleAvatar(
                            radius: 24,
                            backgroundColor: s.primaryContainer,
                            child: Text(
                                (session?.shortName ?? 'Creator')
                                    .characters
                                    .first
                                    .toUpperCase(),
                                style: TextStyle(
                                    color: s.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 23))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(session?.shortName ?? 'Creator',
                                  style: theme.textTheme.titleMedium),
                              const SizedBox(height: 3),
                              Text(
                                  session?.isGuest == true
                                      ? 'Guest account'
                                      : session?.email ?? 'Not signed in',
                                  style: theme.textTheme.bodySmall)
                            ])),
                      ]))),
              const SectionLabel('Account'),
              Card(
                  child: Column(children: [
                _row(Icons.person_outline, 'Personal information',
                    onTap: () => _sheet(context, 'Personal information', [
                          Text(session?.shortName ?? 'Not signed in',
                              style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(session?.isGuest == true
                              ? 'You’re using a guest account. Link Google to keep your drafts across devices.'
                              : session?.email ?? ''),
                          const SizedBox(height: 12),
                          const Text(
                              'Profile details come from your sign-in account.')
                        ])),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.link, 'Connected accounts',
                    detail: session?.isGuest == true ? 'Guest' : 'Google',
                    onTap: () => _sheet(context, 'Connected accounts', [
                          Text(session?.isGuest == true
                              ? 'Link Google to keep your drafts across devices.'
                              : 'Signed in with ${session?.email ?? "your account"}.'),
                          const SizedBox(height: 12),
                          const Text(
                              'Social platforms open in their own apps. No social account connection or auto-publishing is enabled.'),
                          if (session?.isGuest == true) ...[
                            const SizedBox(height: 18),
                            FilledButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  ref
                                      .read(authControllerProvider.notifier)
                                      .linkGuestWithGoogle();
                                },
                                child: const Text('Link Google'))
                          ]
                        ])),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.workspace_premium_outlined, 'Subscription & usage',
                    detail: usage.asData?.value?.isPro == true ? 'Pro' : 'Free',
                    onTap: () => _sheet(context, 'Subscription & usage', [
                          usage.when(
                              loading: () => const LinearProgressIndicator(),
                              error: (e, _) => Text(friendlyMessage(e)),
                              data: (summary) => summary == null
                                  ? const Text('Sign in to see your usage.')
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                          Text(
                                              summary.isPro
                                                  ? 'Pro plan'
                                                  : 'Free plan',
                                              style:
                                                  theme.textTheme.titleMedium),
                                          const SizedBox(height: 12),
                                          Text(
                                              '${summary.used} / ${summary.limit} generations today'),
                                          const SizedBox(height: 10),
                                          LinearProgressIndicator(
                                              value: summary.limit == 0
                                                  ? 0
                                                  : (summary.used /
                                                          summary.limit)
                                                      .clamp(0, 1)),
                                          const SizedBox(height: 10),
                                          const Text(
                                              'Daily limits reset at midnight IST. Upgrade payments are not available yet.')
                                        ]))
                        ])),
              ])),
              const SectionLabel('Preferences'),
              Card(
                  child: Column(children: [
                _row(Icons.language, 'Default language',
                    detail: settings.defaultLanguage.label,
                    onTap: () => _choose(
                        context,
                        'Default language',
                        AppLanguage.values,
                        settings.defaultLanguage,
                        (v) => v.label,
                        c.setLanguage)),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.tune, 'Default tone',
                    detail: settings.defaultTone.label,
                    onTap: () => _choose(context, 'Default tone', Tone.values,
                        settings.defaultTone, (v) => v.label, c.setTone)),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.auto_awesome_outlined, 'Default brand voice',
                    detail: active?.name ?? 'None',
                    onTap: () => context.push(Routes.brandVoice)),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.grid_view_outlined, 'Default platforms',
                    detail: '${settings.defaultPlatforms.length} selected',
                    onTap: () => _sheet(context, 'Default platforms', [
                          Consumer(
                              builder: (_, ref, __) => PlatformTiles(
                                  selected: ref
                                      .watch(settingsControllerProvider)
                                      .defaultPlatforms,
                                  onToggle: c.togglePlatform))
                        ])),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.contrast, 'Appearance',
                    detail: settings.themeMode.name,
                    onTap: () => _choose(
                        context,
                        'Appearance',
                        ThemeMode.values,
                        settings.themeMode,
                        (v) => v.name,
                        c.setThemeMode)),
              ])),
              const SectionLabel('Notifications'),
              Card(
                  child: Column(children: [
                _row(Icons.notifications_none, 'Publishing reminders',
                    onTap: () => _sheet(context, 'Publishing reminders', [
                          const Text(
                              'Choose “Remind me” when scheduling a post. A local notification is sent at the scheduled time; PostPilot does not publish for you.'),
                          const SizedBox(height: 16),
                          FilledButton(
                              onPressed: () async {
                                await NotificationService.instance
                                    .requestPermission();
                                if (context.mounted) Navigator.pop(context);
                              },
                              child:
                                  const Text('Request notification permission'))
                        ])),
                const Divider(indent: 14, endIndent: 14),
                _row(Icons.calendar_month_outlined, 'Scheduled post reminders',
                    onTap: () => context.go(Routes.calendar)),
              ])),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                  onPressed: session == null
                      ? null
                      : () =>
                          ref.read(authControllerProvider.notifier).signOut(),
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Sign out')),
              const SizedBox(height: 20),
              Center(
                  child: Text('PostPilot v1.0.0 · Made in India',
                      style: theme.textTheme.bodySmall)),
            ]));
  }

  Widget _row(IconData icon, String label,
          {String? detail, required VoidCallback onTap}) =>
      ListTile(
          dense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
          leading: Icon(icon, size: 21),
          title: Text(label,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (detail != null)
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 90),
                  child: Text(detail,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11))),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, size: 18)
          ]),
          onTap: onTap);
  void _sheet(BuildContext context, String title, List<Widget> children) =>
      showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (sheet) => SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(title,
                            style: Theme.of(sheet).textTheme.titleLarge),
                        const SizedBox(height: 18),
                        ...children
                      ]))));
  void _choose<T>(BuildContext context, String title, List<T> values,
          T selected, String Function(T) label, ValueChanged<T> change) =>
      _sheet(context, title, [
        for (final value in values)
          ListTile(
              title: Text(label(value)),
              trailing:
                  value == selected ? const Icon(Icons.check, size: 20) : null,
              onTap: () {
                change(value);
                Navigator.pop(context);
              })
      ]);
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../constants/language.dart';
import '../constants/platform_meta.dart';
import '../constants/tone.dart';
import 'splash_page.dart';

/// Native app chrome; the gallery's bezels and status bar are not painted here.
class PostPilotTitle extends StatelessWidget {
  const PostPilotTitle({super.key});
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        AppLogo(size: 30, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 9),
        Text('PostPilot',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontSize: 19, fontWeight: FontWeight.w800)),
      ]);
}

class ScreenHeading extends StatelessWidget {
  const ScreenHeading(this.title, this.subtitle, {super.key});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 6),
        Text(subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ]));
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.label, {super.key, this.trailing});
  final String label;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Row(children: [
        Expanded(
            child: Text(label, style: Theme.of(context).textTheme.titleSmall)),
        if (trailing != null) trailing!
      ]));
}

class PlatformMark extends StatelessWidget {
  const PlatformMark(this.platform, {super.key, this.size = 30});
  final PostPlatform platform;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .20),
      decoration: BoxDecoration(
          color: platform.color,
          borderRadius: BorderRadius.circular(size < 24 ? 4 : 7)),
      child: Image.asset('assets/platforms/${platform.key}.png',
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) =>
              Icon(platform.icon, size: size * .6, color: Colors.white)));
}

class PlatformTiles extends StatelessWidget {
  const PlatformTiles(
      {super.key, required this.selected, required this.onToggle});
  final Set<PostPlatform> selected;
  final ValueChanged<PostPlatform> onToggle;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final platform in PostPlatform.values)
        Expanded(
            child: Padding(
                padding: EdgeInsets.only(
                    right: platform == PostPlatform.facebook ? 0 : 6),
                child: Semantics(
                    button: true,
                    selected: selected.contains(platform),
                    label: platform.label,
                    child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onToggle(platform);
                        },
                        child: Container(
                            constraints: const BoxConstraints(minHeight: 80),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 2, vertical: 10),
                            decoration: BoxDecoration(
                                color: selected.contains(platform)
                                    ? s.primaryContainer
                                    : s.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: selected.contains(platform)
                                        ? s.primary
                                        : s.outlineVariant)),
                            child: ExcludeSemantics(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                  PlatformMark(platform, size: 30),
                                  const SizedBox(height: 8),
                                  Text(platform.label,
                                      maxLines: 1,
                                      style: TextStyle(
                                          fontFamily: 'Roboto',
                                          fontSize: 9,
                                          fontWeight:
                                              selected.contains(platform)
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                          color: s.onSurface))
                                ])))))))
    ]);
  }
}

class ChoicePills<T> extends StatelessWidget {
  const ChoicePills(
      {super.key,
      required this.values,
      required this.selected,
      required this.label,
      required this.onSelected});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final value in values)
        ChoiceChip(
            visualDensity: VisualDensity.compact,
            label: Text(label(value)),
            selected: value == selected,
            showCheckmark: false,
            selectedColor: s.primary,
            labelStyle: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: value == selected ? s.onPrimary : s.onSurface),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              onSelected(value);
            })
    ]);
  }
}

class CreationChoices extends StatelessWidget {
  const CreationChoices(
      {super.key,
      required this.platforms,
      required this.tone,
      required this.language,
      required this.onPlatform,
      required this.onTone,
      required this.onLanguage});
  final Set<PostPlatform> platforms;
  final Tone tone;
  final AppLanguage language;
  final ValueChanged<PostPlatform> onPlatform;
  final ValueChanged<Tone> onTone;
  final ValueChanged<AppLanguage> onLanguage;
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SectionLabel('Choose your platforms',
            trailing: TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(48, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                onPressed: () {
                  final all = platforms.length == PostPlatform.values.length;
                  for (final p in PostPlatform.values) {
                    if (all || !platforms.contains(p)) onPlatform(p);
                  }
                },
                child: Text(platforms.length == 5 ? 'Clear all' : 'Select all',
                    style:
                        const TextStyle(fontFamily: 'Roboto', fontSize: 12)))),
        PlatformTiles(selected: platforms, onToggle: onPlatform),
        const SectionLabel('Tone'),
        ChoicePills(
            values: Tone.values,
            selected: tone,
            label: (v) => v.label,
            onSelected: onTone),
        const SectionLabel('Language'),
        ChoicePills(
            values: AppLanguage.values,
            selected: language,
            label: (v) => v.name[0].toUpperCase() + v.name.substring(1),
            onSelected: onLanguage),
      ]);
}

class PrimaryAction extends StatelessWidget {
  const PrimaryAction(
      {super.key,
      required this.label,
      required this.onPressed,
      this.subtitle,
      this.busy = false,
      this.icon = Icons.auto_awesome_outlined});
  final String label;
  final String? subtitle;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      child: FilledButton(
          onPressed: busy ? null : onPressed,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (busy)
              const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              Icon(icon, size: 20),
            const SizedBox(width: 10),
            Flexible(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(label),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: const TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 11,
                            fontWeight: FontWeight.w500))
                ]))
          ])));
}

class InlineError extends StatelessWidget {
  const InlineError(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: s.errorContainer, borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message,
              style:
                  TextStyle(fontFamily: 'Roboto', color: s.onErrorContainer)),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Try again'))
        ]));
  }
}

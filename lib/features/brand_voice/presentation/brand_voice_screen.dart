import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exceptions.dart';
import '../../../core/utils/friendly_errors.dart';
import '../../../core/widgets/error_retry_view.dart';
import '../../../core/widgets/showcase_components.dart';
import '../../../core/widgets/app_shell.dart';
import '../../generate/data/voice_input_service.dart';
import '../../../core/constants/language.dart';
import '../../settings/presentation/settings_providers.dart';
import '../../../core/widgets/pulsing_placeholder.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/entities/brand_voice.dart';
import '../domain/usecases/manage_brand_voice_usecase.dart';
import 'brand_voice_providers.dart';

/// Paste 5–10 past posts → Gemini distills a style summary that is
/// injected into every generation.
class BrandVoiceScreen extends ConsumerStatefulWidget {
  const BrandVoiceScreen({super.key});

  @override
  ConsumerState<BrandVoiceScreen> createState() => _BrandVoiceScreenState();
}

class _BrandVoiceScreenState extends ConsumerState<BrandVoiceScreen> {
  bool _editing = false;
  BrandVoice? _existing;
  final _speech = VoiceInputService();
  Timer? _speechLimit;
  bool _recording = false;
  int _recordingSample = 0;
  void _edit([BrandVoice? voice]) {
    if (_recording || ref.read(brandVoiceControllerProvider).busy) return;
    setState(() {
      _editing = true;
      _existing = voice;
      _nameController.text = voice?.name ?? '';
      for (final c in _sampleControllers) {
        c.dispose();
      }
      _sampleControllers.clear();
      final samples = voice?.samplePosts ?? List.filled(5, '');
      for (final sample in samples) {
        _sampleControllers.add(TextEditingController(text: sample));
      }
    });
  }

  Future<void> _record() async {
    try {
      await _recordUnsafe();
    } catch (_) {
      if (!mounted) return;
      _speechLimit?.cancel();
      setState(() => _recording = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Microphone unavailable. Paste a writing sample instead.')));
    }
  }

  Future<void> _recordUnsafe() async {
    if (_recording) {
      await _speech.stop();
      _speechLimit?.cancel();
      if (mounted) setState(() => _recording = false);
      return;
    }
    if (!_editing) _edit();
    final index = _sampleControllers.indexWhere((c) => c.text.trim().isEmpty);
    _recordingSample = index < 0 ? 0 : index;
    final ok = await _speech.start(
        localeId:
            ref.read(settingsControllerProvider).defaultLanguage.speechLocale,
        onResult: (text, finalResult) {
          if (!mounted || _recordingSample >= _sampleControllers.length) return;
          _sampleControllers[_recordingSample].text = text;
          if (finalResult) {
            _speechLimit?.cancel();
            setState(() => _recording = false);
          }
        });
    if (!mounted) return;
    setState(() => _recording = ok);
    if (ok) {
      _speechLimit = Timer(const Duration(seconds: 60), () async {
        await _speech.stop();
        if (mounted) setState(() => _recording = false);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Microphone unavailable. Paste a writing sample instead.')));
    }
  }

  final _nameController = TextEditingController();
  final List<TextEditingController> _sampleControllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void dispose() {
    _speechLimit?.cancel();
    _speech.dispose();
    _nameController.dispose();
    for (final c in _sampleControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addSampleField() {
    setState(() => _sampleControllers.add(TextEditingController()));
  }

  Future<void> _save() async {
    final session = ref.read(currentSessionProvider);
    if (session == null) return;
    final controller = ref.read(brandVoiceControllerProvider.notifier);

    final ok = await controller.createOrUpdate(
      uid: session.uid,
      name: _nameController.text,
      samples: [
        for (final c in _sampleControllers) c.text,
      ],
      existing: _existing,
    );
    if (!mounted) return;
    if (ok) {
      ref.invalidate(activeBrandVoiceSummaryProvider);
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Brand voice saved — it now guides every generation'),
        ),
      );
    } else {
      final state = ref.read(brandVoiceControllerProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(friendlyMessage(
          state.error != null
              ? ValidationException(state.error!)
              : 'Could not save the voice.',
        ))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final list = ref.watch(brandVoiceListProvider);
    final brandState = ref.watch(brandVoiceControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Your brand voices')),
      bottomNavigationBar: const AppNavigationBar(selectedIndex: 0),
      body: list.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            PulsingPlaceholder(height: 120),
            SizedBox(height: 12),
            PulsingPlaceholder(height: 120),
          ],
        ),
        error: (e, _) => ErrorRetryView(message: friendlyMessage(e)),
        data: (voices) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            Text('Make every post sound like you.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SectionLabel('Create a brand voice'),
            Card(
                child: Column(children: [
              ListTile(
                  leading:
                      Icon(Icons.content_paste_outlined, color: scheme.primary),
                  title: const Text('Paste writing samples',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Add 5 to 10 posts you’ve written.',
                      style: TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: brandState.busy || _recording ? null : () => _edit()),
              const Divider(indent: 15, endIndent: 15),
              ListTile(
                  leading: Icon(
                      _recording ? Icons.stop_circle_outlined : Icons.mic_none,
                      color: scheme.primary),
                  title: Text(
                      _recording ? 'Stop recording' : 'Record your voice',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Speak for up to 60 seconds per sample.',
                      style: TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: brandState.busy ? null : _record),
            ])),
            const SectionLabel('Your voices'),
            if (voices.isEmpty)
              const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                      'No voices yet. Add writing samples to get started.')),
            for (final voice in voices)
              _VoiceCard(voice: voice, onEdit: () => _edit(voice)),
            if (!_editing)
              PrimaryAction(
                  label: 'Create new voice',
                  icon: Icons.add,
                  onPressed: () => _edit()),
            if (_editing) ...[
              SectionLabel(
                  _existing == null
                      ? 'New brand voice'
                      : 'Edit ${_existing!.name}',
                  trailing: TextButton(
                      onPressed: brandState.busy || _recording
                          ? null
                          : () => setState(() => _editing = false),
                      child: const Text('Cancel'))),
              Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                      'Add 5–10 samples of at least 20 characters each. Dictation fills one sample at a time.',
                      style: theme.textTheme.bodySmall)),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Voice name',
                  hintText: 'e.g. My LinkedIn voice',
                ),
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < _sampleControllers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _sampleControllers[i],
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: 'Sample post ${i + 1}',
                            alignLabelWithHint: true,
                          ),
                        ),
                      ),
                      if (_sampleControllers.length >
                          ManageBrandVoiceUseCase.minSamples)
                        IconButton(
                          tooltip: 'Remove',
                          onPressed: () {
                            setState(() {
                              _sampleControllers[i].dispose();
                              _sampleControllers.removeAt(i);
                            });
                          },
                          icon:
                              const Icon(Icons.remove_circle_outline, size: 20),
                        ),
                    ],
                  ),
                ),
              if (_sampleControllers.length <
                  ManageBrandVoiceUseCase.maxSamples)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _addSampleField,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add another sample'),
                  ),
                ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: brandState.busy || _recording ? null : _save,
                icon: brandState.busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.graphic_eq),
                label: Text(brandState.busy
                    ? 'Analyzing your style…'
                    : voices.isEmpty
                        ? 'Create brand voice'
                        : 'Re-analyze & save'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VoiceCard extends ConsumerWidget {
  const _VoiceCard({required this.voice, required this.onEdit});
  final VoidCallback onEdit;

  final BrandVoice voice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final controller = ref.read(brandVoiceControllerProvider.notifier);
    final session = ref.watch(currentSessionProvider);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.graphic_eq,
                  size: 20,
                  color: voice.isActive ? scheme.primary : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    voice.name,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Switch(
                  value: voice.isActive,
                  onChanged: (v) {
                    if (session != null) {
                      controller.setActive(session.uid, voice.id, v).then((_) =>
                          ref.invalidate(activeBrandVoiceSummaryProvider));
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              voice.styleSummary,
              style: theme.textTheme.bodySmall
                  ?.copyWith(height: 1.45, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: Text(
                  '${voice.samplePosts.length} samples · '
                  '${voice.styleSummary.split(' ').length} words',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                )),
                TextButton(onPressed: onEdit, child: const Text('Edit')),
                TextButton(
                  onPressed: () async {
                    if (session == null) return;
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: Text('Delete "${voice.name}"?'),
                        content: const Text(
                          'The voice and its style summary will be removed.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  Theme.of(dialogContext).colorScheme.error,
                            ),
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) {
                      controller.delete(session.uid, voice.id);
                    }
                  },
                  child: const Text('Delete'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/constants/language.dart';
import '../../../core/widgets/showcase_components.dart';
import 'generate_controller.dart';
import '../data/voice_input_service.dart';
import 'generate_providers.dart';
import 'widgets/creation_status.dart';

class GenerateScreen extends ConsumerStatefulWidget {
  const GenerateScreen({super.key});
  @override
  ConsumerState<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends ConsumerState<GenerateScreen> {
  final _input = TextEditingController();
  String _beforeSpeech = '';
  late final VoiceInputService _speech;
  @override
  void initState() {
    super.initState();
    _speech = ref.read(voiceInputServiceProvider);
    _input.text = ref.read(generateControllerProvider).idea;
  }

  @override
  void dispose() {
    _input.dispose();
    _speech.dispose();
    super.dispose();
  }

  Future<void> _mic() async {
    final service = ref.read(voiceInputServiceProvider);
    final controller = ref.read(generateControllerProvider.notifier);
    if (service.isListening) {
      await service.stop();
      controller.setListening(false);
      return;
    }
    _beforeSpeech = _input.text;
    try {
      final ok = await service.start(
          localeId: ref.read(generateControllerProvider).language.speechLocale,
          onResult: (text, finalResult) {
            if (!mounted) return;
            final next = [_beforeSpeech.trim(), text.trim()]
                .where((s) => s.isNotEmpty)
                .join(' ');
            controller
                .setIdea(next.length > 500 ? next.substring(0, 500) : next);
            if (finalResult) controller.setListening(false);
          });
      if (!mounted) return;
      controller.setListening(ok);
      if (!ok) {
        _message('Voice input unavailable. Check microphone permissions.');
      }
    } catch (_) {
      if (mounted) {
        controller.setListening(false);
        _message('Could not start voice input. You can still type your idea.');
      }
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(generateControllerProvider);
    final controller = ref.read(generateControllerProvider.notifier);
    final s = Theme.of(context).colorScheme;
    ref.listen<GenerateState>(generateControllerProvider, (previous, next) {
      if (_input.text != next.idea) {
        _input.value = TextEditingValue(
            text: next.idea,
            selection: TextSelection.collapsed(offset: next.idea.length));
      }
      if (next.result != null && previous?.result?.id != next.result!.id) {
        ref.invalidate(usageInfoProvider);
        context.push(Routes.result(next.result!.id), extra: next.result);
      }
    });
    return Scaffold(
      appBar:
          AppBar(title: const PostPilotTitle(), actions: const [UsageBadge()]),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const ScreenHeading('What are we\ncreating today?',
                'One idea. Five platforms. Endless possibilities.'),
            Container(
                decoration: BoxDecoration(
                    color: s.surfaceContainerLow,
                    border: Border.all(color: s.outlineVariant),
                    borderRadius: BorderRadius.circular(10)),
                child: Column(children: [
                  TextField(
                      controller: _input,
                      style: const TextStyle(fontSize: 14, height: 1.4),
                      minLines: 3,
                      maxLines: 7,
                      maxLength: state.mode == InputMode.idea ? 500 : null,
                      keyboardType: state.mode == InputMode.link
                          ? TextInputType.url
                          : TextInputType.multiline,
                      onChanged: controller.setIdea,
                      decoration: InputDecoration(
                          hintText: state.mode == InputMode.link
                              ? 'Paste a blog or article URL…'
                              : 'Describe your idea, paste a link or start writing…',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          counterText: '',
                          fillColor: Colors.transparent)),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 13, 4),
                      child: Row(children: [
                        IconButton(
                            tooltip: state.listening
                                ? 'Stop recording'
                                : 'Record your idea',
                            onPressed: state.generating ? null : _mic,
                            icon: Icon(
                                state.listening
                                    ? Icons.stop_circle_outlined
                                    : Icons.mic_none_rounded,
                                size: 22,
                                color: state.listening
                                    ? s.error
                                    : s.onSurfaceVariant)),
                        IconButton(
                            tooltip: state.mode == InputMode.link
                                ? 'Use idea input'
                                : 'Extract an article link',
                            onPressed: state.generating
                                ? null
                                : () => controller.setMode(
                                    state.mode == InputMode.link
                                        ? InputMode.idea
                                        : InputMode.link),
                            icon: Icon(Icons.link,
                                color: state.mode == InputMode.link
                                    ? s.primary
                                    : s.onSurfaceVariant,
                                size: 22)),
                        IconButton(
                            tooltip: 'Paste',
                            onPressed: () async {
                              final data =
                                  await Clipboard.getData(Clipboard.kTextPlain);
                              if (mounted && data?.text != null) {
                                controller.setIdea(data!.text!);
                              }
                            },
                            icon: const Icon(Icons.content_paste_outlined,
                                size: 19)),
                        const Spacer(),
                        Text(
                            state.mode == InputMode.link
                                ? 'Article link'
                                : '${state.idea.length}/500',
                            style: Theme.of(context).textTheme.labelSmall),
                      ])),
                ])),
            if (state.listening)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Listening… tap stop when you’re done.',
                      style: TextStyle(color: s.primary, fontSize: 12))),
            CreationChoices(
                platforms: state.platforms,
                tone: state.tone,
                language: state.language,
                onPlatform: controller.togglePlatform,
                onTone: controller.setTone,
                onLanguage: controller.setLanguage),
            const SizedBox(height: 17),
            const BrandVoiceCard(),
            const SizedBox(height: 16),
            PrimaryAction(
                label: state.extracting
                    ? 'Reading that link…'
                    : state.generating
                        ? 'Writing your posts…'
                        : 'Generate posts',
                subtitle: '${state.platforms.length} platforms selected',
                busy: state.generating || state.extracting,
                onPressed: state.canGenerate
                    ? () {
                        HapticFeedback.lightImpact();
                        controller.generate();
                      }
                    : null),
            if (state.errorMessage != null)
              InlineError(state.errorMessage!, onRetry: () {
                controller.dismissError();
                controller.retry();
              }),
          ]),
    );
  }
}

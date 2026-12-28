/// Content tones selectable in the generate flow.
enum Tone { professional, witty, storytelling, casual }

extension ToneX on Tone {
  String get label => switch (this) {
        Tone.professional => 'Professional',
        Tone.witty => 'Witty',
        Tone.storytelling => 'Storytelling',
        Tone.casual => 'Casual',
      };

  String get promptDirective => switch (this) {
        Tone.professional =>
          'Professional and credible. Crisp sentences, concrete specifics, '
              'no slang, minimal emoji.',
        Tone.witty =>
          'Witty and punchy. Clever one-liners, playful comparisons, light '
              'sarcasm is welcome; never offensive.',
        Tone.storytelling =>
          'Storytelling. Open with a mini-scene or personal moment, build '
              'tension, end with a relatable lesson.',
        Tone.casual =>
          'Casual and friendly. Contractions, everyday words, like chatting '
              'with a friend over chai.',
      };

  static Tone fromName(String? name) => Tone.values.firstWhere(
        (t) => t.name == name,
        orElse: () => Tone.casual,
      );
}

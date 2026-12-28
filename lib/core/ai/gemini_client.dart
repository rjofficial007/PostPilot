import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../config/remote_config_repository.dart';
import '../error/app_exceptions.dart';
import 'backoff_executor.dart';

/// Thin, swappable wrapper around the Gemini Developer API backend
/// (Firebase AI Logic). Responsibilities:
///  - model name from Remote Config (never hardcoded),
///  - JSON mode via responseMimeType + responseSchema,
///  - exponential backoff on transient failures,
///  - thinking disabled for latency on the free Spark plan.
class GeminiClient {
  GeminiClient(this._config);

  final RemoteConfigRepository _config;

  /// Live model name — tunable from the Remote Config console.
  String get modelName => _config.getString(
        RemoteConfigKeys.geminiModelName,
        fallback: RemoteConfigDefaults.geminiModelName,
      );

  int get _maxAttempts {
    final v = _config.getInt(
      RemoteConfigKeys.aiMaxRetries,
      fallback: RemoteConfigDefaults.aiMaxRetries,
    );
    return v.clamp(1, 6);
  }

  /// Runs a JSON-mode Gemini call with retries and returns the raw model
  /// text (callers parse against their schema).
  Future<String> generateJsonText({
    required String systemPrompt,
    required String userPrompt,
    Schema? responseSchema,
    double temperature = 0.85,
    int maxOutputTokens = 8192,
  }) async {
    final executor = BackoffExecutor(maxAttempts: _maxAttempts);
    return executor.run(() async {
      final model = FirebaseAI.googleAI(useLimitedUseAppCheckTokens: !kDebugMode)
          .generativeModel(
        model: modelName,
        systemInstruction: Content.system(systemPrompt),
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: responseSchema,
          temperature: temperature,
          maxOutputTokens: maxOutputTokens,
        ),
      );

      final response = await model.generateContent([
        Content.text(userPrompt),
      ]);

      final text = response.text;
      if (text == null || text.trim().isEmpty) {
        throw const AiEmptyResponse();
      }
      return text;
    });
  }

  /// Convenience: JSON-decode the model text, stripping stray markdown
  /// fences if the model adds them despite the contract.
  Future<Object?> generateJson({
    required String systemPrompt,
    required String userPrompt,
    Schema? responseSchema,
    double temperature = 0.85,
    int maxOutputTokens = 8192,
  }) async {
    final text = await generateJsonText(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      responseSchema: responseSchema,
      temperature: temperature,
      maxOutputTokens: maxOutputTokens,
    );
    return _decode(text);
  }

  static Object? _decode(String text) {
    final trimmed = text.trim();
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      final unfenced = _stripFences(trimmed);
      try {
        return jsonDecode(unfenced);
      } on FormatException catch (e) {
        throw ParseException('Model returned invalid JSON', e);
      }
    }
  }

  static String _stripFences(String text) {
    final fence = RegExp(r'^```(?:json)?\s*|\s*```$', multiLine: true);
    return text.replaceAll(fence, '').trim();
  }
}

/// Internal sentinel — retried by the backoff executor (empty responses are
/// usually transient).
class AiEmptyResponse implements Exception {
  const AiEmptyResponse();

  @override
  String toString() => 'Empty AI response (transient)';
}

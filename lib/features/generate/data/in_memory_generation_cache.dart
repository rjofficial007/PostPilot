import 'dart:convert';
import 'package:crypto/crypto.dart';

import '../../../core/config/remote_config_repository.dart';
import '../../../core/constants/app_constants.dart';
import '../domain/entities/generation.dart';
import '../domain/repositories/generation_cache.dart';
import '../domain/repositories/content_generator.dart';

/// In-memory LRU cache for identical generation requests. Key = hash of
/// (request + brand voice + prompt version + model name). TTL from Remote
/// Config (`ai_cache_ttl_minutes`).
class InMemoryGenerationCache implements GenerationCache {
  InMemoryGenerationCache(this._config, {this.maxEntries = 24});

  final RemoteConfigRepository _config;
  final int maxEntries;

  final Map<String, _CacheEntry> _entries = {};

  Duration get _ttl => Duration(
        minutes: _config.getInt(
          RemoteConfigKeys.aiCacheTtlMinutes,
          fallback: RemoteConfigDefaults.aiCacheTtlMinutes,
        ),
      );

  @override
  String keyFor(GenerationJob job) {
    final canonical = jsonEncode({
      'promptVersion': kPromptVersion,
      'model': _config.getString(
        RemoteConfigKeys.geminiModelName,
        fallback: RemoteConfigDefaults.geminiModelName,
      ),
      'request': job.request.toJson(),
      'brandVoice': job.brandVoiceSummary ?? '',
    });
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  @override
  Future<GenerationResult?> get(String key) async {
    final entry = _entries.remove(key);
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) return null;
    // Reinsert to refresh LRU order.
    _entries[key] = entry;
    return entry.result;
  }

  @override
  Future<void> put(String key, GenerationResult result) async {
    _entries.remove(key);
    _entries[key] = _CacheEntry(
      result: result,
      expiresAt: DateTime.now().add(_ttl),
    );
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

class _CacheEntry {
  const _CacheEntry({required this.result, required this.expiresAt});

  final GenerationResult result;
  final DateTime expiresAt;
}

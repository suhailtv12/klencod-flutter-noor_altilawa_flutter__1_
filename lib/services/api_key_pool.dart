import 'dart:math';
import '../core/constants/app_constants.dart';
import '../models/api_provider_config.dart';
import 'storage_service.dart';

/// Manages a pool of multiple API keys with round-robin rotation,
/// automatic cooldown on errors (401/403/429/5xx), and instant failover.
class ApiKeyPool {
  final StorageService _storage;
  final List<ApiKeyEntry> _keys = [];
  int _cursor = 0;

  ApiKeyPool(this._storage) {
    _load();
  }

  List<ApiKeyEntry> get keys => List.unmodifiable(_keys);
  int get activeKeyCount => _keys.where((k) => k.isAvailable).length;

  void _load() {
    final saved = _storage.getJsonList(AppConstants.prefApiKeys);
    if (saved != null && saved.isNotEmpty) {
      for (final raw in saved) {
        if (raw is Map) {
          _keys.add(ApiKeyEntry.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }

    // Seed keys passed via --dart-define=QURAN_API_KEYS=key1,key2
    if (AppConstants.envApiKeys.trim().isNotEmpty) {
      final parts = AppConstants.envApiKeys.split(',');
      var idx = 1;
      for (final part in parts) {
        final v = part.trim();
        if (v.isEmpty) continue;
        if (!_keys.any((k) => k.value == v)) {
          _keys.add(
            ApiKeyEntry(
              id: 'env_$idx',
              label: 'مفتاح مدمج #$idx',
              value: v,
              headerName: 'Authorization',
              isBearer: true,
            ),
          );
        }
        idx++;
      }
    }
  }

  Future<void> _persist() async {
    await _storage.setJsonList(
      AppConstants.prefApiKeys,
      _keys.map((e) => e.toJson()).toList(),
    );
  }

  /// Picks the next healthy API key using round-robin rotation.
  ApiKeyEntry? nextAvailableKey() {
    if (_keys.isEmpty) return null;
    for (var i = 0; i < _keys.length; i++) {
      final idx = (_cursor + i) % _keys.length;
      final candidate = _keys[idx];
      if (candidate.isAvailable) {
        _cursor = (idx + 1) % _keys.length;
        return candidate;
      }
    }
    return null;
  }

  /// Builds HTTP headers for a given key entry.
  Map<String, String> buildHeaders(ApiKeyEntry? key) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'User-Agent': 'NoorAlTilawa/${AppConstants.appVersion}',
    };
    if (key != null && key.value.trim().isNotEmpty) {
      final header = key.headerName.trim().isEmpty ? 'Authorization' : key.headerName.trim();
      headers[header] = key.isBearer ? 'Bearer ${key.value.trim()}' : key.value.trim();
    }
    return headers;
  }

  void reportSuccess(String keyId) {
    final idx = _keys.indexWhere((k) => k.id == keyId);
    if (idx == -1) return;
    final current = _keys[idx];
    _keys[idx] = current.copyWith(
      successCount: current.successCount + 1,
      clearCooldown: true,
    );
    _persist();
  }

  void reportFailure(String keyId, {int? statusCode, String? error}) {
    final idx = _keys.indexWhere((k) => k.id == keyId);
    if (idx == -1) return;
    final current = _keys[idx];
    final shouldCooldown = statusCode == 401 ||
        statusCode == 403 ||
        statusCode == 429 ||
        (statusCode != null && statusCode >= 500) ||
        current.failureCount >= 2;
    _keys[idx] = current.copyWith(
      failureCount: current.failureCount + 1,
      lastError: error ?? (statusCode != null ? 'HTTP $statusCode' : 'خطأ في الاتصال'),
      cooldownUntil: shouldCooldown
          ? DateTime.now().add(AppConstants.keyCooldownDuration)
          : current.cooldownUntil,
    );
    _persist();
  }

  Future<void> addKey({
    required String label,
    required String value,
    String headerName = 'Authorization',
    bool isBearer = true,
  }) async {
    final id = 'key_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}';
    _keys.add(
      ApiKeyEntry(
        id: id,
        label: label.trim().isEmpty ? 'مفتاح #${_keys.length + 1}' : label.trim(),
        value: value.trim(),
        headerName: headerName.trim().isEmpty ? 'Authorization' : headerName.trim(),
        isBearer: isBearer,
      ),
    );
    await _persist();
  }

  Future<void> toggleKey(String keyId, bool enabled) async {
    final idx = _keys.indexWhere((k) => k.id == keyId);
    if (idx == -1) return;
    _keys[idx] = _keys[idx].copyWith(enabled: enabled, clearCooldown: enabled);
    await _persist();
  }

  Future<void> resetKeyCooldown(String keyId) async {
    final idx = _keys.indexWhere((k) => k.id == keyId);
    if (idx == -1) return;
    _keys[idx] = _keys[idx].copyWith(clearCooldown: true, failureCount: 0);
    await _persist();
  }

  Future<void> deleteKey(String keyId) async {
    _keys.removeWhere((k) => k.id == keyId);
    if (_cursor >= _keys.length) _cursor = 0;
    await _persist();
  }
}

import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/constants/app_constants.dart';
import '../models/history_entry.dart';
import '../models/radio_station.dart';
import '../models/reciter.dart';
import '../models/surah.dart';
import 'api_failover_service.dart';
import 'storage_service.dart';

/// Unified Quran data repository backed by:
/// 1) Live multi-provider APIs (MP3Quran v3, Quran.com v4, AlQuran.Cloud)
/// 2) Local cached responses in SharedPreferences
/// 3) Bundled offline JSON assets so the app always launches cleanly
class QuranRepository {
  final ApiFailoverService _api;
  final StorageService _storage;

  final Map<int, List<String>> _fallbackMirrorsByReciterId = {};
  final Map<int, int> _quranComIdsByReciterId = {};

  QuranRepository({
    required this._api,
    required this._storage,
  });

  Future<List<Surah>> loadSurahs() async {
    try {
      final raw = await rootBundle.loadString(AppConstants.surahsAsset);
      final list = jsonDecode(raw) as List;
      return list.map((e) => Surah.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Reciter>> loadFallbackReciters() async {
    try {
      final raw = await rootBundle.loadString(AppConstants.fallbackRecitersAsset);
      final list = jsonDecode(raw) as List;
      final reciters = list
          .map((e) => Reciter.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _indexFallbackMirrors(reciters);
      return reciters;
    } catch (_) {
      return [];
    }
  }

  void _indexFallbackMirrors(List<Reciter> reciters) {
    for (final r in reciters) {
      if (r.quranComRecitationId != null) {
        _quranComIdsByReciterId[r.id] = r.quranComRecitationId!;
      }
      final def = r.defaultMoshaf;
      if (def != null && def.backupServers.isNotEmpty) {
        _fallbackMirrorsByReciterId[r.id] = def.backupServers;
      }
    }
  }

  Reciter _enrichReciterWithMirrors(Reciter reciter) {
    final qcId = reciter.quranComRecitationId ?? _quranComIdsByReciterId[reciter.id];
    final backup = _fallbackMirrorsByReciterId[reciter.id];
    if (qcId == null && (backup == null || backup.isEmpty)) return reciter;

    final updatedMoshafs = reciter.moshaf.map((m) {
      final isHafsMurattal =
          m.name.contains('مرتل') && m.name.contains('حفص') && !m.name.contains('المعلم');
      if (isHafsMurattal && backup != null && backup.isNotEmpty) {
        final merged = <String>{...m.backupServers, ...backup}.toList();
        return Moshaf(
          id: m.id,
          name: m.name,
          server: m.server,
          backupServers: merged,
          surahTotal: m.surahTotal,
          availableSurahs: m.availableSurahs,
        );
      }
      return m;
    }).toList();

    return reciter.copyWith(
      quranComRecitationId: qcId,
      moshaf: updatedMoshafs,
    );
  }

  Future<List<Reciter>> loadCachedReciters() async {
    final cached = _storage.getJsonList(AppConstants.prefCachedReciters);
    if (cached != null && cached.isNotEmpty) {
      return cached
          .whereType<Map>()
          .map((e) => _enrichReciterWithMirrors(
              Reciter.fromJson(Map<String, dynamic>.from(e))))
          .toList();
    }
    return loadFallbackReciters();
  }

  Future<List<Reciter>> fetchRecitersLive({bool forceRefresh = false}) async {
    // Always load bundled fallback mirror index first
    final fallback = await loadFallbackReciters();

    final customBase = _api.customBaseUrl.trim();
    final candidates = <({String url, String providerId, bool useApiKey})>[
      if (customBase.isNotEmpty)
        (
          url: '${customBase.endsWith('/') ? customBase : '$customBase/'}reciters?language=ar',
          providerId: 'custom',
          useApiKey: true,
        ),
      (
        url: '${AppConstants.mp3QuranBaseUrl}/reciters?language=ar',
        providerId: 'mp3quran',
        useApiKey: _api.keyPool.activeKeyCount > 0,
      ),
    ];

    try {
      final data = await _api.getJsonWithFallback(candidates);
      if (data is Map && data['reciters'] is List) {
        final rawList = data['reciters'] as List;
        final reciters = rawList
            .whereType<Map>()
            .map((e) => _enrichReciterWithMirrors(
                Reciter.fromJson(Map<String, dynamic>.from(e))))
            .where((r) => r.moshaf.isNotEmpty)
            .toList();

        if (reciters.isNotEmpty) {
          // Put popular curated reciters first for better UX
          final popularOrder = _quranComIdsByReciterId.keys.toList();
          const featuredOrder = [
            123, 51, 112, 118, 102, 54, 31, 30, 5, 92, 86, 81, 4, 89, 107, 62, 1, 178
          ];
          reciters.sort((a, b) {
            final ia = featuredOrder.indexOf(a.id);
            final ib = featuredOrder.indexOf(b.id);
            if (ia != -1 && ib != -1) return ia.compareTo(ib);
            if (ia != -1) return -1;
            if (ib != -1) return 1;
            final pa = popularOrder.contains(a.id) ? 0 : 1;
            final pb = popularOrder.contains(b.id) ? 0 : 1;
            if (pa != pb) return pa.compareTo(pb);
            return a.name.compareTo(b.name);
          });

          // Cache compact version
          await _storage.setJsonList(
            AppConstants.prefCachedReciters,
            reciters.take(120).map((r) => r.toJson()).toList(),
          );
          return reciters;
        }
      }
    } catch (_) {
      // Gracefully fall back below
    }

    final cached = await loadCachedReciters();
    return cached.isNotEmpty ? cached : fallback;
  }

  /// Dynamically queries Quran.com API v4 for an alternate audio URL if mirrors fail.
  Future<String?> fetchQuranComChapterAudioUrl(int quranComRecitationId, int surahId) async {
    try {
      final data = await _api.getJson(
        '${AppConstants.quranComBaseUrl}/chapter_recitations/$quranComRecitationId/$surahId',
        providerId: 'quran_com',
        useApiKey: false,
        maxRetries: 1,
      );
      if (data is Map && data['audio_file'] is Map) {
        final url = (data['audio_file'] as Map)['audio_url']?.toString();
        if (url != null && url.startsWith('http')) return url;
      }
    } catch (_) {}
    return null;
  }

  /// Loads live Quran radio stations with bundled fallback.
  Future<List<RadioStation>> loadRadios() async {
    final cached = _storage.getJsonList(AppConstants.prefCachedRadios);
    List<RadioStation> fallback = [];
    try {
      final raw = await rootBundle.loadString(AppConstants.radiosAsset);
      fallback = (jsonDecode(raw) as List)
          .map((e) => RadioStation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}

    try {
      final data = await _api.getJson(
        '${AppConstants.mp3QuranBaseUrl}/radios?language=ar',
        providerId: 'mp3quran',
        maxRetries: 1,
      );
      if (data is Map && data['radios'] is List) {
        final list = (data['radios'] as List)
            .whereType<Map>()
            .map((e) => RadioStation.fromJson(Map<String, dynamic>.from(e)))
            .where((r) => r.url.startsWith('http'))
            .toList();
        if (list.isNotEmpty) {
          await _storage.setJsonList(
            AppConstants.prefCachedRadios,
            list.take(60).map((r) => r.toJson()).toList(),
          );
          return list;
        }
      }
    } catch (_) {}

    if (cached != null && cached.isNotEmpty) {
      return cached
          .whereType<Map>()
          .map((e) => RadioStation.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return fallback;
  }

  /// Fetches read-along Arabic Ayat for a Surah from AlQuran.Cloud (cached locally).
  Future<List<AyahTextItem>> fetchSurahText(int surahId) async {
    final cacheKey = '${AppConstants.prefCachedSurahTextPrefix}$surahId';
    final cached = _storage.getJsonList(cacheKey);
    if (cached != null && cached.isNotEmpty) {
      return cached
          .whereType<Map>()
          .map((e) => AyahTextItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final data = await _api.getJson(
      '${AppConstants.alQuranCloudBaseUrl}/surah/$surahId/quran-uthmani',
      providerId: 'alquran_cloud',
      maxRetries: 2,
    );

    if (data is Map && data['data'] is Map && (data['data'] as Map)['ayahs'] is List) {
      final list = ((data['data'] as Map)['ayahs'] as List)
          .whereType<Map>()
          .map((e) => AyahTextItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (list.isNotEmpty) {
        await _storage.setJsonList(
          cacheKey,
          list.map((e) => e.toJson()).toList(),
        );
      }
      return list;
    }
    return [];
  }

  /// Builds the full ordered audio URL candidate list (primary + mirrors + Quran.com).
  Future<List<String>> resolveAudioCandidates({
    required Reciter reciter,
    required Moshaf moshaf,
    required int surahId,
    bool includeRemoteLookup = true,
  }) async {
    final urls = moshaf.buildAudioUrls(surahId);
    if (includeRemoteLookup && reciter.quranComRecitationId != null) {
      final isHafsMurattal = moshaf.name.contains('مرتل') && moshaf.name.contains('حفص');
      if (isHafsMurattal) {
        final qcUrl = await fetchQuranComChapterAudioUrl(
          reciter.quranComRecitationId!,
          surahId,
        );
        if (qcUrl != null && !urls.contains(qcUrl)) {
          urls.add(qcUrl);
        }
      }
    }
    return urls;
  }
}

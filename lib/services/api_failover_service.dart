import 'package:dio/dio.dart';
import '../core/constants/app_constants.dart';
import '../models/api_provider_config.dart';
import 'api_key_pool.dart';
import 'storage_service.dart';

/// Multi-provider HTTP client with automatic API-key rotation, retries,
/// exponential backoff, and live health diagnostics.
class ApiFailoverService {
  final Dio _dio;
  final ApiKeyPool keyPool;
  final StorageService _storage;

  final List<ApiProviderHealth> _providers = [];
  String customBaseUrl = '';

  ApiFailoverService({
    required this.keyPool,
    required this._storage,
    Dio? dio,
  })  :
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: AppConstants.connectTimeout,
                receiveTimeout: AppConstants.receiveTimeout,
                validateStatus: (status) => status != null && status >= 200 && status < 300,
              ),
            ) {
    customBaseUrl = _storage.getString(AppConstants.prefCustomEndpoint) ??
        AppConstants.envCustomBaseUrl;
    _initProviders();
  }

  List<ApiProviderHealth> get providers => List.unmodifiable(_providers);
  Dio get rawDio => _dio;

  void _initProviders() {
    _providers.clear();
    _providers.addAll([
      const ApiProviderHealth(
        id: 'mp3quran',
        name: 'MP3Quran API v3',
        baseUrl: AppConstants.mp3QuranBaseUrl,
        description: 'المزود الرئيسي لأكثر من 240 قارئاً بجميع الروايات والإذاعات المباشرة.',
      ),
      const ApiProviderHealth(
        id: 'quran_com',
        name: 'Quran.com API v4',
        baseUrl: AppConstants.quranComBaseUrl,
        description: 'مزود احتياطي موثوق للروابط الصوتية عالية الجودة وبيانات السور.',
      ),
      const ApiProviderHealth(
        id: 'alquran_cloud',
        name: 'AlQuran.Cloud API',
        baseUrl: AppConstants.alQuranCloudBaseUrl,
        description: 'مزود لنص الآيات القرآنية وبيانات السور والنسخ الصوتية الإضافية.',
      ),
    ]);
    if (customBaseUrl.trim().isNotEmpty) {
      _providers.insert(
        0,
        ApiProviderHealth(
          id: 'custom',
          name: 'خادم مخصص (Custom API)',
          baseUrl: customBaseUrl.trim(),
          description: 'بوابة API مخصصة تستخدم مفاتيح API المتعددة المضافة بالتناوب.',
        ),
      );
    }
  }

  Future<void> setCustomBaseUrl(String url) async {
    customBaseUrl = url.trim();
    await _storage.setString(AppConstants.prefCustomEndpoint, customBaseUrl);
    _initProviders();
  }

  /// Performs a GET request with automatic API-key rotation and retry backoff.
  Future<dynamic> getJson(
    String url, {
    String? providerId,
    bool useApiKey = false,
    int maxRetries = AppConstants.maxRetriesPerProvider,
  }) async {
    Object? lastError;
    final maxAttempts = maxRetries + (useApiKey && keyPool.activeKeyCount > 1 ? 1 : 0);

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final apiKey = useApiKey ? keyPool.nextAvailableKey() : null;
      final sw = Stopwatch()..start();
      try {
        final response = await _dio.get<dynamic>(
          url,
          options: Options(headers: keyPool.buildHeaders(apiKey)),
        );
        sw.stop();
        if (apiKey != null) keyPool.reportSuccess(apiKey.id);
        if (providerId != null) {
          _updateProviderHealth(
            providerId,
            status: sw.elapsedMilliseconds > 2500
                ? ProviderHealthStatus.degraded
                : ProviderHealthStatus.healthy,
            latencyMs: sw.elapsedMilliseconds,
            statusCode: response.statusCode,
            message: 'متصل ويعمل بكفاءة',
          );
        }
        return response.data;
      } on DioException catch (e) {
        sw.stop();
        lastError = e;
        final code = e.response?.statusCode;
        if (apiKey != null) {
          keyPool.reportFailure(apiKey.id, statusCode: code, error: e.message);
        }
        if (providerId != null) {
          _updateProviderHealth(
            providerId,
            status: attempt + 1 < maxAttempts
                ? ProviderHealthStatus.degraded
                : ProviderHealthStatus.down,
            latencyMs: sw.elapsedMilliseconds,
            statusCode: code,
            message: code != null ? 'خطأ HTTP $code' : 'تعذر الوصول للخادم',
          );
        }
        // Exponential backoff before retrying with next key / attempt
        if (attempt + 1 < maxAttempts) {
          await Future<void>.delayed(Duration(milliseconds: 350 * (attempt + 1)));
        }
      } catch (e) {
        lastError = e;
        if (apiKey != null) {
          keyPool.reportFailure(apiKey.id, error: e.toString());
        }
      }
    }
    throw lastError ?? Exception('فشل الاتصال بجميع المحاولات');
  }

  /// Tries multiple URLs in order and returns the first successful JSON response.
  Future<dynamic> getJsonWithFallback(
    List<({String url, String providerId, bool useApiKey})> candidates,
  ) async {
    Object? lastError;
    for (final c in candidates) {
      try {
        return await getJson(
          c.url,
          providerId: c.providerId,
          useApiKey: c.useApiKey,
          maxRetries: 1,
        );
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? Exception('تعذر الوصول إلى أي مزود بيانات');
  }

  void _updateProviderHealth(
    String providerId, {
    required ProviderHealthStatus status,
    int? latencyMs,
    int? statusCode,
    String? message,
  }) {
    final idx = _providers.indexWhere((p) => p.id == providerId);
    if (idx == -1) return;
    _providers[idx] = _providers[idx].copyWith(
      status: status,
      latencyMs: latencyMs,
      statusCode: statusCode,
      message: message,
      lastChecked: DateTime.now(),
    );
  }

  /// Checks every configured API provider and records live status & latency.
  Future<List<ApiProviderHealth>> checkAllProviders() async {
    final checks = <Future<void>>[];
    for (final p in _providers) {
      String probeUrl;
      bool useKey = false;
      switch (p.id) {
        case 'mp3quran':
          probeUrl = '${AppConstants.mp3QuranBaseUrl}/suwar?language=ar';
          break;
        case 'quran_com':
          probeUrl = '${AppConstants.quranComBaseUrl}/chapters?language=ar';
          break;
        case 'alquran_cloud':
          probeUrl = '${AppConstants.alQuranCloudBaseUrl}/surah/1';
          break;
        default:
          probeUrl = p.baseUrl;
          useKey = true;
      }
      checks.add(() async {
        try {
          await getJson(
            probeUrl,
            providerId: p.id,
            useApiKey: useKey,
            maxRetries: 1,
          );
        } catch (_) {
          // Health status already updated inside getJson
        }
      }());
    }
    await Future.wait(checks);
    return providers;
  }
}

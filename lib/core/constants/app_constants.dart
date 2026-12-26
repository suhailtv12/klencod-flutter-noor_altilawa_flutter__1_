class AppConstants {
  AppConstants._();

  static const String appName = 'نور التلاوة';
  static const String appTagline = 'القرآن الكريم صوتياً بجودة عالية';
  static const String appVersion = '1.0.0';

  // Primary & backup API endpoints (verified live)
  static const String mp3QuranBaseUrl = 'https://mp3quran.net/api/v3';
  static const String quranComBaseUrl = 'https://api.quran.com/api/v4';
  static const String alQuranCloudBaseUrl = 'https://api.alquran.cloud/v1';

  // Optional build-time API keys via --dart-define
  // Example: flutter build apk --dart-define=QURAN_API_KEYS=key1,key2
  static const String envApiKeys = String.fromEnvironment('QURAN_API_KEYS');
  static const String envCustomBaseUrl = String.fromEnvironment('CUSTOM_QURAN_API_URL');

  // Timeouts & failover config
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration keyCooldownDuration = Duration(minutes: 2);
  static const int maxRetriesPerProvider = 2;
  static const int maxConcurrentDownloads = 2;

  // Bundled offline asset paths
  static const String surahsAsset = 'assets/data/surahs.json';
  static const String fallbackRecitersAsset = 'assets/data/fallback_reciters.json';
  static const String radiosAsset = 'assets/data/radios.json';

  // SharedPreferences keys
  static const String prefThemeMode = 'theme_mode';
  static const String prefSelectedReciterId = 'selected_reciter_id';
  static const String prefSelectedMoshafId = 'selected_moshaf_id';
  static const String prefFavoriteSurahs = 'favorite_surahs';
  static const String prefFavoriteReciters = 'favorite_reciters';
  static const String prefDownloads = 'downloads_map';
  static const String prefBookmarks = 'bookmarks_list';
  static const String prefPlaylists = 'playlists_list';
  static const String prefHistory = 'listening_history';
  static const String prefTotalSeconds = 'total_listening_seconds';
  static const String prefLastPlayback = 'last_playback_state';
  static const String prefApiKeys = 'api_keys_pool';
  static const String prefCustomEndpoint = 'custom_api_endpoint';
  static const String prefOfflineOnly = 'offline_only_mode';
  static const String prefAutoPlayNext = 'auto_play_next';
  static const String prefWifiOnlyDownload = 'wifi_only_download';
  static const String prefCachedReciters = 'cached_reciters_v1';
  static const String prefCachedRadios = 'cached_radios_v1';
  static const String prefFontScale = 'font_scale';
  static const String prefCachedSurahTextPrefix = 'surah_text_';
  static const String prefStreakDays = 'streak_days';
  static const String prefLastListenDate = 'last_listen_date';
  static const String prefCompletedSurahs = 'completed_surahs';
  static const String prefPlaybackSpeed = 'playback_speed';

  // Audio channel IDs for background service
  static const String audioChannelId = 'com.nooraltilawa.audio';
  static const String audioChannelName = 'تشغيل القرآن الكريم';
}

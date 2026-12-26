import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../models/api_provider_config.dart';
import '../services/api_failover_service.dart';
import '../services/storage_service.dart';

class SettingsProvider extends ChangeNotifier {
  final StorageService _storage;
  final ApiFailoverService apiService;

  ThemeMode _themeMode = ThemeMode.dark;
  bool _offlineOnly = false;
  bool _autoPlayNext = true;
  bool _wifiOnlyDownload = false;
  double _fontScale = 1.0;
  bool _checkingHealth = false;

  SettingsProvider({
    required this._storage,
    required this.apiService,
  }) {
    _load();
  }

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get offlineOnly => _offlineOnly;
  bool get autoPlayNext => _autoPlayNext;
  bool get wifiOnlyDownload => _wifiOnlyDownload;
  double get fontScale => _fontScale;
  bool get checkingHealth => _checkingHealth;

  List<ApiKeyEntry> get apiKeys => apiService.keyPool.keys;
  int get activeApiKeyCount => apiService.keyPool.activeKeyCount;
  List<ApiProviderHealth> get providersHealth => apiService.providers;
  String get customBaseUrl => apiService.customBaseUrl;

  void _load() {
    final savedTheme = _storage.getString(AppConstants.prefThemeMode);
    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else if (savedTheme == 'system') {
      _themeMode = ThemeMode.system;
    } else {
      _themeMode = ThemeMode.dark;
    }
    _offlineOnly = _storage.getBool(AppConstants.prefOfflineOnly);
    _autoPlayNext = _storage.getBool(AppConstants.prefAutoPlayNext, defaultValue: true);
    _wifiOnlyDownload = _storage.getBool(AppConstants.prefWifiOnlyDownload);
    _fontScale = _storage.getDouble(AppConstants.prefFontScale, defaultValue: 1.0);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await _storage.setString(AppConstants.prefThemeMode, mode.name);
    notifyListeners();
  }

  Future<void> toggleDarkMode() async {
    await setThemeMode(isDarkMode ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> setOfflineOnly(bool value) async {
    _offlineOnly = value;
    await _storage.setBool(AppConstants.prefOfflineOnly, value);
    notifyListeners();
  }

  Future<void> setAutoPlayNext(bool value) async {
    _autoPlayNext = value;
    await _storage.setBool(AppConstants.prefAutoPlayNext, value);
    notifyListeners();
  }

  Future<void> setWifiOnlyDownload(bool value) async {
    _wifiOnlyDownload = value;
    await _storage.setBool(AppConstants.prefWifiOnlyDownload, value);
    notifyListeners();
  }

  Future<void> setFontScale(double value) async {
    _fontScale = value.clamp(0.85, 1.35);
    await _storage.setDouble(AppConstants.prefFontScale, _fontScale);
    notifyListeners();
  }

  // API Key Pool management
  Future<void> addApiKey({
    required String label,
    required String value,
    String headerName = 'Authorization',
    bool isBearer = true,
  }) async {
    await apiService.keyPool.addKey(
      label: label,
      value: value,
      headerName: headerName,
      isBearer: isBearer,
    );
    notifyListeners();
  }

  Future<void> toggleApiKey(String keyId, bool enabled) async {
    await apiService.keyPool.toggleKey(keyId, enabled);
    notifyListeners();
  }

  Future<void> resetApiKeyCooldown(String keyId) async {
    await apiService.keyPool.resetKeyCooldown(keyId);
    notifyListeners();
  }

  Future<void> deleteApiKey(String keyId) async {
    await apiService.keyPool.deleteKey(keyId);
    notifyListeners();
  }

  Future<void> setCustomBaseUrl(String url) async {
    await apiService.setCustomBaseUrl(url);
    notifyListeners();
  }

  Future<void> checkProvidersHealth() async {
    _checkingHealth = true;
    notifyListeners();
    try {
      await apiService.checkAllProviders();
    } finally {
      _checkingHealth = false;
      notifyListeners();
    }
  }
}

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/history_entry.dart';
import '../models/radio_station.dart';
import '../models/reciter.dart';
import '../models/surah.dart';
import '../services/quran_repository.dart';
import '../services/storage_service.dart';

class QuranDataProvider extends ChangeNotifier {
  final QuranRepository repository;
  final StorageService _storage;

  List<Surah> _surahs = [];
  List<Reciter> _reciters = [];
  List<RadioStation> _radios = [];

  Reciter? _selectedReciter;
  Moshaf? _selectedMoshaf;

  bool _loading = true;
  bool _refreshing = false;
  bool _isOnline = true;
  String? _statusMessage;
  StreamSubscription<List<ConnectivityResult>>? _connSub;

  QuranDataProvider({
    required this.repository,
    required this._storage,
  }) {
    _listenConnectivity();
  }

  List<Surah> get surahs => _surahs;
  List<Reciter> get reciters => _reciters;
  List<RadioStation> get radios => _radios;
  Reciter? get selectedReciter => _selectedReciter;
  Moshaf? get selectedMoshaf => _selectedMoshaf;
  bool get loading => _loading;
  bool get refreshing => _refreshing;
  bool get isOnline => _isOnline;
  String? get statusMessage => _statusMessage;

  void _listenConnectivity() {
    try {
      _connSub = Connectivity().onConnectivityChanged.listen((results) {
        final online = results.any((r) => r != ConnectivityResult.none);
        if (online != _isOnline) {
          _isOnline = online;
          notifyListeners();
        }
      });
    } catch (_) {}
  }

  Future<void> initialize() async {
    _loading = true;
    notifyListeners();

    try {
      // Load bundled surahs & fallback reciters immediately so UI renders fast
      _surahs = await repository.loadSurahs();
      final cachedReciters = await repository.loadCachedReciters();
      if (cachedReciters.isNotEmpty) {
        _reciters = cachedReciters;
        _restoreSelectedReciter();
      }
      _loading = false;
      notifyListeners();

      // Refresh live catalogs in background without blocking startup
      unawaited(refreshReciters(silent: true));
      unawaited(_loadRadios());
    } catch (e) {
      _loading = false;
      _statusMessage = 'تم تحميل البيانات المحلية الاحتياطية';
      notifyListeners();
    }
  }

  Future<void> _loadRadios() async {
    try {
      _radios = await repository.loadRadios();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> refreshReciters({bool silent = false}) async {
    if (!silent) {
      _refreshing = true;
      notifyListeners();
    }
    try {
      final live = await repository.fetchRecitersLive(forceRefresh: !silent);
      if (live.isNotEmpty) {
        _reciters = live;
        _restoreSelectedReciter();
        _statusMessage = null;
      }
    } catch (_) {
      if (!silent) {
        _statusMessage = 'تعذر التحديث المباشر؛ يتم عرض البيانات المحفوظة';
      }
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  void _restoreSelectedReciter() {
    if (_reciters.isEmpty) return;
    final savedReciterId = _storage.getInt(AppConstants.prefSelectedReciterId, defaultValue: 123);
    final savedMoshafId = _storage.getInt(AppConstants.prefSelectedMoshafId, defaultValue: -1);

    Reciter found = _reciters.first;
    for (final r in _reciters) {
      if (r.id == savedReciterId) {
        found = r;
        break;
      }
    }
    _selectedReciter = found;
    _selectedMoshaf = found.findMoshafById(savedMoshafId > 0 ? savedMoshafId : null);
  }

  Future<void> selectReciter(Reciter reciter, {Moshaf? moshaf}) async {
    _selectedReciter = reciter;
    _selectedMoshaf = moshaf ?? reciter.defaultMoshaf;
    await _storage.setInt(AppConstants.prefSelectedReciterId, reciter.id);
    if (_selectedMoshaf != null) {
      await _storage.setInt(AppConstants.prefSelectedMoshafId, _selectedMoshaf!.id);
    }
    notifyListeners();
  }

  Surah? findSurahById(int id) {
    for (final s in _surahs) {
      if (s.id == id) return s;
    }
    return null;
  }

  Reciter? findReciterById(int id) {
    for (final r in _reciters) {
      if (r.id == id) return r;
    }
    return null;
  }

  Future<List<AyahTextItem>> getSurahText(int surahId) {
    return repository.fetchSurahText(surahId);
  }

  @override
  void dispose() {
    _connSub?.cancel();
    super.dispose();
  }
}

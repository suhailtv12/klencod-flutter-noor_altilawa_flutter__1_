import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/bookmark.dart';
import '../models/history_entry.dart';
import '../models/playlist.dart';
import '../services/storage_service.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService _storage;

  final Set<int> _favoriteSurahs = {};
  final Set<int> _favoriteReciters = {};
  final Set<int> _completedSurahs = {};
  final List<AudioBookmark> _bookmarks = [];
  final List<QuranPlaylist> _playlists = [];
  final List<HistoryEntry> _history = [];

  int _totalListeningSeconds = 0;
  int _streakDays = 0;
  String? _lastListenDate;

  LibraryProvider(this._storage) {
    _load();
  }

  Set<int> get favoriteSurahs => Set.unmodifiable(_favoriteSurahs);
  Set<int> get favoriteReciters => Set.unmodifiable(_favoriteReciters);
  Set<int> get completedSurahs => Set.unmodifiable(_completedSurahs);
  List<AudioBookmark> get bookmarks => List.unmodifiable(_bookmarks);
  List<QuranPlaylist> get playlists => List.unmodifiable(_playlists);
  List<HistoryEntry> get history => List.unmodifiable(_history);
  int get totalListeningSeconds => _totalListeningSeconds;
  int get streakDays => _streakDays;

  void _load() {
    for (final s in _storage.getStringList(AppConstants.prefFavoriteSurahs)) {
      final id = int.tryParse(s);
      if (id != null) _favoriteSurahs.add(id);
    }
    for (final r in _storage.getStringList(AppConstants.prefFavoriteReciters)) {
      final id = int.tryParse(r);
      if (id != null) _favoriteReciters.add(id);
    }
    for (final c in _storage.getStringList(AppConstants.prefCompletedSurahs)) {
      final id = int.tryParse(c);
      if (id != null) _completedSurahs.add(id);
    }

    final savedBookmarks = _storage.getJsonList(AppConstants.prefBookmarks);
    if (savedBookmarks != null) {
      for (final raw in savedBookmarks) {
        if (raw is Map) {
          _bookmarks.add(AudioBookmark.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }

    final savedPlaylists = _storage.getJsonList(AppConstants.prefPlaylists);
    if (savedPlaylists != null) {
      for (final raw in savedPlaylists) {
        if (raw is Map) {
          _playlists.add(QuranPlaylist.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }

    final savedHistory = _storage.getJsonList(AppConstants.prefHistory);
    if (savedHistory != null) {
      for (final raw in savedHistory) {
        if (raw is Map) {
          _history.add(HistoryEntry.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }

    _totalListeningSeconds = _storage.getInt(AppConstants.prefTotalSeconds);
    _streakDays = _storage.getInt(AppConstants.prefStreakDays);
    _lastListenDate = _storage.getString(AppConstants.prefLastListenDate);
  }

  bool isSurahFavorite(int surahId) => _favoriteSurahs.contains(surahId);
  bool isReciterFavorite(int reciterId) => _favoriteReciters.contains(reciterId);

  Future<void> toggleSurahFavorite(int surahId) async {
    if (!_favoriteSurahs.add(surahId)) {
      _favoriteSurahs.remove(surahId);
    }
    await _storage.setStringList(
      AppConstants.prefFavoriteSurahs,
      _favoriteSurahs.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  Future<void> toggleReciterFavorite(int reciterId) async {
    if (!_favoriteReciters.add(reciterId)) {
      _favoriteReciters.remove(reciterId);
    }
    await _storage.setStringList(
      AppConstants.prefFavoriteReciters,
      _favoriteReciters.map((e) => e.toString()).toList(),
    );
    notifyListeners();
  }

  Future<void> addBookmark({
    required int reciterId,
    required String reciterName,
    required int moshafId,
    required int surahId,
    required String surahName,
    required Duration position,
    String note = '',
  }) async {
    final bm = AudioBookmark(
      id: 'bm_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
      reciterId: reciterId,
      reciterName: reciterName,
      moshafId: moshafId,
      surahId: surahId,
      surahName: surahName,
      positionMs: position.inMilliseconds,
      note: note.trim(),
      createdAt: DateTime.now(),
    );
    _bookmarks.insert(0, bm);
    await _storage.setJsonList(
      AppConstants.prefBookmarks,
      _bookmarks.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
  }

  Future<void> removeBookmark(String id) async {
    _bookmarks.removeWhere((b) => b.id == id);
    await _storage.setJsonList(
      AppConstants.prefBookmarks,
      _bookmarks.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
  }

  // Playlists
  Future<QuranPlaylist> createPlaylist(String name) async {
    final pl = QuranPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
      name: name.trim(),
      tracks: const [],
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, pl);
    await _persistPlaylists();
    notifyListeners();
    return pl;
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((p) => p.id == id);
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final idx = _playlists.indexWhere((p) => p.id == id);
    if (idx == -1) return;
    _playlists[idx] = _playlists[idx].copyWith(name: newName.trim());
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> addTrackToPlaylist(String playlistId, PlaylistTrackRef track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final current = _playlists[idx];
    final exists = current.tracks.any((t) =>
        t.reciterId == track.reciterId &&
        t.moshafId == track.moshafId &&
        t.surahId == track.surahId);
    if (exists) return;
    _playlists[idx] = current.copyWith(tracks: [...current.tracks, track]);
    await _persistPlaylists();
    notifyListeners();
  }

  Future<void> removeTrackFromPlaylist(String playlistId, int index) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final tracks = [..._playlists[idx].tracks];
    if (index >= 0 && index < tracks.length) {
      tracks.removeAt(index);
      _playlists[idx] = _playlists[idx].copyWith(tracks: tracks);
      await _persistPlaylists();
      notifyListeners();
    }
  }

  Future<void> _persistPlaylists() => _storage.setJsonList(
        AppConstants.prefPlaylists,
        _playlists.map((e) => e.toJson()).toList(),
      );

  // History & listening stats
  Future<void> recordHistory({
    required int reciterId,
    required String reciterName,
    required int moshafId,
    required int surahId,
    required String surahName,
    int positionMs = 0,
  }) async {
    _history.removeWhere((h) =>
        h.reciterId == reciterId &&
        h.moshafId == moshafId &&
        h.surahId == surahId);
    _history.insert(
      0,
      HistoryEntry(
        reciterId: reciterId,
        reciterName: reciterName,
        moshafId: moshafId,
        surahId: surahId,
        surahName: surahName,
        positionMs: positionMs,
        playedAt: DateTime.now(),
      ),
    );
    if (_history.length > 40) {
      _history.removeRange(40, _history.length);
    }
    await _storage.setJsonList(
      AppConstants.prefHistory,
      _history.map((e) => e.toJson()).toList(),
    );
    notifyListeners();
  }

  Future<void> clearHistory() async {
    _history.clear();
    await _storage.remove(AppConstants.prefHistory);
    notifyListeners();
  }

  Future<void> markSurahCompleted(int surahId) async {
    if (_completedSurahs.add(surahId)) {
      await _storage.setStringList(
        AppConstants.prefCompletedSurahs,
        _completedSurahs.map((e) => e.toString()).toList(),
      );
      notifyListeners();
    }
  }

  Future<void> addListeningSeconds(int seconds) async {
    if (seconds <= 0) return;
    _totalListeningSeconds += seconds;
    await _storage.setInt(AppConstants.prefTotalSeconds, _totalListeningSeconds);

    final today = DateTime.now();
    final todayKey = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    if (_lastListenDate != todayKey) {
      final yesterday = today.subtract(const Duration(days: 1));
      final yesterdayKey =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      if (_lastListenDate == yesterdayKey) {
        _streakDays += 1;
      } else {
        _streakDays = 1;
      }
      _lastListenDate = todayKey;
      await _storage.setInt(AppConstants.prefStreakDays, _streakDays);
      await _storage.setString(AppConstants.prefLastListenDate, todayKey);
    }
    notifyListeners();
  }
}

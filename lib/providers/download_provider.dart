import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/download_item.dart';
import '../models/reciter.dart';
import '../models/surah.dart';
import '../services/download_service.dart';
import '../services/quran_repository.dart';
import '../services/storage_service.dart';

class _QueuedDownloadTask {
  final Reciter reciter;
  final Moshaf moshaf;
  final Surah surah;
  final String key;

  _QueuedDownloadTask({
    required this.reciter,
    required this.moshaf,
    required this.surah,
    required this.key,
  });
}

class DownloadProvider extends ChangeNotifier {
  final DownloadService downloadService;
  final QuranRepository repository;
  final StorageService _storage;

  final Map<String, DownloadItem> _items = {};
  final Queue<_QueuedDownloadTask> _queue = Queue();
  int _activeCount = 0;

  DownloadProvider({
    required this.downloadService,
    required this.repository,
    required this._storage,
  }) {
    _load();
  }

  Map<String, DownloadItem> get itemsMap => Map.unmodifiable(_items);

  List<DownloadItem> get allItems {
    final list = _items.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  List<DownloadItem> get completedItems =>
      allItems.where((i) => i.status == DownloadStatus.completed).toList();

  List<DownloadItem> get activeItems => allItems
      .where((i) =>
          i.status == DownloadStatus.downloading || i.status == DownloadStatus.queued)
      .toList();

  List<DownloadItem> get failedItems =>
      allItems.where((i) => i.status == DownloadStatus.failed).toList();

  int get totalDownloadedBytes => completedItems.fold(
        0,
        (sum, item) => sum + (item.totalBytes > 0 ? item.totalBytes : item.receivedBytes),
      );

  int countCompletedForReciter(int reciterId, int moshafId) => _items.values
      .where((i) =>
          i.reciterId == reciterId &&
          i.moshafId == moshafId &&
          i.status == DownloadStatus.completed)
      .length;

  DownloadItem? getItem(int reciterId, int moshafId, int surahId) =>
      _items[DownloadItem.makeKey(reciterId, moshafId, surahId)];

  bool isDownloaded(int reciterId, int moshafId, int surahId) {
    final item = getItem(reciterId, moshafId, surahId);
    return item != null && item.status == DownloadStatus.completed;
  }

  String? getLocalPathIfDownloaded(int reciterId, int moshafId, int surahId) {
    final item = getItem(reciterId, moshafId, surahId);
    if (item != null && item.status == DownloadStatus.completed) {
      return item.filePath;
    }
    return null;
  }

  Future<void> _load() async {
    final saved = _storage.getJsonMap(AppConstants.prefDownloads);
    if (saved == null) return;
    for (final entry in saved.entries) {
      if (entry.value is Map) {
        final item = DownloadItem.fromJson(
          Map<String, dynamic>.from(entry.value as Map),
        );
        if (item.status == DownloadStatus.completed) {
          final exists = await downloadService.fileExists(item.filePath);
          if (exists) {
            _items[entry.key] = item;
          }
        }
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final serializable = <String, dynamic>{};
    for (final entry in _items.entries) {
      if (entry.value.status == DownloadStatus.completed) {
        serializable[entry.key] = entry.value.toJson();
      }
    }
    await _storage.setJsonMap(AppConstants.prefDownloads, serializable);
  }

  Future<void> enqueueDownload({
    required Reciter reciter,
    required Moshaf moshaf,
    required Surah surah,
  }) async {
    final key = DownloadItem.makeKey(reciter.id, moshaf.id, surah.id);
    final existing = _items[key];
    if (existing != null &&
        (existing.status == DownloadStatus.completed ||
            existing.status == DownloadStatus.downloading ||
            existing.status == DownloadStatus.queued)) {
      return;
    }

    final targetPath =
        await downloadService.getTargetFilePath(reciter.id, moshaf.id, surah.id);

    _items[key] = DownloadItem(
      key: key,
      reciterId: reciter.id,
      reciterName: reciter.name,
      moshafId: moshaf.id,
      moshafName: moshaf.name,
      surahId: surah.id,
      surahName: surah.nameAr,
      filePath: targetPath,
      status: DownloadStatus.queued,
      updatedAt: DateTime.now(),
    );
    _queue.add(
      _QueuedDownloadTask(
        reciter: reciter,
        moshaf: moshaf,
        surah: surah,
        key: key,
      ),
    );
    notifyListeners();
    _processQueue();
  }

  Future<int> enqueueBatch({
    required Reciter reciter,
    required Moshaf moshaf,
    required List<Surah> surahs,
  }) async {
    var added = 0;
    for (final surah in surahs) {
      if (!moshaf.hasSurah(surah.id)) continue;
      if (!isDownloaded(reciter.id, moshaf.id, surah.id)) {
        await enqueueDownload(reciter: reciter, moshaf: moshaf, surah: surah);
        added++;
      }
    }
    return added;
  }

  void _processQueue() {
    while (_activeCount < AppConstants.maxConcurrentDownloads && _queue.isNotEmpty) {
      final task = _queue.removeFirst();
      final item = _items[task.key];
      if (item == null || item.status == DownloadStatus.canceled) continue;
      _activeCount++;
      _runTask(task);
    }
  }

  Future<void> _runTask(_QueuedDownloadTask task) async {
    final item = _items[task.key];
    if (item == null) {
      _activeCount--;
      _processQueue();
      return;
    }

    _items[task.key] = item.copyWith(
      status: DownloadStatus.downloading,
      errorMessage: null,
      updatedAt: DateTime.now(),
    );
    notifyListeners();

    try {
      final candidates = await repository.resolveAudioCandidates(
        reciter: task.reciter,
        moshaf: task.moshaf,
        surahId: task.surah.id,
        includeRemoteLookup: true,
      );

      var lastUiUpdate = DateTime.now();
      final bytes = await downloadService.downloadWithFallback(
        key: task.key,
        candidateUrls: candidates,
        targetPath: item.filePath,
        onProgress: (received, total) {
          final current = _items[task.key];
          if (current == null) return;
          final now = DateTime.now();
          if (now.difference(lastUiUpdate).inMilliseconds >= 120 ||
              (total > 0 && received >= total)) {
            lastUiUpdate = now;
            _items[task.key] = current.copyWith(
              receivedBytes: received,
              totalBytes: total > 0 ? total : received,
              updatedAt: now,
            );
            notifyListeners();
          }
        },
      );

      _items[task.key] = _items[task.key]!.copyWith(
        status: DownloadStatus.completed,
        totalBytes: bytes,
        receivedBytes: bytes,
        updatedAt: DateTime.now(),
      );
      await _persist();
    } catch (e) {
      final current = _items[task.key];
      if (current != null) {
        final canceled = current.status == DownloadStatus.canceled ||
            e.toString().contains('إلغاء');
        if (canceled) {
          _items.remove(task.key);
        } else {
          _items[task.key] = current.copyWith(
            status: DownloadStatus.failed,
            errorMessage: 'تعذر التنزيل، يرجى المحاولة لاحقاً',
            updatedAt: DateTime.now(),
          );
        }
      }
    } finally {
      _activeCount = (_activeCount - 1).clamp(0, 99);
      notifyListeners();
      _processQueue();
    }
  }

  void cancelDownload(String key) {
    _queue.removeWhere((t) => t.key == key);
    final item = _items[key];
    if (item != null) {
      if (item.status == DownloadStatus.downloading) {
        _items[key] = item.copyWith(status: DownloadStatus.canceled);
        downloadService.cancelDownload(key);
      } else {
        _items.remove(key);
      }
      notifyListeners();
    }
  }

  void cancelAllActive() {
    _queue.clear();
    downloadService.cancelAll();
    _items.removeWhere((_, v) =>
        v.status == DownloadStatus.queued || v.status == DownloadStatus.downloading);
    notifyListeners();
  }

  Future<void> deleteDownload(String key) async {
    final item = _items.remove(key);
    if (item != null) {
      await downloadService.deleteFile(item.filePath);
      await _persist();
      notifyListeners();
    }
  }

  Future<void> clearAllDownloads() async {
    cancelAllActive();
    await downloadService.deleteAllDownloads();
    _items.clear();
    await _persist();
    notifyListeners();
  }

  void dismissFailed(String key) {
    if (_items[key]?.status == DownloadStatus.failed) {
      _items.remove(key);
      notifyListeners();
    }
  }
}

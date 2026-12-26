import 'dart:async';
import 'dart:math';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../core/constants/app_constants.dart';
import '../models/radio_station.dart';
import '../models/reciter.dart';
import '../models/surah.dart';
import '../services/quran_audio_handler.dart';
import '../services/quran_repository.dart';
import '../services/storage_service.dart';
import 'download_provider.dart';
import 'library_provider.dart';
import 'quran_data_provider.dart';
import 'settings_provider.dart';

enum RepeatModeOption { off, repeatOne, repeatAll }

class QueueTrack {
  final Reciter reciter;
  final Moshaf moshaf;
  final Surah surah;

  const QueueTrack({
    required this.reciter,
    required this.moshaf,
    required this.surah,
  });
}

class AudioPlayerProvider extends ChangeNotifier {
  final QuranAudioHandler handler;
  final QuranRepository repository;
  final StorageService _storage;
  final DownloadProvider downloadProvider;
  final LibraryProvider libraryProvider;
  final SettingsProvider settingsProvider;
  final QuranDataProvider dataProvider;

  QueueTrack? _currentTrack;
  RadioStation? _currentRadio;
  List<QueueTrack> _queue = [];
  int _queueIndex = 0;

  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _isOfflinePlayback = false;
  String? _activeSourceLabel;
  String? _errorMessage;

  Duration _position = Duration.zero;
  Duration _buffered = Duration.zero;
  Duration _duration = Duration.zero;

  double _speed = 1.0;
  double _volume = 1.0;
  bool _shuffle = false;
  RepeatModeOption _repeatMode = RepeatModeOption.off;

  // A-B Custom Loop for memorization / revision
  Duration? _loopStart;
  Duration? _loopEnd;

  // Sleep Timer
  Timer? _sleepTimer;
  Timer? _sleepTickTimer;
  Duration? _sleepRemaining;
  bool _stopAfterSurah = false;

  // Listening stats & position auto-save
  Timer? _saveTimer;
  int _pendingListenedSeconds = 0;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _bufSub;
  StreamSubscription<Duration?>? _durSub;

  // Resume info from last session
  Map<String, dynamic>? _lastSession;

  AudioPlayerProvider({
    required this.handler,
    required this.repository,
    required this._storage,
    required this.downloadProvider,
    required this.libraryProvider,
    required this.settingsProvider,
    required this.dataProvider,
  }) {
    _speed = _storage.getDouble(AppConstants.prefPlaybackSpeed, defaultValue: 1.0);
    _lastSession = _storage.getJsonMap(AppConstants.prefLastPlayback);
    handler.onSkipNext = () => skipNext();
    handler.onSkipPrevious = () => skipPrevious();
    handler.onTrackCompleted = _handleTrackCompleted;
    _attachStreams();
  }

  QueueTrack? get currentTrack => _currentTrack;
  RadioStation? get currentRadio => _currentRadio;
  bool get isRadioMode => _currentRadio != null;
  bool get hasActiveMedia => _currentTrack != null || _currentRadio != null;
  List<QueueTrack> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  bool get isOfflinePlayback => _isOfflinePlayback;
  String? get activeSourceLabel => _activeSourceLabel;
  String? get errorMessage => _errorMessage;
  Duration get position => _position;
  Duration get buffered => _buffered;
  Duration get duration => _duration;
  double get speed => _speed;
  double get volume => _volume;
  bool get shuffle => _shuffle;
  RepeatModeOption get repeatMode => _repeatMode;
  Duration? get loopStart => _loopStart;
  Duration? get loopEnd => _loopEnd;
  bool get isAbLoopActive => _loopStart != null && _loopEnd != null;
  Duration? get sleepRemaining => _sleepRemaining;
  bool get stopAfterSurah => _stopAfterSurah;
  bool get hasSleepTimer => _sleepRemaining != null || _stopAfterSurah;
  Map<String, dynamic>? get lastSession => _lastSession;

  void _attachStreams() {
    _stateSub = handler.player.playerStateStream.listen((state) {
      _isPlaying = state.playing;
      _isBuffering = state.processingState == ProcessingState.loading ||
          state.processingState == ProcessingState.buffering;
      notifyListeners();
    });

    _posSub = handler.player.positionStream.listen((pos) {
      _position = pos;
      // Enforce A-B Loop when both start & end are defined
      if (!isRadioMode && _loopStart != null && _loopEnd != null) {
        if (pos >= _loopEnd!) {
          handler.seek(_loopStart!);
        }
      }
      notifyListeners();
    });

    _bufSub = handler.player.bufferedPositionStream.listen((buf) {
      _buffered = buf;
      notifyListeners();
    });

    _durSub = handler.player.durationStream.listen((dur) {
      _duration = dur ?? Duration.zero;
      notifyListeners();
    });

    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_isPlaying && !isRadioMode && _currentTrack != null) {
        _pendingListenedSeconds += 5;
        if (_pendingListenedSeconds >= 15) {
          libraryProvider.addListeningSeconds(_pendingListenedSeconds);
          _pendingListenedSeconds = 0;
        }
        _persistLastSession();
      } else if (_isPlaying && isRadioMode) {
        libraryProvider.addListeningSeconds(5);
      }
    });
  }

  Future<void> _persistLastSession() async {
    final t = _currentTrack;
    if (t == null) return;
    _lastSession = {
      'reciterId': t.reciter.id,
      'reciterName': t.reciter.name,
      'moshafId': t.moshaf.id,
      'moshafName': t.moshaf.name,
      'surahId': t.surah.id,
      'surahName': t.surah.nameAr,
      'positionMs': _position.inMilliseconds,
    };
    await _storage.setJsonMap(AppConstants.prefLastPlayback, _lastSession!);
  }

  Future<void> resumeLastSession() async {
    final last = _lastSession;
    if (last == null) return;
    final reciter = dataProvider.findReciterById(last['reciterId'] as int);
    final surah = dataProvider.findSurahById(last['surahId'] as int);
    if (reciter == null || surah == null) return;
    final moshaf = reciter.findMoshafById(last['moshafId'] as int);
    if (moshaf == null) return;

    await playSurah(
      reciter: reciter,
      moshaf: moshaf,
      surah: surah,
      initialPosition: Duration(milliseconds: (last['positionMs'] ?? 0) as int),
    );
  }

  /// Plays a Surah with local-file-first priority and automatic multi-mirror failover.
  Future<void> playSurah({
    required Reciter reciter,
    required Moshaf moshaf,
    required Surah surah,
    List<QueueTrack>? customQueue,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    _currentRadio = null;
    _errorMessage = null;
    _isBuffering = true;
    clearAbLoop(silent: true);

    if (customQueue != null && customQueue.isNotEmpty) {
      _queue = List.of(customQueue);
      final idx = _queue.indexWhere((q) =>
          q.reciter.id == reciter.id &&
          q.moshaf.id == moshaf.id &&
          q.surah.id == surah.id);
      _queueIndex = idx >= 0 ? idx : 0;
    } else {
      // Build full 114-surah queue for this reciter & moshaf
      _queue = dataProvider.surahs
          .where((s) => moshaf.hasSurah(s.id))
          .map((s) => QueueTrack(reciter: reciter, moshaf: moshaf, surah: s))
          .toList();
      final idx = _queue.indexWhere((q) => q.surah.id == surah.id);
      _queueIndex = idx >= 0 ? idx : 0;
    }

    _currentTrack = QueueTrack(reciter: reciter, moshaf: moshaf, surah: surah);
    _position = initialPosition;
    _duration = Duration.zero;
    notifyListeners();

    final item = MediaItem(
      id: '${reciter.id}_${moshaf.id}_${surah.id}',
      album: '${reciter.name} • ${moshaf.name}',
      title: surah.fullArabicTitle,
      artist: reciter.name,
      displaySubtitle: '${surah.revelationLabel} • ${surah.ayahCount} آية',
    );

    // 1. Check offline downloaded MP3 first!
    final localPath =
        downloadProvider.getLocalPathIfDownloaded(reciter.id, moshaf.id, surah.id);
    if (localPath != null) {
      final exists = await downloadProvider.downloadService.fileExists(localPath);
      if (exists) {
        try {
          _isOfflinePlayback = true;
          _activeSourceLabel = 'تشغيل محلي بدون إنترنت';
          await handler.loadSource(
            source: AudioSource.file(localPath),
            item: item,
            initialPosition: initialPosition,
            autoPlay: autoPlay,
          );
          await handler.setSpeed(_speed);
          await libraryProvider.recordHistory(
            reciterId: reciter.id,
            reciterName: reciter.name,
            moshafId: moshaf.id,
            surahId: surah.id,
            surahName: surah.nameAr,
            positionMs: initialPosition.inMilliseconds,
          );
          _persistLastSession();
          notifyListeners();
          return;
        } catch (_) {
          // If local file somehow fails, fall through to streaming mirrors
        }
      }
    }

    if (settingsProvider.offlineOnly) {
      _isBuffering = false;
      _errorMessage = 'وضع بدون إنترنت مفعّل وهذه السورة غير منزلة بعد';
      notifyListeners();
      return;
    }

    // 2. Try primary & backup streaming mirrors seamlessly
    _isOfflinePlayback = false;
    final candidates = await repository.resolveAudioCandidates(
      reciter: reciter,
      moshaf: moshaf,
      surahId: surah.id,
      includeRemoteLookup: true,
    );

    Object? lastError;
    for (var i = 0; i < candidates.length; i++) {
      final url = candidates[i];
      try {
        _activeSourceLabel = i == 0 ? 'بث مباشر (الخادم الرئيسي)' : 'بث مباشر (خادم احتياطي #${i + 1})';
        await handler.loadSource(
          source: AudioSource.uri(Uri.parse(url)),
          item: item,
          initialPosition: initialPosition,
          autoPlay: autoPlay,
        );
        await handler.setSpeed(_speed);
        await libraryProvider.recordHistory(
          reciterId: reciter.id,
          reciterName: reciter.name,
          moshafId: moshaf.id,
          surahId: surah.id,
          surahName: surah.nameAr,
          positionMs: initialPosition.inMilliseconds,
        );
        _persistLastSession();
        _errorMessage = null;
        notifyListeners();
        return;
      } catch (e) {
        lastError = e;
      }
    }

    _isBuffering = false;
    _activeSourceLabel = null;
    _errorMessage = lastError != null
        ? 'تعذر تشغيل السورة من جميع الخوادم، تحقق من الاتصال بالإنترنت'
        : 'لا يتوفر رابط صوتي لهذه السورة';
    notifyListeners();
  }

  /// Plays a live 24/7 Quran radio station in background.
  Future<void> playRadio(RadioStation station) async {
    _currentTrack = null;
    _currentRadio = station;
    _errorMessage = null;
    _isBuffering = true;
    _isOfflinePlayback = false;
    _activeSourceLabel = 'بث إذاعي مباشر 24/7';
    clearAbLoop(silent: true);
    notifyListeners();

    final item = MediaItem(
      id: 'radio_${station.id}',
      album: AppConstants.appName,
      title: 'إذاعة ${station.name}',
      artist: 'بث مباشر',
      playable: true,
    );

    try {
      await handler.loadSource(
        source: AudioSource.uri(Uri.parse(station.url)),
        item: item,
        autoPlay: true,
      );
      await handler.setSpeed(1.0);
    } catch (_) {
      _isBuffering = false;
      _errorMessage = 'تعذر الاتصال بالبث الإذاعي حالياً';
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await handler.pause();
    } else {
      await handler.play();
    }
  }

  Future<void> seek(Duration position) async {
    final clamped = position < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && position > _duration ? _duration : position);
    await handler.seek(clamped);
  }

  Future<void> skipForward10() => seek(_position + const Duration(seconds: 10));
  Future<void> skipBackward10() => seek(_position - const Duration(seconds: 10));

  Future<void> setSpeed(double newSpeed) async {
    _speed = newSpeed.clamp(0.5, 2.0);
    await handler.setSpeed(_speed);
    await _storage.setDouble(AppConstants.prefPlaybackSpeed, _speed);
    notifyListeners();
  }

  Future<void> setVolume(double newVolume) async {
    _volume = newVolume.clamp(0.0, 1.0);
    await handler.player.setVolume(_volume);
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    _repeatMode = switch (_repeatMode) {
      RepeatModeOption.off => RepeatModeOption.repeatOne,
      RepeatModeOption.repeatOne => RepeatModeOption.repeatAll,
      RepeatModeOption.repeatAll => RepeatModeOption.off,
    };
    notifyListeners();
  }

  // A-B Custom Loop Controls
  void setLoopStart([Duration? at]) {
    _loopStart = at ?? _position;
    if (_loopEnd != null && _loopEnd! <= _loopStart!) {
      _loopEnd = null;
    }
    notifyListeners();
  }

  void setLoopEnd([Duration? at]) {
    final end = at ?? _position;
    if (_loopStart != null && end > _loopStart!) {
      _loopEnd = end;
      notifyListeners();
    }
  }

  void clearAbLoop({bool silent = false}) {
    _loopStart = null;
    _loopEnd = null;
    if (!silent) notifyListeners();
  }

  // Sleep Timer Controls
  void setSleepTimer(Duration duration) {
    cancelSleepTimer(silent: true);
    _stopAfterSurah = false;
    _sleepRemaining = duration;
    _sleepTimer = Timer(duration, () {
      handler.pause();
      cancelSleepTimer();
    });
    _sleepTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_sleepRemaining == null) return;
      final next = _sleepRemaining! - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _sleepRemaining = Duration.zero;
      } else {
        _sleepRemaining = next;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void setStopAfterCurrentSurah() {
    cancelSleepTimer(silent: true);
    _stopAfterSurah = true;
    notifyListeners();
  }

  void cancelSleepTimer({bool silent = false}) {
    _sleepTimer?.cancel();
    _sleepTickTimer?.cancel();
    _sleepTimer = null;
    _sleepTickTimer = null;
    _sleepRemaining = null;
    _stopAfterSurah = false;
    if (!silent) notifyListeners();
  }

  Future<void> _handleTrackCompleted() async {
    if (_currentTrack != null) {
      await libraryProvider.markSurahCompleted(_currentTrack!.surah.id);
    }

    if (_stopAfterSurah) {
      cancelSleepTimer();
      await handler.pause();
      return;
    }

    if (_repeatMode == RepeatModeOption.repeatOne && _currentTrack != null) {
      await handler.seek(Duration.zero);
      await handler.play();
      return;
    }

    if (settingsProvider.autoPlayNext || _repeatMode == RepeatModeOption.repeatAll) {
      await skipNext(fromAutoComplete: true);
    }
  }

  Future<void> skipNext({bool fromAutoComplete = false}) async {
    if (isRadioMode || _queue.isEmpty) return;

    int nextIndex;
    if (_shuffle && _queue.length > 1) {
      final rng = Random();
      nextIndex = rng.nextInt(_queue.length);
      if (nextIndex == _queueIndex) nextIndex = (nextIndex + 1) % _queue.length;
    } else if (_queueIndex + 1 < _queue.length) {
      nextIndex = _queueIndex + 1;
    } else if (_repeatMode == RepeatModeOption.repeatAll) {
      nextIndex = 0;
    } else {
      if (fromAutoComplete) return;
      nextIndex = 0;
    }

    _queueIndex = nextIndex;
    final next = _queue[nextIndex];
    await playSurah(
      reciter: next.reciter,
      moshaf: next.moshaf,
      surah: next.surah,
      customQueue: _queue,
    );
  }

  Future<void> skipPrevious() async {
    if (isRadioMode || _queue.isEmpty) return;
    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    final prevIndex = _queueIndex > 0 ? _queueIndex - 1 : _queue.length - 1;
    _queueIndex = prevIndex;
    final prev = _queue[prevIndex];
    await playSurah(
      reciter: prev.reciter,
      moshaf: prev.moshaf,
      surah: prev.surah,
      customQueue: _queue,
    );
  }

  Future<void> playQueueIndex(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _queueIndex = index;
    final track = _queue[index];
    await playSurah(
      reciter: track.reciter,
      moshaf: track.moshaf,
      surah: track.surah,
      customQueue: _queue,
    );
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length || index == _queueIndex) return;
    _queue.removeAt(index);
    if (index < _queueIndex) _queueIndex--;
    notifyListeners();
  }

  Future<void> stop() async {
    await handler.stop();
    _currentTrack = null;
    _currentRadio = null;
    _position = Duration.zero;
    _duration = Duration.zero;
    cancelSleepTimer(silent: true);
    clearAbLoop(silent: true);
    notifyListeners();
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _sleepTimer?.cancel();
    _sleepTickTimer?.cancel();
    _stateSub?.cancel();
    _posSub?.cancel();
    _bufSub?.cancel();
    _durSub?.cancel();
    handler.disposePlayer();
    super.dispose();
  }
}

import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import '../core/constants/app_constants.dart';

/// Background audio handler integrating `just_audio` with `audio_service`
/// so Quran recitations continue smoothly in the background and show
/// native notification / lock-screen controls on Android & iOS.
class QuranAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer player = AudioPlayer();

  void Function()? onSkipNext;
  void Function()? onSkipPrevious;
  void Function()? onTrackCompleted;

  QuranAudioHandler() {
    _initSession();
    _pipePlayerEvents();
  }

  Future<void> _initSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.becomingNoisyEventStream.listen((_) {
        // Pause when headphones are unplugged
        pause();
      });
    } catch (_) {}
  }

  void _pipePlayerEvents() {
    player.playbackEventStream.listen(
      _broadcastState,
      onError: (Object e, StackTrace st) {
        playbackState.add(
          playbackState.value.copyWith(
            processingState: AudioProcessingState.error,
          ),
        );
      },
    );

    player.durationStream.listen((duration) {
      final current = mediaItem.value;
      if (current != null && duration != null && current.duration != duration) {
        mediaItem.add(current.copyWith(duration: duration));
      }
    });

    player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        onTrackCompleted?.call();
      }
    });
  }

  void _broadcastState(PlaybackEvent event) {
    final playing = player.playing;
    final state = switch (player.processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };

    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: state,
        playing: playing,
        updatePosition: player.position,
        bufferedPosition: player.bufferedPosition,
        speed: player.speed,
      ),
    );
  }

  /// Loads a local file path or streaming URL into the player and updates lock-screen metadata.
  Future<void> loadSource({
    required AudioSource source,
    required MediaItem item,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    mediaItem.add(item);
    await player.setAudioSource(source, initialPosition: initialPosition);
    if (autoPlay) {
      unawaited(player.play());
    }
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  @override
  Future<void> skipToNext() async {
    onSkipNext?.call();
  }

  @override
  Future<void> skipToPrevious() async {
    onSkipPrevious?.call();
  }

  @override
  Future<void> stop() async {
    await player.stop();
    return super.stop();
  }

  @override
  Future<void> fastForward() async {
    final target = player.position + const Duration(seconds: 10);
    final maxDur = player.duration;
    await player.seek(maxDur != null && target > maxDur ? maxDur : target);
  }

  @override
  Future<void> rewind() async {
    final target = player.position - const Duration(seconds: 10);
    await player.seek(target < Duration.zero ? Duration.zero : target);
  }

  Future<void> disposePlayer() async {
    await player.dispose();
  }
}

/// Initializes [QuranAudioHandler] with graceful fallback if platform service init fails
/// (e.g., on desktop/test environments without Android/iOS media service bindings).
Future<QuranAudioHandler> initQuranAudioHandler() async {
  try {
    return await AudioService.init(
      builder: () => QuranAudioHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: AppConstants.audioChannelId,
        androidNotificationChannelName: AppConstants.audioChannelName,
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
        androidNotificationChannelDescription:
            'إشعار التحكم في تشغيل تلاوات القرآن الكريم في الخلفية',
      ),
    );
  } catch (_) {
    return QuranAudioHandler();
  }
}

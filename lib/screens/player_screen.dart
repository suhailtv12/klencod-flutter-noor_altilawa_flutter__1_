import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../models/download_item.dart';
import '../models/playlist.dart';
import '../providers/audio_player_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import '../widgets/ab_loop_sheet.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/geometric_pattern.dart';
import '../widgets/playlist_picker_sheet.dart';
import '../widgets/queue_sheet.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/surah_text_sheet.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;
  double? _dragValue;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40),
    )..repeat();
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final downloads = context.watch<DownloadProvider>();
    final library = context.watch<LibraryProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!player.hasActiveMedia) {
      return Scaffold(
        appBar: AppBar(title: const Text('المشغل الصوتي')),
        body: const Center(child: Text('لم يتم اختيار سورة بعد')),
      );
    }

    if (player.isPlaying) {
      if (!_spinController.isAnimating) _spinController.repeat();
    } else {
      if (_spinController.isAnimating) _spinController.stop();
    }

    final track = player.currentTrack;
    final radio = player.currentRadio;
    final title = radio != null ? 'إذاعة ${radio.name}' : track!.surah.fullArabicTitle;
    final subtitle = radio != null
        ? 'بث إذاعي مباشر 24/7'
        : '${track!.reciter.name} • ${track.moshaf.name}';

    final isFav = track != null && library.isSurahFavorite(track.surah.id);
    final dlItem = track != null
        ? downloads.getItem(track.reciter.id, track.moshaf.id, track.surah.id)
        : null;

    final maxMs = math.max(player.duration.inMilliseconds, 1).toDouble();
    final currentMs = (_dragValue ?? player.position.inMilliseconds.toDouble()).clamp(0.0, maxMs);
    final bufferedMs = player.buffered.inMilliseconds.toDouble().clamp(0.0, maxMs);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [const Color(0xFF15312B), const Color(0xFF0A1512), const Color(0xFF070F0D)]
                : [const Color(0xFF0E5A45), const Color(0xFF0C4636), const Color(0xFF082E24)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: Color(0xFFF5F2EA), size: 32),
                      tooltip: 'تصغير',
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          Text(
                            player.isRadioMode ? 'الإذاعة المباشرة' : 'قيد التلاوة الآن',
                            style: const TextStyle(
                              color: AppColors.goldSoft,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (player.activeSourceLabel != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  player.isOfflinePlayback
                                      ? Icons.offline_pin_rounded
                                      : Icons.cloud_done_outlined,
                                  size: 13,
                                  color: const Color(0xFFB5CFC6),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    player.activeSourceLabel!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFFB5CFC6),
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    if (!player.isRadioMode)
                      IconButton(
                        onPressed: () => QueueSheet.show(context),
                        icon: const Icon(Icons.queue_music_rounded, color: Color(0xFFF5F2EA)),
                        tooltip: 'قائمة الانتظار',
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      // Ornamental Rotating Medallion Artwork
                      SizedBox(
                        width: 248,
                        height: 248,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            RotationTransition(
                              turns: _spinController,
                              child: Container(
                                width: 240,
                                height: 240,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      AppColors.emerald.withValues(alpha: 0.42),
                                      const Color(0xFF0A1D18),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: AppColors.gold.withValues(alpha: 0.55),
                                    width: 2.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.gold.withValues(alpha: 0.14),
                                      blurRadius: 34,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: CustomPaint(
                                    painter: GeometricPatternPainter(
                                      color: AppColors.gold.withValues(alpha: 0.18),
                                      cellSize: 48,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Container(
                              width: 158,
                              height: 158,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFF0B1916),
                                border: Border.all(
                                  color: AppColors.gold.withValues(alpha: 0.65),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (player.isRadioMode)
                                    const Icon(Icons.radio_rounded,
                                        color: AppColors.gold, size: 46)
                                  else ...[
                                    Text(
                                      track!.surah.nameAr,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Color(0xFFF7F2E7),
                                        fontSize: 26,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${track.surah.revelationLabel} • ${track.surah.ayahCount} آية',
                                      style: const TextStyle(
                                        color: AppColors.goldSoft,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  AudioVisualizer(
                                    isPlaying: player.isPlaying,
                                    color: AppColors.gold,
                                    barCount: 5,
                                    height: 18,
                                    barWidth: 2.8,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Title & Reciter
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFF7F4EC),
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFBFD4CC),
                          fontSize: 14,
                        ),
                      ),

                      if (player.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.danger.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            player.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFFFD2D2), fontSize: 12.5),
                          ),
                        ),
                      ],

                      // Status pills (Sleep Timer / A-B Loop / Speed)
                      if (player.hasSleepTimer || player.isAbLoopActive || player.speed != 1.0) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            if (player.sleepRemaining != null)
                              _statusBadge(
                                Icons.bedtime_rounded,
                                'إيقاف بعد ${FormatUtils.formatDuration(player.sleepRemaining!)}',
                                () => SleepTimerSheet.show(context),
                              ),
                            if (player.stopAfterSurah)
                              _statusBadge(
                                Icons.bedtime_rounded,
                                'إيقاف بنهاية السورة',
                                () => SleepTimerSheet.show(context),
                              ),
                            if (player.isAbLoopActive)
                              _statusBadge(
                                Icons.repeat_on_rounded,
                                '${FormatUtils.formatDuration(player.loopStart!)} – ${FormatUtils.formatDuration(player.loopEnd!)}',
                                () => AbLoopSheet.show(context),
                              ),
                            if (player.speed != 1.0)
                              _statusBadge(
                                Icons.speed_rounded,
                                '${player.speed}x',
                                () => _showSpeedSheet(context, player),
                              ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 22),

                      // Progress Slider
                      if (!player.isRadioMode) ...[
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: LinearProgressIndicator(
                                value: maxMs > 0 ? bufferedMs / maxMs : 0,
                                minHeight: 3.5,
                                backgroundColor: Colors.white.withValues(alpha: 0.12),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                            ),
                            Slider(
                              value: currentMs,
                              min: 0,
                              max: maxMs,
                              onChanged: (v) => setState(() => _dragValue = v),
                              onChangeEnd: (v) {
                                setState(() => _dragValue = null);
                                player.seek(Duration(milliseconds: v.round()));
                              },
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                FormatUtils.formatDuration(
                                  Duration(milliseconds: currentMs.round()),
                                ),
                                style: const TextStyle(color: Color(0xFFBFD4CC), fontSize: 12.5),
                              ),
                              Text(
                                FormatUtils.formatDuration(player.duration),
                                style: const TextStyle(color: Color(0xFFBFD4CC), fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                      ] else
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.circle, size: 10, color: AppColors.emeraldSoft),
                              SizedBox(width: 8),
                              Text(
                                'مباشر الآن بدون انقطاع',
                                style: TextStyle(
                                  color: AppColors.emeraldSoft,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 14),

                      // Primary Playback Controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.toggleShuffle,
                              icon: Icon(
                                Icons.shuffle_rounded,
                                color: player.shuffle
                                    ? AppColors.gold
                                    : const Color(0xFF9EB4AC),
                              ),
                              tooltip: 'تشغيل عشوائي',
                            ),
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.skipPrevious,
                              icon: const Icon(Icons.skip_next_rounded,
                                  color: Color(0xFFF5F2EA), size: 34),
                              tooltip: 'السورة السابقة',
                            ),
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.skipForward10,
                              icon: const Icon(Icons.forward_10_rounded,
                                  color: Color(0xFFDCEAE4), size: 28),
                              tooltip: 'تقديم 10 ثوانٍ',
                            ),
                          GestureDetector(
                            onTap: player.togglePlayPause,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [AppColors.goldSoft, AppColors.gold, AppColors.goldDeep],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.gold.withValues(alpha: 0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: player.isBuffering
                                    ? const SizedBox(
                                        width: 28,
                                        height: 28,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.8,
                                          color: Color(0xFF1A1302),
                                        ),
                                      )
                                    : Icon(
                                        player.isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        color: const Color(0xFF1A1302),
                                        size: 40,
                                      ),
                              ),
                            ),
                          ),
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.skipBackward10,
                              icon: const Icon(Icons.replay_10_rounded,
                                  color: Color(0xFFDCEAE4), size: 28),
                              tooltip: 'ترجيع 10 ثوانٍ',
                            ),
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.skipNext,
                              icon: const Icon(Icons.skip_previous_rounded,
                                  color: Color(0xFFF5F2EA), size: 34),
                              tooltip: 'السورة التالية',
                            ),
                          if (!player.isRadioMode)
                            IconButton(
                              onPressed: player.cycleRepeatMode,
                              icon: Icon(
                                player.repeatMode == RepeatModeOption.repeatOne
                                    ? Icons.repeat_one_rounded
                                    : Icons.repeat_rounded,
                                color: player.repeatMode == RepeatModeOption.off
                                    ? const Color(0xFF9EB4AC)
                                    : AppColors.gold,
                              ),
                              tooltip: 'وضع التكرار',
                            ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Volume Slider
                      Row(
                        children: [
                          const Icon(Icons.volume_mute_rounded,
                              color: Color(0xFF9EB4AC), size: 20),
                          Expanded(
                            child: Slider(
                              value: player.volume,
                              onChanged: player.setVolume,
                              activeColor: AppColors.emeraldSoft,
                              inactiveColor: Colors.white.withValues(alpha: 0.14),
                              thumbColor: const Color(0xFFF5F2EA),
                            ),
                          ),
                          const Icon(Icons.volume_up_rounded,
                              color: Color(0xFF9EB4AC), size: 20),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Secondary Pro Feature Toolbar
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (track != null)
                              _toolButton(
                                icon: isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                label: 'مفضلة',
                                active: isFav,
                                onTap: () => library.toggleSurahFavorite(track.surah.id),
                              ),
                            if (track != null)
                              _toolButton(
                                icon: dlItem?.status == DownloadStatus.completed
                                    ? Icons.offline_pin_rounded
                                    : Icons.download_rounded,
                                label: dlItem?.status == DownloadStatus.completed
                                    ? 'منزلة'
                                    : (dlItem?.status == DownloadStatus.downloading
                                        ? '${(dlItem!.progress * 100).round()}%'
                                        : 'تنزيل'),
                                active: dlItem?.status == DownloadStatus.completed,
                                onTap: () {
                                  if (dlItem?.status == DownloadStatus.completed) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('هذه السورة منزلة وجاهزة بدون إنترنت')),
                                    );
                                  } else {
                                    downloads.enqueueDownload(
                                      reciter: track.reciter,
                                      moshaf: track.moshaf,
                                      surah: track.surah,
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('تمت إضافة السورة إلى قائمة التنزيل')),
                                    );
                                  }
                                },
                              ),
                            _toolButton(
                              icon: Icons.bedtime_rounded,
                              label: 'المؤقت',
                              active: player.hasSleepTimer,
                              onTap: () => SleepTimerSheet.show(context),
                            ),
                            if (!player.isRadioMode)
                              _toolButton(
                                icon: Icons.speed_rounded,
                                label: '${player.speed}x',
                                active: player.speed != 1.0,
                                onTap: () => _showSpeedSheet(context, player),
                              ),
                            if (track != null)
                              _toolButton(
                                icon: Icons.repeat_on_rounded,
                                label: 'A–B',
                                active: player.isAbLoopActive,
                                onTap: () => AbLoopSheet.show(context),
                              ),
                            if (track != null)
                              _toolButton(
                                icon: Icons.bookmark_add_rounded,
                                label: 'علامة',
                                onTap: () => _addBookmarkDialog(context, player, library),
                              ),
                            if (track != null)
                              _toolButton(
                                icon: Icons.menu_book_rounded,
                                label: 'الآيات',
                                onTap: () => SurahTextSheet.show(context, track.surah),
                              ),
                            if (track != null)
                              _toolButton(
                                icon: Icons.playlist_add_rounded,
                                label: 'قائمة',
                                onTap: () => PlaylistPickerSheet.show(
                                  context,
                                  PlaylistTrackRef(
                                    reciterId: track.reciter.id,
                                    reciterName: track.reciter.name,
                                    moshafId: track.moshaf.id,
                                    surahId: track.surah.id,
                                    surahName: track.surah.nameAr,
                                  ),
                                ),
                              ),
                            _toolButton(
                              icon: Icons.share_rounded,
                              label: 'مشاركة',
                              onTap: () {
                                final text = track != null
                                    ? 'أستمع الآن إلى ${track.surah.fullArabicTitle} بصوت ${track.reciter.name} عبر تطبيق ${AppConstants.appName}'
                                    : 'أستمع الآن إلى إذاعة ${radio!.name} عبر تطبيق ${AppConstants.appName}';
                                SharePlus.instance.share(ShareParams(text: text));
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(IconData icon, String text, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.goldSoft),
            const SizedBox(width: 5),
            Text(
              text,
              style: const TextStyle(
                color: AppColors.goldSoft,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String label,
    bool active = false,
    required VoidCallback onTap,
  }) {
    final color = active ? AppColors.gold : const Color(0xFFD5E3DD);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSpeedSheet(BuildContext context, AudioPlayerProvider player) {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('سرعة التلاوة', style: Theme.of(ctx).textTheme.headlineSmall),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: speeds.map((s) {
                  final selected = (player.speed - s).abs() < 0.01;
                  return ChoiceChip(
                    label: Text('${s}x'),
                    selected: selected,
                    onSelected: (_) {
                      player.setSpeed(s);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addBookmarkDialog(
    BuildContext context,
    AudioPlayerProvider player,
    LibraryProvider library,
  ) async {
    final track = player.currentTrack;
    if (track == null) return;
    final ctrl = TextEditingController();
    final pos = player.position;
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حفظ علامة مرجعية'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${track.surah.fullArabicTitle} عند الدقيقة ${FormatUtils.formatDuration(pos)}',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(hintText: 'ملاحظة اختيارية (مثال: آية الكرسي)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (note != null) {
      await library.addBookmark(
        reciterId: track.reciter.id,
        reciterName: track.reciter.name,
        moshafId: track.moshaf.id,
        surahId: track.surah.id,
        surahName: track.surah.nameAr,
        position: pos,
        note: note,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حفظ العلامة المرجعية بنجاح')),
        );
      }
    }
  }
}

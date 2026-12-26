import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/audio_player_provider.dart';
import '../screens/player_screen.dart';
import 'audio_visualizer.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    if (!player.hasActiveMedia) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cs = Theme.of(context).colorScheme;
    final track = player.currentTrack;
    final radio = player.currentRadio;

    final title = radio != null ? 'إذاعة ${radio.name}' : track!.surah.fullArabicTitle;
    final subtitle = radio != null ? 'بث إذاعي مباشر' : track!.reciter.name;
    final progress = (!player.isRadioMode && player.duration.inMilliseconds > 0)
        ? (player.position.inMilliseconds / player.duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.of(context).push(
              PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => const PlayerScreen(),
                transitionsBuilder: (_, anim, _, child) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 1),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                    child: child,
                  );
                },
              ),
            );
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [const Color(0xFF1A332D), const Color(0xFF112320)]
                    : [const Color(0xFF0F5132), const Color(0xFF146441)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.gold.withValues(alpha: 0.35),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Center(
                            child: player.isBuffering
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.gold,
                                    ),
                                  )
                                : AudioVisualizer(
                                    isPlaying: player.isPlaying,
                                    color: AppColors.gold,
                                    barCount: 4,
                                    height: 20,
                                    barWidth: 2.8,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFF7F4EC),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14.5,
                                      ),
                                    ),
                                  ),
                                  if (player.isOfflinePlayback) ...[
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.offline_pin_rounded,
                                      size: 15,
                                      color: AppColors.emeraldSoft,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                player.errorMessage ?? subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: player.errorMessage != null
                                      ? AppColors.warning
                                      : const Color(0xFFBFD4CC),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!player.isRadioMode)
                          IconButton(
                            onPressed: player.skipPrevious,
                            icon: const Icon(Icons.skip_next_rounded, color: Color(0xFFF5F2EA)),
                            tooltip: 'السورة السابقة',
                            visualDensity: VisualDensity.compact,
                          ),
                        IconButton(
                          onPressed: player.togglePlayPause,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.gold,
                            foregroundColor: const Color(0xFF1B1402),
                          ),
                          icon: Icon(
                            player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 24,
                          ),
                          tooltip: player.isPlaying ? 'إيقاف مؤقت' : 'تشغيل',
                        ),
                        if (!player.isRadioMode)
                          IconButton(
                            onPressed: player.skipNext,
                            icon: const Icon(Icons.skip_previous_rounded, color: Color(0xFFF5F2EA)),
                            tooltip: 'السورة التالية',
                            visualDensity: VisualDensity.compact,
                          ),
                        if (player.isRadioMode)
                          IconButton(
                            onPressed: player.stop,
                            icon: Icon(Icons.close_rounded, color: cs.onPrimary.withValues(alpha: 0.9)),
                            tooltip: 'إغلاق الإذاعة',
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ),
                  if (!player.isRadioMode)
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 2.8,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.gold),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

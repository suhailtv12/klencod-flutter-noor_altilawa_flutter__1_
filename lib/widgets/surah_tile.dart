import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/download_item.dart';
import '../models/reciter.dart';
import '../models/surah.dart';
import '../providers/audio_player_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import 'audio_visualizer.dart';
import 'geometric_pattern.dart';

class SurahTile extends StatelessWidget {
  final Surah surah;
  final Reciter reciter;
  final Moshaf moshaf;
  final VoidCallback onPlay;

  const SurahTile({
    super.key,
    required this.surah,
    required this.reciter,
    required this.moshaf,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final player = context.watch<AudioPlayerProvider>();
    final downloads = context.watch<DownloadProvider>();
    final library = context.watch<LibraryProvider>();

    final current = player.currentTrack;
    final isCurrent = current != null &&
        current.reciter.id == reciter.id &&
        current.moshaf.id == moshaf.id &&
        current.surah.id == surah.id;

    final dlItem = downloads.getItem(reciter.id, moshaf.id, surah.id);
    final isFav = library.isSurahFavorite(surah.id);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCurrent ? cs.secondary : Theme.of(context).colorScheme.outline.withValues(alpha: 0.7),
          width: isCurrent ? 1.3 : 0.8,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPlay,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              SurahNumberBadge(
                number: surah.id,
                isPlaying: isCurrent,
                accentColor: isCurrent ? cs.secondary : cs.primary,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            surah.fullArabicTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent ? cs.secondary : null,
                                ),
                          ),
                        ),
                        if (isCurrent && player.isPlaying) ...[
                          const SizedBox(width: 8),
                          AudioVisualizer(
                            isPlaying: true,
                            color: cs.secondary,
                            barCount: 3,
                            height: 14,
                            barWidth: 2.3,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: (surah.isMakki ? AppColors.gold : AppColors.emeraldSoft)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            surah.revelationLabel,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: surah.isMakki
                                  ? cs.secondary
                                  : cs.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${surah.ayahCount} آية',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (dlItem?.status == DownloadStatus.completed) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.offline_pin_rounded,
                            size: 14,
                            color: AppColors.emeraldSoft,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => library.toggleSurahFavorite(surah.id),
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? AppColors.gold : cs.onSurface.withValues(alpha: 0.48),
                  size: 21,
                ),
                visualDensity: VisualDensity.compact,
                tooltip: isFav ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
              ),
              _buildDownloadControl(context, downloads, dlItem),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadControl(
    BuildContext context,
    DownloadProvider downloads,
    DownloadItem? item,
  ) {
    final cs = Theme.of(context).colorScheme;
    if (item == null || item.status == DownloadStatus.canceled) {
      return IconButton(
        onPressed: () => downloads.enqueueDownload(
          reciter: reciter,
          moshaf: moshaf,
          surah: surah,
        ),
        icon: Icon(
          Icons.download_for_offline_outlined,
          color: cs.onSurface.withValues(alpha: 0.65),
          size: 23,
        ),
        visualDensity: VisualDensity.compact,
        tooltip: 'تنزيل للاستماع بدون إنترنت',
      );
    }

    switch (item.status) {
      case DownloadStatus.completed:
        return IconButton(
          onPressed: () => _confirmDelete(context, downloads, item.key),
          icon: const Icon(
            Icons.check_circle_rounded,
            color: AppColors.emeraldSoft,
            size: 22,
          ),
          visualDensity: VisualDensity.compact,
          tooltip: 'تم التنزيل (اضغط للحذف)',
        );
      case DownloadStatus.queued:
      case DownloadStatus.downloading:
        return InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => downloads.cancelDownload(item.key),
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              width: 24,
              height: 24,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: item.status == DownloadStatus.queued ? null : item.progress,
                    strokeWidth: 2.4,
                    color: cs.secondary,
                  ),
                  Icon(Icons.close_rounded, size: 12, color: cs.onSurface),
                ],
              ),
            ),
          ),
        );
      case DownloadStatus.failed:
        return IconButton(
          onPressed: () {
            downloads.dismissFailed(item.key);
            downloads.enqueueDownload(
              reciter: reciter,
              moshaf: moshaf,
              surah: surah,
            );
          },
          icon: const Icon(Icons.refresh_rounded, color: AppColors.danger, size: 22),
          visualDensity: VisualDensity.compact,
          tooltip: 'إعادة المحاولة',
        );
      case DownloadStatus.canceled:
        return const SizedBox.shrink();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DownloadProvider downloads,
    String key,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الملف المنزل'),
        content: Text('هل تريد حذف ${surah.fullArabicTitle} بصوت ${reciter.name} من الجهاز؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await downloads.deleteDownload(key);
    }
  }
}

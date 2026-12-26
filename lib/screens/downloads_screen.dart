import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../models/download_item.dart';
import '../providers/audio_player_provider.dart';
import '../providers/download_provider.dart';
import '../providers/quran_data_provider.dart';
import '../widgets/empty_state_view.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final downloads = context.watch<DownloadProvider>();
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();
    final cs = Theme.of(context).colorScheme;

    final active = downloads.activeItems;
    final failed = downloads.failedItems;
    final completed = downloads.completedItems;

    return Scaffold(
      appBar: AppBar(
        title: const Text('التنزيلات بدون إنترنت'),
        actions: [
          if (active.isNotEmpty)
            TextButton(
              onPressed: downloads.cancelAllActive,
              child: const Text('إيقاف الكل', style: TextStyle(color: AppColors.warning)),
            ),
          if (completed.isNotEmpty)
            IconButton(
              onPressed: () => _confirmClearAll(context, downloads),
              icon: const Icon(Icons.delete_sweep_outlined, color: AppColors.danger),
              tooltip: 'حذف جميع التنزيلات',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          // Storage Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.emeraldSoft.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.storage_rounded,
                      color: AppColors.emeraldSoft,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المساحة المستخدمة',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          FormatUtils.formatBytes(downloads.totalDownloadedBytes),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${completed.length} سورة',
                        style: TextStyle(
                          color: cs.secondary,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      if (active.isNotEmpty)
                        Text(
                          '${active.length} جاري التنزيل',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (active.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('قيد التنزيل الآن (${active.length})',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...active.map((item) => _buildActiveTile(context, downloads, item)),
          ],

          if (failed.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('تنزيلات متعثرة (${failed.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.danger)),
            const SizedBox(height: 8),
            ...failed.map((item) => _buildFailedTile(context, downloads, data, item)),
          ],

          const SizedBox(height: 20),
          Text('السور المحفوظة على الجهاز (${completed.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),

          if (completed.isEmpty && active.isEmpty && failed.isEmpty)
            const EmptyStateView(
              icon: Icons.cloud_download_outlined,
              title: 'لا توجد سور منزلة بعد',
              subtitle:
                  'اضغط على أيقونة التنزيل بجانب أي سورة للاستماع إليها في أي وقت بدون إنترنت وبأعلى جودة.',
            )
          else
            ...completed.map((item) => _buildCompletedTile(context, downloads, data, player, item)),
        ],
      ),
    );
  }

  Widget _buildActiveTile(
    BuildContext context,
    DownloadProvider downloads,
    DownloadItem item,
  ) {
    final cs = Theme.of(context).colorScheme;
    final pct = (item.progress * 100).round();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'سورة ${item.surahName} • ${item.reciterName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => downloads.cancelDownload(item.key),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'إلغاء',
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: item.status == DownloadStatus.queued ? null : item.progress,
              borderRadius: BorderRadius.circular(6),
              minHeight: 6,
              color: cs.secondary,
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  item.status == DownloadStatus.queued
                      ? 'في قائمة الانتظار...'
                      : '$pct%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (item.totalBytes > 0)
                  Text(
                    '${FormatUtils.formatBytes(item.receivedBytes)} / ${FormatUtils.formatBytes(item.totalBytes)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailedTile(
    BuildContext context,
    DownloadProvider downloads,
    QuranDataProvider data,
    DownloadItem item,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const Icon(Icons.error_outline_rounded, color: AppColors.danger),
        title: Text('سورة ${item.surahName}'),
        subtitle: Text('${item.reciterName} • ${item.errorMessage ?? 'فشل التحميل'}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () {
                final reciter = data.findReciterById(item.reciterId);
                final surah = data.findSurahById(item.surahId);
                final moshaf = reciter?.findMoshafById(item.moshafId);
                downloads.dismissFailed(item.key);
                if (reciter != null && moshaf != null && surah != null) {
                  downloads.enqueueDownload(
                    reciter: reciter,
                    moshaf: moshaf,
                    surah: surah,
                  );
                }
              },
              icon: const Icon(Icons.refresh_rounded, color: AppColors.gold),
              tooltip: 'إعادة المحاولة',
            ),
            IconButton(
              onPressed: () => downloads.dismissFailed(item.key),
              icon: const Icon(Icons.close_rounded),
              tooltip: 'تجاهل',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedTile(
    BuildContext context,
    DownloadProvider downloads,
    QuranDataProvider data,
    AudioPlayerProvider player,
    DownloadItem item,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.emeraldSoft.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.offline_pin_rounded, color: AppColors.emeraldSoft),
        ),
        title: Text(
          'سورة ${item.surahName}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${item.reciterName} • ${FormatUtils.formatBytes(item.totalBytes)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: () {
          final reciter = data.findReciterById(item.reciterId);
          final surah = data.findSurahById(item.surahId);
          final moshaf = reciter?.findMoshafById(item.moshafId);
          if (reciter != null && moshaf != null && surah != null) {
            player.playSurah(reciter: reciter, moshaf: moshaf, surah: surah);
          }
        },
        trailing: IconButton(
          onPressed: () => downloads.deleteDownload(item.key),
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          tooltip: 'حذف الملف',
        ),
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    DownloadProvider downloads,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف جميع التنزيلات'),
        content: const Text('سيتم حذف جميع السور المنزلة من الجهاز وتحرير المساحة التخزينية.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف الكل'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await downloads.clearAllDownloads();
    }
  }
}

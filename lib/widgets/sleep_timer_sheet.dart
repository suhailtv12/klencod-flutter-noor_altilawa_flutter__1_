import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../providers/audio_player_provider.dart';

class SleepTimerSheet extends StatelessWidget {
  const SleepTimerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const SleepTimerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final cs = Theme.of(context).colorScheme;
    const presets = [5, 10, 15, 30, 45, 60, 90];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.bedtime_rounded, color: cs.secondary),
                const SizedBox(width: 10),
                Text('مؤقت النوم التلقائي', style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                if (player.hasSleepTimer)
                  TextButton(
                    onPressed: () {
                      player.cancelSleepTimer();
                      Navigator.pop(context);
                    },
                    child: const Text('إلغاء المؤقت', style: TextStyle(color: AppColors.danger)),
                  ),
              ],
            ),
            if (player.sleepRemaining != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.secondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.timer_outlined, size: 18, color: cs.secondary),
                    const SizedBox(width: 8),
                    Text(
                      'سيتوقف التشغيل بعد ${FormatUtils.formatDuration(player.sleepRemaining!)}',
                      style: TextStyle(color: cs.secondary, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: presets.map((mins) {
                return ActionChip(
                  avatar: Icon(Icons.schedule_rounded, size: 16, color: cs.secondary),
                  label: Text('$mins دقيقة'),
                  onPressed: () {
                    player.setSleepTimer(Duration(minutes: mins));
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: () {
                player.setStopAfterCurrentSurah();
                Navigator.pop(context);
              },
              icon: Icon(
                player.stopAfterSurah ? Icons.check_circle_rounded : Icons.stop_circle_outlined,
                color: player.stopAfterSurah ? AppColors.emeraldSoft : cs.secondary,
              ),
              label: const Text('إيقاف عند نهاية السورة الحالية'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: cs.secondary.withValues(alpha: 0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

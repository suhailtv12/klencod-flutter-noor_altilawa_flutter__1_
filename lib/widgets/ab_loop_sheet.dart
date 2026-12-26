import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../providers/audio_player_provider.dart';

class AbLoopSheet extends StatelessWidget {
  const AbLoopSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (_) => const AbLoopSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final cs = Theme.of(context).colorScheme;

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
                Icon(Icons.repeat_on_rounded, color: cs.secondary),
                const SizedBox(width: 10),
                Text('تكرار مقطع للحفظ (A–B)', style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'حدد نقطة البداية والنهاية أثناء الاستماع لتكرار المقطع تلقائياً وتسهيل الحفظ والمراجعة.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => player.setLoopStart(),
                    icon: const Icon(Icons.flag_rounded),
                    label: Text(
                      player.loopStart != null
                          ? 'بداية: ${FormatUtils.formatDuration(player.loopStart!)}'
                          : 'تحديد البداية (A)',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: player.loopStart == null ? null : () => player.setLoopEnd(),
                    icon: const Icon(Icons.outlined_flag_rounded),
                    label: Text(
                      player.loopEnd != null
                          ? 'نهاية: ${FormatUtils.formatDuration(player.loopEnd!)}'
                          : 'تحديد النهاية (B)',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (player.loopStart != null || player.loopEnd != null)
              OutlinedButton.icon(
                onPressed: () => player.clearAbLoop(),
                icon: const Icon(Icons.clear_all_rounded, color: AppColors.danger),
                label: const Text('إلغاء التكرار المخصص', style: TextStyle(color: AppColors.danger)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.danger),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

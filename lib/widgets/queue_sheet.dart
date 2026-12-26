import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/audio_player_provider.dart';
import 'audio_visualizer.dart';

class QueueSheet extends StatelessWidget {
  const QueueSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const QueueSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerProvider>();
    final cs = Theme.of(context).colorScheme;
    final queue = player.queue;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      builder: (_, scrollCtrl) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: cs.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Icon(Icons.queue_music_rounded, color: cs.secondary),
                  const SizedBox(width: 10),
                  Text('قائمة الانتظار (${queue.length})',
                      style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: queue.length,
                itemBuilder: (_, index) {
                  final item = queue[index];
                  final isCurrent = index == player.queueIndex;
                  return ListTile(
                    leading: isCurrent
                        ? AudioVisualizer(
                            isPlaying: player.isPlaying,
                            color: cs.secondary,
                            barCount: 3,
                            height: 16,
                          )
                        : Text(
                            '${item.surah.id}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                    title: Text(
                      item.surah.fullArabicTitle,
                      style: TextStyle(
                        fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                        color: isCurrent ? cs.secondary : null,
                      ),
                    ),
                    subtitle: Text(item.reciter.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: isCurrent
                        ? const Icon(Icons.play_arrow_rounded)
                        : IconButton(
                            onPressed: () => player.removeFromQueue(index),
                            icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                            tooltip: 'إزالة من القائمة',
                          ),
                    onTap: () {
                      player.playQueueIndex(index);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

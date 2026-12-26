import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/playlist.dart';
import '../providers/library_provider.dart';

class PlaylistPickerSheet extends StatelessWidget {
  final PlaylistTrackRef track;

  const PlaylistPickerSheet({super.key, required this.track});

  static Future<void> show(BuildContext context, PlaylistTrackRef track) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlaylistPickerSheet(track: track),
    );
  }

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final cs = Theme.of(context).colorScheme;
    final playlists = library.playlists;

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
                Icon(Icons.playlist_add_rounded, color: cs.secondary),
                const SizedBox(width: 10),
                Text('إضافة إلى قائمة تشغيل', style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
            const SizedBox(height: 12),
            if (playlists.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'لا توجد قوائم تشغيل بعد، أنشئ قائمة جديدة لإضافة سورة ${track.surahName}.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: playlists.length,
                  itemBuilder: (_, i) {
                    final pl = playlists[i];
                    return ListTile(
                      leading: Icon(Icons.queue_music_rounded, color: cs.secondary),
                      title: Text(pl.name),
                      subtitle: Text('${pl.tracks.length} سورة'),
                      onTap: () async {
                        await library.addTrackToPlaylist(pl.id, track);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('تمت الإضافة إلى قائمة "${pl.name}"')),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _createAndAdd(context, library),
              icon: const Icon(Icons.add_rounded),
              label: const Text('إنشاء قائمة تشغيل جديدة'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createAndAdd(BuildContext context, LibraryProvider library) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('قائمة تشغيل جديدة'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثال: سورة الكهف يوم الجمعة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('إنشاء وإضافة'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final pl = await library.createPlaylist(name);
      await library.addTrackToPlaylist(pl.id, track);
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم إنشاء "${pl.name}" وإضافة السورة')),
        );
      }
    }
  }
}

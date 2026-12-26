import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format_utils.dart';
import '../models/playlist.dart';
import '../providers/audio_player_provider.dart';
import '../providers/library_provider.dart';
import '../providers/quran_data_provider.dart';
import '../widgets/empty_state_view.dart';
import 'reciter_detail_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مكتبتي'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(icon: Icon(Icons.favorite_rounded), text: 'المفضلة'),
              Tab(icon: Icon(Icons.queue_music_rounded), text: 'القوائم'),
              Tab(icon: Icon(Icons.bookmark_rounded), text: 'العلامات'),
              Tab(icon: Icon(Icons.history_rounded), text: 'السجل'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _FavoritesTab(),
            _PlaylistsTab(),
            _BookmarksTab(),
            _HistoryTab(),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();

    final favSurahs = data.surahs
        .where((s) => library.isSurahFavorite(s.id))
        .toList();
    final favReciters = data.reciters
        .where((r) => library.isReciterFavorite(r.id))
        .toList();

    if (favSurahs.isEmpty && favReciters.isEmpty) {
      return const EmptyStateView(
        icon: Icons.favorite_border_rounded,
        title: 'المفضلة فارغة حالياً',
        subtitle: 'اضغط على أيقونة القلب بجانب السور أو النجمة بجانب القراء لإضافتها هنا.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        if (favReciters.isNotEmpty) ...[
          Text('القراء المفضلون (${favReciters.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...favReciters.map((r) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.emeraldDeep,
                    child: Icon(Icons.star_rounded, color: AppColors.gold),
                  ),
                  title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${r.moshaf.length} مصحف متاح'),
                  trailing: const Icon(Icons.chevron_left_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ReciterDetailScreen(reciter: r),
                    ),
                  ),
                ),
              )),
          const SizedBox(height: 16),
        ],
        if (favSurahs.isNotEmpty) ...[
          Text('السور المفضلة (${favSurahs.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...favSurahs.map((s) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.gold.withValues(alpha: 0.16),
                    child: Text(
                      '${s.id}',
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  title: Text(s.fullArabicTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${s.revelationLabel} • ${s.ayahCount} آية'),
                  trailing: IconButton(
                    onPressed: () => library.toggleSurahFavorite(s.id),
                    icon: const Icon(Icons.favorite_rounded, color: AppColors.gold),
                  ),
                  onTap: () {
                    final r = data.selectedReciter;
                    final m = data.selectedMoshaf;
                    if (r != null && m != null) {
                      player.playSurah(reciter: r, moshaf: m, surah: s);
                    }
                  },
                ),
              )),
        ],
      ],
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  const _PlaylistsTab();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createPlaylist(context, library),
        icon: const Icon(Icons.add_rounded),
        label: const Text('قائمة جديدة'),
      ),
      body: library.playlists.isEmpty
          ? const EmptyStateView(
              icon: Icons.queue_music_rounded,
              title: 'لا توجد قوائم تشغيل',
              subtitle: 'أنشئ قوائم مخصصة مثل "تلاوات قبل النوم" أو "مراجعة جزء عم".',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
              itemCount: library.playlists.length,
              itemBuilder: (_, index) {
                final pl = library.playlists[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ExpansionTile(
                    leading: const Icon(Icons.queue_music_rounded, color: AppColors.gold),
                    title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${pl.tracks.length} تلاوة'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (pl.tracks.isNotEmpty)
                          IconButton(
                            onPressed: () => _playPlaylist(pl, data, player),
                            icon: const Icon(Icons.play_circle_fill_rounded, color: AppColors.gold),
                            tooltip: 'تشغيل القائمة',
                          ),
                        IconButton(
                          onPressed: () => library.deletePlaylist(pl.id),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                          tooltip: 'حذف القائمة',
                        ),
                      ],
                    ),
                    children: [
                      if (pl.tracks.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: Text('أضف سوراً من شاشة المشغل الصوتي.'),
                        )
                      else
                        ...pl.tracks.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final tr = entry.value;
                          return ListTile(
                            title: Text('سورة ${tr.surahName}'),
                            subtitle: Text(tr.reciterName),
                            trailing: IconButton(
                              onPressed: () => library.removeTrackFromPlaylist(pl.id, idx),
                              icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                            ),
                            onTap: () {
                              final r = data.findReciterById(tr.reciterId);
                              final s = data.findSurahById(tr.surahId);
                              final m = r?.findMoshafById(tr.moshafId);
                              if (r != null && m != null && s != null) {
                                player.playSurah(reciter: r, moshaf: m, surah: s);
                              }
                            },
                          );
                        }),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _playPlaylist(
    QuranPlaylist pl,
    QuranDataProvider data,
    AudioPlayerProvider player,
  ) {
    final queue = <QueueTrack>[];
    for (final t in pl.tracks) {
      final r = data.findReciterById(t.reciterId);
      final s = data.findSurahById(t.surahId);
      final m = r?.findMoshafById(t.moshafId);
      if (r != null && m != null && s != null) {
        queue.add(QueueTrack(reciter: r, moshaf: m, surah: s));
      }
    }
    if (queue.isNotEmpty) {
      final first = queue.first;
      player.playSurah(
        reciter: first.reciter,
        moshaf: first.moshaf,
        surah: first.surah,
        customQueue: queue,
      );
    }
  }

  Future<void> _createPlaylist(BuildContext context, LibraryProvider library) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('قائمة تشغيل جديدة'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثال: تلاوات خاشعة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('إنشاء'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await library.createPlaylist(name);
    }
  }
}

class _BookmarksTab extends StatelessWidget {
  const _BookmarksTab();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();

    if (library.bookmarks.isEmpty) {
      return const EmptyStateView(
        icon: Icons.bookmark_border_rounded,
        title: 'لا توجد علامات مرجعية',
        subtitle: 'احفظ أي لحظة أثناء التلاوة من المشغل الصوتي للرجوع إليها بضغطة واحدة.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      itemCount: library.bookmarks.length,
      itemBuilder: (_, index) {
        final bm = library.bookmarks[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const Icon(Icons.bookmark_rounded, color: AppColors.gold),
            title: Text(
              'سورة ${bm.surahName} • ${FormatUtils.formatDuration(bm.position)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              bm.note.isNotEmpty ? '${bm.reciterName} — ${bm.note}' : bm.reciterName,
            ),
            trailing: IconButton(
              onPressed: () => library.removeBookmark(bm.id),
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            ),
            onTap: () {
              final r = data.findReciterById(bm.reciterId);
              final s = data.findSurahById(bm.surahId);
              final m = r?.findMoshafById(bm.moshafId);
              if (r != null && m != null && s != null) {
                player.playSurah(
                  reciter: r,
                  moshaf: m,
                  surah: s,
                  initialPosition: bm.position,
                );
              }
            },
          ),
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();

    if (library.history.isEmpty) {
      return const EmptyStateView(
        icon: Icons.history_rounded,
        title: 'سجل الاستماع فارغ',
        subtitle: 'ستظهر هنا آخر السور التي استمعت إليها مع إحصائياتك اليومية.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _statCol(context, 'إجمالي الاستماع',
                    FormatUtils.formatListeningTime(library.totalListeningSeconds)),
                _statCol(context, 'السور المكتملة', '${library.completedSurahs.length}/114'),
                _statCol(context, 'أيام متواصلة', '${library.streakDays}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Text('آخر التلاوات', style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            TextButton(
              onPressed: library.clearHistory,
              child: const Text('مسح السجل', style: TextStyle(color: AppColors.danger)),
            ),
          ],
        ),
        ...library.history.map((h) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline_rounded, color: AppColors.emeraldSoft),
                title: Text('سورة ${h.surahName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(h.reciterName),
                onTap: () {
                  final r = data.findReciterById(h.reciterId);
                  final s = data.findSurahById(h.surahId);
                  final m = r?.findMoshafById(h.moshafId);
                  if (r != null && m != null && s != null) {
                    player.playSurah(reciter: r, moshaf: m, surah: s);
                  }
                },
              ),
            )),
      ],
    );
  }

  Widget _statCol(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.gold,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

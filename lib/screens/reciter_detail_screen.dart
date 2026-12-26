import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/arabic_utils.dart';
import '../models/reciter.dart';
import '../providers/audio_player_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import '../providers/quran_data_provider.dart';
import '../widgets/surah_tile.dart';

class ReciterDetailScreen extends StatefulWidget {
  final Reciter reciter;

  const ReciterDetailScreen({super.key, required this.reciter});

  @override
  State<ReciterDetailScreen> createState() => _ReciterDetailScreenState();
}

class _ReciterDetailScreenState extends State<ReciterDetailScreen> {
  late Moshaf _selectedMoshaf;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedMoshaf = widget.reciter.defaultMoshaf ?? widget.reciter.moshaf.first;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();
    final downloads = context.watch<DownloadProvider>();
    final library = context.watch<LibraryProvider>();
    final cs = Theme.of(context).colorScheme;

    final isFav = library.isReciterFavorite(widget.reciter.id);
    final isDefault = data.selectedReciter?.id == widget.reciter.id &&
        data.selectedMoshaf?.id == _selectedMoshaf.id;

    final availableSurahs = data.surahs.where((s) {
      if (!_selectedMoshaf.hasSurah(s.id)) return false;
      if (_query.isNotEmpty) {
        return ArabicUtils.matches(s.nameAr, _query) || '${s.id}' == _query.trim();
      }
      return true;
    }).toList();

    final downloadedCount =
        downloads.countCompletedForReciter(widget.reciter.id, _selectedMoshaf.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reciter.name),
        actions: [
          IconButton(
            onPressed: () => library.toggleReciterFavorite(widget.reciter.id),
            icon: Icon(
              isFav ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFav ? AppColors.gold : null,
            ),
            tooltip: 'تفضيل القارئ',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedMoshaf.name,
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_selectedMoshaf.surahTotal} سورة متاحة • $downloadedCount منزلة على الجهاز',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            if (!isDefault)
                              TextButton.icon(
                                onPressed: () async {
                                  await data.selectReciter(
                                    widget.reciter,
                                    moshaf: _selectedMoshaf,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'تم تعيين ${widget.reciter.name} كقارئ افتراضي',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                                label: const Text('تعيين افتراضي'),
                              ),
                          ],
                        ),
                        if (widget.reciter.moshaf.length > 1) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 36,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: widget.reciter.moshaf.map((m) {
                                final selected = m.id == _selectedMoshaf.id;
                                return Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: ChoiceChip(
                                    label: Text(ArabicUtils.shortRiwaya(m.name)),
                                    selected: selected,
                                    onSelected: (_) => setState(() => _selectedMoshaf = m),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: availableSurahs.isEmpty
                                    ? null
                                    : () => player.playSurah(
                                          reciter: widget.reciter,
                                          moshaf: _selectedMoshaf,
                                          surah: availableSurahs.first,
                                        ),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('تشغيل الكل'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _confirmBatchDownload(
                                  context,
                                  downloads,
                                  data,
                                ),
                                icon: Icon(Icons.download_rounded, color: cs.secondary),
                                label: Text(
                                  'تنزيل الكل',
                                  style: TextStyle(color: cs.secondary),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: cs.secondary.withValues(alpha: 0.5)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث في سور هذا القارئ...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.clear_rounded),
                          )
                        : null,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
              itemCount: availableSurahs.length,
              itemBuilder: (_, index) {
                final surah = availableSurahs[index];
                return SurahTile(
                  surah: surah,
                  reciter: widget.reciter,
                  moshaf: _selectedMoshaf,
                  onPlay: () => player.playSurah(
                    reciter: widget.reciter,
                    moshaf: _selectedMoshaf,
                    surah: surah,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmBatchDownload(
    BuildContext context,
    DownloadProvider downloads,
    QuranDataProvider data,
  ) async {
    final remaining = data.surahs
        .where((s) =>
            _selectedMoshaf.hasSurah(s.id) &&
            !downloads.isDownloaded(widget.reciter.id, _selectedMoshaf.id, s.id))
        .toList();
    if (remaining.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('جميع سور هذا المصحف منزلة بالفعل!')),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تنزيل جميع السور'),
        content: Text(
          'سيتم إضافة ${remaining.length} سورة بصوت ${widget.reciter.name} إلى قائمة التنزيل للاستماع بدون إنترنت.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('بدء التنزيل'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      final count = await downloads.enqueueBatch(
        reciter: widget.reciter,
        moshaf: _selectedMoshaf,
        surahs: remaining,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إضافة $count سورة إلى قائمة التنزيل')),
        );
      }
    }
  }
}

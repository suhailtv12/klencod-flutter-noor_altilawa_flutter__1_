import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/arabic_utils.dart';
import '../core/utils/format_utils.dart';
import '../providers/audio_player_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import '../providers/quran_data_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/geometric_pattern.dart';
import '../widgets/surah_tile.dart';
import 'api_manager_screen.dart';
import 'reciters_screen.dart';
import 'settings_screen.dart';

enum _SurahFilter { all, makki, madani, favorites, downloaded }

class HomeScreen extends StatefulWidget {
  final VoidCallback? onOpenReciters;

  const HomeScreen({super.key, this.onOpenReciters});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  _SurahFilter _filter = _SurahFilter.all;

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
    final settings = context.watch<SettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final reciter = data.selectedReciter;
    final moshaf = data.selectedMoshaf;

    final filteredSurahs = data.surahs.where((s) {
      if (moshaf != null && !moshaf.hasSurah(s.id)) return false;
      if (_query.isNotEmpty) {
        final matchAr = ArabicUtils.matches(s.nameAr, _query);
        final matchEn = s.nameEn.toLowerCase().contains(_query.toLowerCase());
        final matchId = '${s.id}' == _query.trim();
        if (!matchAr && !matchEn && !matchId) return false;
      }
      switch (_filter) {
        case _SurahFilter.makki:
          return s.isMakki;
        case _SurahFilter.madani:
          return !s.isMakki;
        case _SurahFilter.favorites:
          return library.isSurahFavorite(s.id);
        case _SurahFilter.downloaded:
          if (reciter == null || moshaf == null) return false;
          return downloads.isDownloaded(reciter.id, moshaf.id, s.id);
        case _SurahFilter.all:
          return true;
      }
    }).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            pinned: true,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.emerald, AppColors.emeraldDeep],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
                  ),
                  child: const Icon(Icons.mosque_rounded, color: AppColors.gold, size: 20),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppConstants.appName, style: Theme.of(context).textTheme.titleLarge),
                    Text(
                      settings.offlineOnly
                          ? 'وضع بدون إنترنت مفعّل'
                          : (data.isOnline ? 'متصل • جميع الخوادم جاهزة' : 'غير متصل بالإنترنت'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 10.5,
                            color: data.isOnline && !settings.offlineOnly
                                ? AppColors.emeraldSoft
                                : AppColors.warning,
                          ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const ApiManagerScreen()),
                ),
                icon: const Icon(Icons.hub_outlined),
                tooltip: 'إدارة مفاتيح API والخوادم',
              ),
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                ),
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'الإعدادات',
              ),
            ],
          ),

          // Hero Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF194238), const Color(0xFF0E2620)]
                        : [const Color(0xFF0F5132), const Color(0xFF166F47)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: GeometricPatternPainter(
                            color: AppColors.gold.withValues(alpha: 0.1),
                            cellSize: 46,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
                                  ),
                                  child: const Text(
                                    'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
                                    style: TextStyle(
                                      color: AppColors.goldSoft,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                if (library.streakDays > 0)
                                  Row(
                                    children: [
                                      const Icon(Icons.local_fire_department_rounded,
                                          size: 16, color: AppColors.gold),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${library.streakDays} يوم',
                                        style: const TextStyle(
                                          color: Color(0xFFF5F2EA),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            if (reciter != null) ...[
                              Text(
                                'القارئ الحالي',
                                style: TextStyle(
                                  color: const Color(0xFFBFD4CC).withValues(alpha: 0.9),
                                  fontSize: 11.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      reciter.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFF8F4EB),
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () {
                                      if (widget.onOpenReciters != null) {
                                        widget.onOpenReciters!();
                                      } else {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                              builder: (_) => const RecitersScreen()),
                                        );
                                      }
                                    },
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.goldSoft,
                                      backgroundColor: Colors.black.withValues(alpha: 0.2),
                                    ),
                                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                                    label: const Text('تغيير'),
                                  ),
                                ],
                              ),
                              if (moshaf != null)
                                Text(
                                  '${ArabicUtils.shortRiwaya(moshaf.name)} • ${moshaf.surahTotal} سورة',
                                  style: const TextStyle(
                                    color: Color(0xFFB5CEC5),
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                            const SizedBox(height: 14),
                            // Resume button + Quick stats
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      if (player.lastSession != null) {
                                        player.resumeLastSession();
                                      } else if (reciter != null &&
                                          moshaf != null &&
                                          data.surahs.isNotEmpty) {
                                        player.playSurah(
                                          reciter: reciter,
                                          moshaf: moshaf,
                                          surah: data.surahs.first,
                                        );
                                      }
                                    },
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.gold,
                                      foregroundColor: const Color(0xFF1B1402),
                                      padding: const EdgeInsets.symmetric(vertical: 11),
                                    ),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(
                                      player.lastSession != null
                                          ? 'استئناف: ${player.lastSession!['surahName']}'
                                          : 'ابدأ بسورة الفاتحة',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.headphones_rounded,
                                          size: 16, color: AppColors.goldSoft),
                                      const SizedBox(width: 6),
                                      Text(
                                        FormatUtils.formatListeningTime(
                                          library.totalListeningSeconds,
                                        ),
                                        style: const TextStyle(
                                          color: Color(0xFFF5F2EA),
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Quick Metrics Strip
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _miniStat(
                      context,
                      Icons.people_alt_rounded,
                      '${data.reciters.length}+',
                      'قارئ',
                      cs.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _miniStat(
                      context,
                      Icons.offline_pin_rounded,
                      '${downloads.completedItems.length}',
                      'سورة منزلة',
                      AppColors.emeraldSoft,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _miniStat(
                      context,
                      Icons.verified_rounded,
                      '${library.completedSurahs.length}/114',
                      'مكتملة',
                      cs.secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search + Filters
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن سورة بالاسم أو الرقم...',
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
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _filterChip('الكل (${data.surahs.length})', _SurahFilter.all),
                        _filterChip('مكية', _SurahFilter.makki),
                        _filterChip('مدنية', _SurahFilter.madani),
                        _filterChip('المفضلة', _SurahFilter.favorites),
                        _filterChip('منزلة', _SurahFilter.downloaded),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Surahs List
          if (data.loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (reciter == null || moshaf == null)
            const SliverFillRemaining(
              child: EmptyStateView(
                icon: Icons.person_search_rounded,
                title: 'لا يوجد قارئ محدد',
                subtitle: 'اختر قارئاً من قائمة القراء لبدء الاستماع وتنزيل السور.',
              ),
            )
          else if (filteredSurahs.isEmpty)
            const SliverFillRemaining(
              child: EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'لا توجد سور مطابقة',
                subtitle: 'جرّب تغيير كلمة البحث أو الفلتر المختار.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
              sliver: SliverList.builder(
                itemCount: filteredSurahs.length,
                itemBuilder: (_, index) {
                  final surah = filteredSurahs[index];
                  return SurahTile(
                    surah: surah,
                    reciter: reciter,
                    moshaf: moshaf,
                    onPlay: () => player.playSurah(
                      reciter: reciter,
                      moshaf: moshaf,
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

  Widget _miniStat(
    BuildContext context,
    IconData icon,
    String value,
    String label,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, _SurahFilter value) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }
}

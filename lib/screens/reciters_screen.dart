import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/utils/arabic_utils.dart';
import '../providers/library_provider.dart';
import '../providers/quran_data_provider.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/reciter_card.dart';
import 'reciter_detail_screen.dart';

class RecitersScreen extends StatefulWidget {
  const RecitersScreen({super.key});

  @override
  State<RecitersScreen> createState() => _RecitersScreenState();
}

class _RecitersScreenState extends State<RecitersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  bool _favoritesOnly = false;
  String _riwayaFilter = 'الكل';

  static const _riwayaOptions = ['الكل', 'حفص', 'ورش', 'قالون', 'المجود', 'المعلم'];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<QuranDataProvider>();
    final library = context.watch<LibraryProvider>();

    final filtered = data.reciters.where((r) {
      if (_favoritesOnly && !library.isReciterFavorite(r.id)) return false;
      if (_query.isNotEmpty && !ArabicUtils.matches(r.name, _query)) return false;
      if (_riwayaFilter != 'الكل') {
        final hasMatch = r.moshaf.any((m) => m.name.contains(_riwayaFilter));
        if (!hasMatch) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('القراء (${filtered.length})'),
        actions: [
          IconButton(
            onPressed: data.refreshing ? null : () => data.refreshReciters(),
            icon: data.refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
            tooltip: 'تحديث قائمة القراء من الخوادم',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن قارئ (مثال: العفاسي، الحصري، المنشاوي)...',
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
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FilterChip(
                          avatar: Icon(
                            _favoritesOnly ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 16,
                          ),
                          label: const Text('المفضلة'),
                          selected: _favoritesOnly,
                          onSelected: (v) => setState(() => _favoritesOnly = v),
                        ),
                      ),
                      ..._riwayaOptions.map((rw) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: ChoiceChip(
                            label: Text(rw),
                            selected: _riwayaFilter == rw,
                            onSelected: (_) => setState(() => _riwayaFilter = rw),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const EmptyStateView(
                    icon: Icons.person_off_rounded,
                    title: 'لم يتم العثور على قراء',
                    subtitle: 'جرّب تغيير البحث أو إزالة الفلاتر المختارة.',
                  )
                : RefreshIndicator(
                    onRefresh: () => data.refreshReciters(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 120),
                      itemCount: filtered.length,
                      itemBuilder: (_, index) {
                        final reciter = filtered[index];
                        final selected = data.selectedReciter?.id == reciter.id;
                        return ReciterCard(
                          reciter: reciter,
                          isSelected: selected,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => ReciterDetailScreen(reciter: reciter),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

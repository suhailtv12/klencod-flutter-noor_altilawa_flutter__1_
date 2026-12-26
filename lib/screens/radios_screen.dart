import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/arabic_utils.dart';
import '../providers/audio_player_provider.dart';
import '../providers/quran_data_provider.dart';
import '../widgets/audio_visualizer.dart';
import '../widgets/empty_state_view.dart';

class RadiosScreen extends StatefulWidget {
  const RadiosScreen({super.key});

  @override
  State<RadiosScreen> createState() => _RadiosScreenState();
}

class _RadiosScreenState extends State<RadiosScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<QuranDataProvider>();
    final player = context.watch<AudioPlayerProvider>();

    final radios = data.radios
        .where((r) => _query.isEmpty || ArabicUtils.matches(r.name, _query))
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('الإذاعات المباشرة (${radios.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'ابحث عن إذاعة قارئ...',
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
          ),
          Expanded(
            child: radios.isEmpty
                ? const EmptyStateView(
                    icon: Icons.radio_rounded,
                    title: 'لا توجد إذاعات متاحة',
                    subtitle: 'تحقق من الاتصال بالإنترنت لتشغيل إذاعات القرآن المباشرة.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                    itemCount: radios.length,
                    itemBuilder: (_, index) {
                      final radio = radios[index];
                      final isCurrent = player.currentRadio?.id == radio.id;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isCurrent
                                ? AppColors.gold
                                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.7),
                            width: isCurrent ? 1.3 : 0.8,
                          ),
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isCurrent
                                  ? AppColors.gold.withValues(alpha: 0.2)
                                  : AppColors.emerald.withValues(alpha: 0.16),
                            ),
                            child: Center(
                              child: isCurrent && player.isPlaying
                                  ? const AudioVisualizer(
                                      isPlaying: true,
                                      color: AppColors.gold,
                                      barCount: 3,
                                      height: 16,
                                    )
                                  : Icon(
                                      Icons.radio_rounded,
                                      color: isCurrent ? AppColors.gold : AppColors.emeraldSoft,
                                    ),
                            ),
                          ),
                          title: Text(
                            radio.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: isCurrent ? AppColors.gold : null,
                            ),
                          ),
                          subtitle: const Text('بث إذاعي متواصل على مدار الساعة'),
                          trailing: IconButton(
                            onPressed: () {
                              if (isCurrent) {
                                player.togglePlayPause();
                              } else {
                                player.playRadio(radio);
                              }
                            },
                            icon: Icon(
                              isCurrent && player.isPlaying
                                  ? Icons.pause_circle_filled_rounded
                                  : Icons.play_circle_fill_rounded,
                              color: isCurrent ? AppColors.gold : AppColors.emeraldSoft,
                              size: 32,
                            ),
                          ),
                          onTap: () => player.playRadio(radio),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

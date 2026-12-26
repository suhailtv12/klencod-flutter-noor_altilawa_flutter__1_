import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/history_entry.dart';
import '../models/surah.dart';
import '../providers/quran_data_provider.dart';

class SurahTextSheet extends StatefulWidget {
  final Surah surah;

  const SurahTextSheet({super.key, required this.surah});

  static Future<void> show(BuildContext context, Surah surah) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SurahTextSheet(surah: surah),
    );
  }

  @override
  State<SurahTextSheet> createState() => _SurahTextSheetState();
}

class _SurahTextSheetState extends State<SurahTextSheet> {
  late Future<List<AyahTextItem>> _future;
  double _fontSize = 22;

  @override
  void initState() {
    super.initState();
    _future = context.read<QuranDataProvider>().getSurahText(widget.surah.id);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.95,
      minChildSize: 0.5,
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
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
              child: Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: cs.secondary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.surah.fullArabicTitle,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(16, 36)),
                    icon: const Icon(Icons.text_decrease_rounded),
                    tooltip: 'تصغير الخط',
                  ),
                  IconButton(
                    onPressed: () => setState(() => _fontSize = (_fontSize + 2).clamp(16, 36)),
                    icon: const Icon(Icons.text_increase_rounded),
                    tooltip: 'تكبير الخط',
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: FutureBuilder<List<AyahTextItem>>(
                future: _future,
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snap.hasError || (snap.data ?? []).isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.wifi_off_rounded, size: 42, color: cs.secondary),
                            const SizedBox(height: 12),
                            const Text('تعذر تحميل نص السورة، تحقق من الاتصال بالإنترنت'),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () => setState(() {
                                _future = context
                                    .read<QuranDataProvider>()
                                    .getSurahText(widget.surah.id);
                              }),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final ayahs = snap.data!;
                  final textStyle = _safeAmiri(_fontSize, cs.onSurface);
                  return ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: [
                      if (widget.surah.id != 1 && widget.surah.id != 9)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Text(
                            'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                            textAlign: TextAlign.center,
                            style: textStyle.copyWith(
                              fontSize: _fontSize + 2,
                              color: cs.secondary,
                            ),
                          ),
                        ),
                      SelectableText.rich(
                        TextSpan(
                          children: [
                            for (final a in ayahs) ...[
                              TextSpan(text: '${a.text} '),
                              TextSpan(
                                text: '﴿${a.numberInSurah}﴾ ',
                                style: textStyle.copyWith(
                                  fontSize: _fontSize * 0.8,
                                  color: cs.secondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                        textAlign: TextAlign.justify,
                        style: textStyle,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  TextStyle _safeAmiri(double size, Color color) {
    try {
      return GoogleFonts.amiri(fontSize: size, height: 2.05, color: color);
    } catch (_) {
      return TextStyle(fontSize: size, height: 2.05, color: color);
    }
  }
}

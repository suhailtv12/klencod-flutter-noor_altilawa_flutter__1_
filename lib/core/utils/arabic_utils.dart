class ArabicUtils {
  ArabicUtils._();

  static final RegExp _tashkeelRegex = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640]',
  );

  /// Normalizes Arabic text for forgiving search matching.
  static String normalize(String input) {
    return input
        .replaceAll(_tashkeelRegex, '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .trim()
        .toLowerCase();
  }

  /// Checks whether [source] matches [query] using normalized Arabic comparison.
  static bool matches(String source, String query) {
    final q = normalize(query);
    if (q.isEmpty) return true;
    return normalize(source).contains(q);
  }

  /// Extracts a short riwaya label from a moshaf name.
  static String shortRiwaya(String fullName) {
    if (fullName.contains('المعلم')) return 'المعلم';
    if (fullName.contains('المجود')) return 'المجود';
    if (fullName.contains('ورش')) return 'ورش عن نافع';
    if (fullName.contains('قالون')) return 'قالون عن نافع';
    if (fullName.contains('الدوري')) return 'الدوري';
    if (fullName.contains('شعبة')) return 'شعبة';
    if (fullName.contains('حفص')) return 'حفص عن عاصم';
    return fullName.split('-').first.trim();
  }
}

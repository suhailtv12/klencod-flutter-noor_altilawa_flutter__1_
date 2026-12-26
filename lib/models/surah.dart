class Surah {
  final int id;
  final String nameAr;
  final String nameEn;
  final String translationEn;
  final int ayahCount;
  final bool isMakki;
  final int startPage;
  final int endPage;

  const Surah({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.translationEn = '',
    required this.ayahCount,
    required this.isMakki,
    this.startPage = 1,
    this.endPage = 1,
  });

  String get revelationLabel => isMakki ? 'مكية' : 'مدنية';
  String get fullArabicTitle => 'سورة $nameAr';
  String get code => id.toString().padLeft(3, '0');

  factory Surah.fromJson(Map<String, dynamic> json) => Surah(
        id: json['id'] as int,
        nameAr: (json['nameAr'] ?? json['name'] ?? '').toString(),
        nameEn: (json['nameEn'] ?? json['englishName'] ?? '').toString(),
        translationEn: (json['translationEn'] ?? json['englishNameTranslation'] ?? '').toString(),
        ayahCount: (json['ayahCount'] ?? json['numberOfAyahs'] ?? 0) as int,
        isMakki: json['isMakki'] is bool
            ? json['isMakki'] as bool
            : (json['makkia'] == 1 ||
                json['revelationType'] == 'Meccan' ||
                json['revelation_place'] == 'makkah'),
        startPage: (json['startPage'] ?? json['start_page'] ?? 1) as int,
        endPage: (json['endPage'] ?? json['end_page'] ?? 1) as int,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'translationEn': translationEn,
        'ayahCount': ayahCount,
        'isMakki': isMakki,
        'startPage': startPage,
        'endPage': endPage,
      };
}

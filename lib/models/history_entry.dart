class HistoryEntry {
  final int reciterId;
  final String reciterName;
  final int moshafId;
  final int surahId;
  final String surahName;
  final int positionMs;
  final DateTime playedAt;

  const HistoryEntry({
    required this.reciterId,
    required this.reciterName,
    required this.moshafId,
    required this.surahId,
    required this.surahName,
    this.positionMs = 0,
    required this.playedAt,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        reciterId: json['reciterId'] as int,
        reciterName: json['reciterName'] as String,
        moshafId: json['moshafId'] as int,
        surahId: json['surahId'] as int,
        surahName: json['surahName'] as String,
        positionMs: (json['positionMs'] ?? 0) as int,
        playedAt: DateTime.tryParse(json['playedAt'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'reciterId': reciterId,
        'reciterName': reciterName,
        'moshafId': moshafId,
        'surahId': surahId,
        'surahName': surahName,
        'positionMs': positionMs,
        'playedAt': playedAt.toIso8601String(),
      };
}

class AyahTextItem {
  final int numberInSurah;
  final String text;

  const AyahTextItem({required this.numberInSurah, required this.text});

  factory AyahTextItem.fromJson(Map<String, dynamic> json) => AyahTextItem(
        numberInSurah: (json['numberInSurah'] ?? json['number'] ?? 1) as int,
        text: (json['text'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'numberInSurah': numberInSurah,
        'text': text,
      };
}

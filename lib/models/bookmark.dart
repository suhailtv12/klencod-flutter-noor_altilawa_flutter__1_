class AudioBookmark {
  final String id;
  final int reciterId;
  final String reciterName;
  final int moshafId;
  final int surahId;
  final String surahName;
  final int positionMs;
  final String note;
  final DateTime createdAt;

  const AudioBookmark({
    required this.id,
    required this.reciterId,
    required this.reciterName,
    required this.moshafId,
    required this.surahId,
    required this.surahName,
    required this.positionMs,
    this.note = '',
    required this.createdAt,
  });

  Duration get position => Duration(milliseconds: positionMs);

  factory AudioBookmark.fromJson(Map<String, dynamic> json) => AudioBookmark(
        id: json['id'] as String,
        reciterId: json['reciterId'] as int,
        reciterName: json['reciterName'] as String,
        moshafId: json['moshafId'] as int,
        surahId: json['surahId'] as int,
        surahName: json['surahName'] as String,
        positionMs: json['positionMs'] as int,
        note: (json['note'] ?? '').toString(),
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'reciterId': reciterId,
        'reciterName': reciterName,
        'moshafId': moshafId,
        'surahId': surahId,
        'surahName': surahName,
        'positionMs': positionMs,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
      };
}

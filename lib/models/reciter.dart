import '../core/utils/format_utils.dart';

class Moshaf {
  final int id;
  final String name;
  final String server;
  final List<String> backupServers;
  final int surahTotal;
  final List<int> availableSurahs;

  const Moshaf({
    required this.id,
    required this.name,
    required this.server,
    this.backupServers = const [],
    required this.surahTotal,
    required this.availableSurahs,
  });

  String get normalizedServer => server.endsWith('/') ? server : '$server/';

  /// Returns all prioritized streaming URLs (primary + backup CDN mirrors) for [surahId].
  List<String> buildAudioUrls(int surahId) {
    final file = '${FormatUtils.surahFileCode(surahId)}.mp3';
    final urls = <String>['$normalizedServer$file'];
    for (final backup in backupServers) {
      final norm = backup.endsWith('/') ? backup : '$backup/';
      final candidate = '$norm$file';
      if (!urls.contains(candidate)) {
        urls.add(candidate);
      }
    }
    return urls;
  }

  bool hasSurah(int surahId) =>
      availableSurahs.isEmpty || availableSurahs.contains(surahId);

  factory Moshaf.fromJson(Map<String, dynamic> json) {
    final rawList = json['surahList'] ?? json['surah_list'] ?? '';
    final parsedSurahs = <int>[];
    if (rawList is String && rawList.trim().isNotEmpty) {
      for (final part in rawList.split(',')) {
        final v = int.tryParse(part.trim());
        if (v != null) parsedSurahs.add(v);
      }
    } else if (rawList is List) {
      for (final item in rawList) {
        final v = int.tryParse(item.toString());
        if (v != null) parsedSurahs.add(v);
      }
    }
    final rawBackups = json['backupServers'];
    final backups = rawBackups is List
        ? rawBackups.map((e) => e.toString()).toList()
        : const <String>[];

    return Moshaf(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      server: (json['server'] ?? '').toString(),
      backupServers: backups,
      surahTotal: (json['surahTotal'] ?? json['surah_total'] ?? parsedSurahs.length) as int,
      availableSurahs: parsedSurahs,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'server': server,
        'backupServers': backupServers,
        'surahTotal': surahTotal,
        'surahList': availableSurahs.join(','),
      };
}

class Reciter {
  final int id;
  final String name;
  final String letter;
  final int? quranComRecitationId;
  final List<Moshaf> moshaf;

  const Reciter({
    required this.id,
    required this.name,
    required this.letter,
    this.quranComRecitationId,
    required this.moshaf,
  });

  Moshaf? get defaultMoshaf {
    if (moshaf.isEmpty) return null;
    // Prefer full 114-surah Hafs Murattal if present
    for (final m in moshaf) {
      if (m.surahTotal >= 114 && m.name.contains('مرتل') && m.name.contains('حفص')) {
        return m;
      }
    }
    for (final m in moshaf) {
      if (m.surahTotal >= 114) return m;
    }
    return moshaf.first;
  }

  Moshaf? findMoshafById(int? moshafId) {
    if (moshafId == null) return defaultMoshaf;
    for (final m in moshaf) {
      if (m.id == moshafId) return m;
    }
    return defaultMoshaf;
  }

  Reciter copyWith({
    int? quranComRecitationId,
    List<Moshaf>? moshaf,
  }) =>
      Reciter(
        id: id,
        name: name,
        letter: letter,
        quranComRecitationId: quranComRecitationId ?? this.quranComRecitationId,
        moshaf: moshaf ?? this.moshaf,
      );

  factory Reciter.fromJson(Map<String, dynamic> json) {
    final mList = (json['moshaf'] as List? ?? [])
        .map((e) => Moshaf.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((m) => m.server.trim().isNotEmpty)
        .toList();
    final name = (json['name'] ?? '').toString();
    return Reciter(
      id: (json['id'] as num).toInt(),
      name: name,
      letter: (json['letter'] ?? (name.isNotEmpty ? name[0] : '')).toString(),
      quranComRecitationId: json['quranComRecitationId'] is num
          ? (json['quranComRecitationId'] as num).toInt()
          : null,
      moshaf: mList,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'letter': letter,
        'quranComRecitationId': quranComRecitationId,
        'moshaf': moshaf.map((m) => m.toJson()).toList(),
      };
}

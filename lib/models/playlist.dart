class PlaylistTrackRef {
  final int reciterId;
  final String reciterName;
  final int moshafId;
  final int surahId;
  final String surahName;

  const PlaylistTrackRef({
    required this.reciterId,
    required this.reciterName,
    required this.moshafId,
    required this.surahId,
    required this.surahName,
  });

  factory PlaylistTrackRef.fromJson(Map<String, dynamic> json) => PlaylistTrackRef(
        reciterId: json['reciterId'] as int,
        reciterName: json['reciterName'] as String,
        moshafId: json['moshafId'] as int,
        surahId: json['surahId'] as int,
        surahName: json['surahName'] as String,
      );

  Map<String, dynamic> toJson() => {
        'reciterId': reciterId,
        'reciterName': reciterName,
        'moshafId': moshafId,
        'surahId': surahId,
        'surahName': surahName,
      };
}

class QuranPlaylist {
  final String id;
  final String name;
  final List<PlaylistTrackRef> tracks;
  final DateTime createdAt;

  const QuranPlaylist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
  });

  QuranPlaylist copyWith({
    String? name,
    List<PlaylistTrackRef>? tracks,
  }) =>
      QuranPlaylist(
        id: id,
        name: name ?? this.name,
        tracks: tracks ?? this.tracks,
        createdAt: createdAt,
      );

  factory QuranPlaylist.fromJson(Map<String, dynamic> json) => QuranPlaylist(
        id: json['id'] as String,
        name: json['name'] as String,
        tracks: (json['tracks'] as List? ?? [])
            .map((e) => PlaylistTrackRef.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };
}

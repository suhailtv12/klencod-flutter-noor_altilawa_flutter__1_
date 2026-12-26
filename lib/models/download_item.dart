enum DownloadStatus { queued, downloading, completed, failed, canceled }

class DownloadItem {
  final String key; // '{reciterId}_{moshafId}_{surahId}'
  final int reciterId;
  final String reciterName;
  final int moshafId;
  final String moshafName;
  final int surahId;
  final String surahName;
  final String filePath;
  final int totalBytes;
  final int receivedBytes;
  final DownloadStatus status;
  final String? errorMessage;
  final DateTime updatedAt;

  const DownloadItem({
    required this.key,
    required this.reciterId,
    required this.reciterName,
    required this.moshafId,
    required this.moshafName,
    required this.surahId,
    required this.surahName,
    required this.filePath,
    this.totalBytes = 0,
    this.receivedBytes = 0,
    this.status = DownloadStatus.queued,
    this.errorMessage,
    required this.updatedAt,
  });

  static String makeKey(int reciterId, int moshafId, int surahId) =>
      '${reciterId}_${moshafId}_$surahId';

  double get progress {
    if (status == DownloadStatus.completed) return 1.0;
    if (totalBytes <= 0) return 0.0;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }

  DownloadItem copyWith({
    String? filePath,
    int? totalBytes,
    int? receivedBytes,
    DownloadStatus? status,
    String? errorMessage,
    DateTime? updatedAt,
  }) =>
      DownloadItem(
        key: key,
        reciterId: reciterId,
        reciterName: reciterName,
        moshafId: moshafId,
        moshafName: moshafName,
        surahId: surahId,
        surahName: surahName,
        filePath: filePath ?? this.filePath,
        totalBytes: totalBytes ?? this.totalBytes,
        receivedBytes: receivedBytes ?? this.receivedBytes,
        status: status ?? this.status,
        errorMessage: errorMessage,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory DownloadItem.fromJson(Map<String, dynamic> json) => DownloadItem(
        key: json['key'] as String,
        reciterId: json['reciterId'] as int,
        reciterName: json['reciterName'] as String,
        moshafId: json['moshafId'] as int,
        moshafName: json['moshafName'] as String,
        surahId: json['surahId'] as int,
        surahName: json['surahName'] as String,
        filePath: json['filePath'] as String,
        totalBytes: (json['totalBytes'] ?? 0) as int,
        receivedBytes: (json['receivedBytes'] ?? 0) as int,
        status: DownloadStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => DownloadStatus.completed,
        ),
        errorMessage: json['errorMessage'] as String?,
        updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'key': key,
        'reciterId': reciterId,
        'reciterName': reciterName,
        'moshafId': moshafId,
        'moshafName': moshafName,
        'surahId': surahId,
        'surahName': surahName,
        'filePath': filePath,
        'totalBytes': totalBytes,
        'receivedBytes': receivedBytes,
        'status': status.name,
        'errorMessage': errorMessage,
        'updatedAt': updatedAt.toIso8601String(),
      };
}

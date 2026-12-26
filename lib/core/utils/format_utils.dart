class FormatUtils {
  FormatUtils._();

  /// Formats a [Duration] as HH:MM:SS or MM:SS.
  static String formatDuration(Duration d) {
    final totalSeconds = d.inSeconds < 0 ? 0 : d.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  /// Formats file byte counts into readable Arabic MB/KB/GB strings.
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 ك.ب';
    const kb = 1024.0;
    const mb = kb * 1024.0;
    const gb = mb * 1024.0;
    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(2)} ج.ب';
    }
    if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} م.ب';
    }
    return '${(bytes / kb).toStringAsFixed(0)} ك.ب';
  }

  /// Pads surah ID to 3 digits (e.g. 1 -> "001").
  static String surahFileCode(int surahId) => surahId.toString().padLeft(3, '0');

  /// Human-readable listening duration in Arabic.
  static String formatListeningTime(int totalSeconds) {
    if (totalSeconds < 60) return '$totalSeconds ثانية';
    final minutes = totalSeconds ~/ 60;
    if (minutes < 60) return '$minutes دقيقة';
    final hours = minutes ~/ 60;
    final remMin = minutes % 60;
    if (remMin == 0) return '$hours ساعة';
    return '$hours س $remMin د';
  }

  /// Masks an API key so secrets aren't fully exposed on screen.
  static String maskApiKey(String key) {
    final trimmed = key.trim();
    if (trimmed.length <= 8) return '••••••••';
    return '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}';
  }
}

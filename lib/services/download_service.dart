import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../core/utils/format_utils.dart';

class DownloadService {
  final Dio _dio;
  final Map<String, CancelToken> _activeTokens = {};

  DownloadService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
              ),
            );

  Future<Directory> _baseDir() async {
    final docDir = await getApplicationDocumentsDirectory();
    final dir = Directory('${docDir.path}/noor_quran_audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Resolves the deterministic local file path for a reciter/moshaf/surah MP3.
  Future<String> getTargetFilePath(int reciterId, int moshafId, int surahId) async {
    final base = await _baseDir();
    final folder = Directory('${base.path}/${reciterId}_$moshafId');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return '${folder.path}/${FormatUtils.surahFileCode(surahId)}.mp3';
  }

  Future<bool> fileExists(String path) async {
    try {
      final f = File(path);
      return await f.exists() && await f.length() > 1024;
    } catch (_) {
      return false;
    }
  }

  /// Downloads an MP3 using an ordered list of mirror URLs with atomic `.part` rename.
  Future<int> downloadWithFallback({
    required String key,
    required List<String> candidateUrls,
    required String targetPath,
    required void Function(int received, int total) onProgress,
  }) async {
    if (candidateUrls.isEmpty) {
      throw Exception('لا توجد روابط تحميل متاحة لهذه السورة');
    }

    final token = CancelToken();
    _activeTokens[key] = token;
    final partPath = '$targetPath.part';
    final partFile = File(partPath);
    Object? lastError;

    try {
      for (final url in candidateUrls) {
        if (token.isCancelled) {
          throw DioException.requestCancelled(
            requestOptions: RequestOptions(path: url),
            reason: 'تم إلغاء التنزيل',
          );
        }
        try {
          if (await partFile.exists()) {
            await partFile.delete();
          }
          await _dio.download(
            url,
            partPath,
            cancelToken: token,
            deleteOnError: true,
            onReceiveProgress: onProgress,
            options: Options(
              headers: {'User-Agent': 'NoorAlTilawa/1.0'},
              validateStatus: (code) => code != null && code >= 200 && code < 300,
            ),
          );

          final downloadedSize = await partFile.length();
          if (downloadedSize < 1024) {
            throw Exception('الملف المحمل غير مكتمل');
          }

          final targetFile = File(targetPath);
          if (await targetFile.exists()) {
            await targetFile.delete();
          }
          await partFile.rename(targetPath);
          return downloadedSize;
        } on DioException catch (e) {
          lastError = e;
          if (CancelToken.isCancel(e)) rethrow;
        } catch (e) {
          lastError = e;
        }
      }
      throw lastError ?? Exception('فشل التحميل من جميع الخوادم المتاحة');
    } finally {
      _activeTokens.remove(key);
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
    }
  }

  void cancelDownload(String key) {
    final token = _activeTokens[key];
    if (token != null && !token.isCancelled) {
      token.cancel('تم الإلغاء بواسطة المستخدم');
    }
  }

  void cancelAll() {
    for (final token in _activeTokens.values.toList()) {
      if (!token.isCancelled) token.cancel('تم إلغاء جميع التنزيلات');
    }
    _activeTokens.clear();
  }

  Future<void> deleteFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> deleteAllDownloads() async {
    try {
      final dir = await _baseDir();
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }
}

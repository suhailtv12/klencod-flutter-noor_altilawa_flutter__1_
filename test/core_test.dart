import 'package:flutter_test/flutter_test.dart';
import 'package:noor_altilawa/core/utils/arabic_utils.dart';
import 'package:noor_altilawa/core/utils/format_utils.dart';
import 'package:noor_altilawa/models/reciter.dart';
import 'package:noor_altilawa/services/api_key_pool.dart';
import 'package:noor_altilawa/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ArabicUtils', () {
    test('normalizes diacritics and alef variants for forgiving search', () {
      expect(ArabicUtils.matches('سُورَةُ الْفَاتِحَةِ', 'الفاتحه'), isTrue);
      expect(ArabicUtils.matches('إبراهيم الأخضر', 'ابراهيم الاخضر'), isTrue);
      expect(ArabicUtils.matches('سورة الكهف', 'البقرة'), isFalse);
    });

    test('extracts short riwaya labels cleanly', () {
      expect(ArabicUtils.shortRiwaya('حفص عن عاصم - مرتل'), 'حفص عن عاصم');
      expect(ArabicUtils.shortRiwaya('حفص عن عاصم - المصحف المجود'), 'المجود');
      expect(ArabicUtils.shortRiwaya('ورش عن نافع - مرتل'), 'ورش عن نافع');
    });
  });

  group('FormatUtils', () {
    test('formats durations and surah codes correctly', () {
      expect(FormatUtils.formatDuration(const Duration(seconds: 65)), '01:05');
      expect(FormatUtils.formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)), '1:02:03');
      expect(FormatUtils.surahFileCode(1), '001');
      expect(FormatUtils.surahFileCode(114), '114');
    });

    test('masks API keys safely', () {
      expect(FormatUtils.maskApiKey('sk_test_1234567890abcd'), 'sk_t••••abcd');
      expect(FormatUtils.maskApiKey('short'), '••••••••');
    });
  });

  group('Moshaf multi-mirror URLs', () {
    test('builds prioritized primary and backup CDN URLs', () {
      const moshaf = Moshaf(
        id: 1,
        name: 'حفص عن عاصم - مرتل',
        server: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1',
        backupServers: [
          'https://server8.mp3quran.net/afs/',
          'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
        ],
        surahTotal: 114,
        availableSurahs: [1, 2, 114],
      );

      final urls = moshaf.buildAudioUrls(1);
      expect(urls.length, 2);
      expect(urls[0], 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/001.mp3');
      expect(urls[1], 'https://server8.mp3quran.net/afs/001.mp3');
    });
  });

  group('ApiKeyPool failover rotation', () {
    test('rotates across multiple keys and skips keys in cooldown', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      final pool = ApiKeyPool(storage);

      await pool.addKey(label: 'K1', value: 'secret_key_alpha_111');
      await pool.addKey(label: 'K2', value: 'secret_key_beta_222');

      final first = pool.nextAvailableKey();
      final second = pool.nextAvailableKey();
      expect(first, isNotNull);
      expect(second, isNotNull);
      expect(first!.id, isNot(equals(second!.id)));

      // Put first key in cooldown via 429 rate-limit error
      pool.reportFailure(first.id, statusCode: 429, error: 'Too Many Requests');
      expect(pool.activeKeyCount, 1);

      final afterFail = pool.nextAvailableKey();
      expect(afterFail?.id, second.id);

      // Reset cooldown restores full pool
      await pool.resetKeyCooldown(first.id);
      expect(pool.activeKeyCount, 2);
    });
  });
}

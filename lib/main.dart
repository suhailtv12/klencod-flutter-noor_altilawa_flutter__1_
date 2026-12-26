import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/audio_player_provider.dart';
import 'providers/download_provider.dart';
import 'providers/library_provider.dart';
import 'providers/quran_data_provider.dart';
import 'providers/settings_provider.dart';
import 'services/api_failover_service.dart';
import 'services/api_key_pool.dart';
import 'services/download_service.dart';
import 'services/quran_audio_handler.dart';
import 'services/quran_repository.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final storage = await StorageService.init();
  final keyPool = ApiKeyPool(storage);
  final apiService = ApiFailoverService(keyPool: keyPool, storage: storage);
  final repository = QuranRepository(api: apiService, storage: storage);
  final downloadService = DownloadService();
  final audioHandler = await initQuranAudioHandler();

  final settingsProvider = SettingsProvider(storage: storage, apiService: apiService);
  final dataProvider = QuranDataProvider(repository: repository, storage: storage);
  final libraryProvider = LibraryProvider(storage);
  final downloadProvider = DownloadProvider(
    downloadService: downloadService,
    repository: repository,
    storage: storage,
  );
  final audioPlayerProvider = AudioPlayerProvider(
    handler: audioHandler,
    repository: repository,
    storage: storage,
    downloadProvider: downloadProvider,
    libraryProvider: libraryProvider,
    settingsProvider: settingsProvider,
    dataProvider: dataProvider,
  );

  // Start loading bundled & live Quran data immediately
  await dataProvider.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: dataProvider),
        ChangeNotifierProvider.value(value: libraryProvider),
        ChangeNotifierProvider.value(value: downloadProvider),
        ChangeNotifierProvider.value(value: audioPlayerProvider),
      ],
      child: const NoorAlTilawaApp(),
    ),
  );
}
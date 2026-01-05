import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import 'services/storage_service.dart';
import 'services/settings_service.dart';
import 'services/scanner_service.dart';
import 'services/library_service.dart';
import 'services/cache_service.dart';
import 'services/tmdb_service.dart';
import 'services/watch_state_service.dart';
import 'services/playback_service.dart';
import 'services/media_badge_service.dart';
import 'screens/main_layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Window Manager setup (Desktop)
  await windowManager.ensureInitialized();
  WindowOptions windowOptions = const WindowOptions(
    size: Size(1280, 800),
    center: true,
    title: 'Cine Local',
  );
  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  // Init Storage Service
  final storageService = StorageService();
  await storageService.init();

  // Init Cache Service
  final cacheService = CacheService(storageService);

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: storageService),
        Provider.value(value: cacheService),
        ChangeNotifierProvider(
          create: (_) => SettingsService(storageService)..loadSettings(),
        ),
        Provider(create: (_) => ScannerService()),
        ProxyProvider2<SettingsService, CacheService, TmdbService>(
          create: (ctx) => TmdbService(
            Provider.of<SettingsService>(ctx, listen: false),
            cacheService,
          ),
          update: (ctx, settings, cache, prev) => TmdbService(settings, cache),
        ),
        ChangeNotifierProxyProvider4<
          StorageService,
          SettingsService,
          ScannerService,
          TmdbService,
          LibraryService
        >(
          create: (ctx) => LibraryService(
            storageService,
            Provider.of<SettingsService>(ctx, listen: false),
            Provider.of<ScannerService>(ctx, listen: false),
            Provider.of<TmdbService>(ctx, listen: false),
          ),
          update: (ctx, storage, settings, scanner, tmdb, previous) =>
              previous ?? LibraryService(storage, settings, scanner, tmdb)
                ..init(),
        ),
        ChangeNotifierProvider(
          create: (_) => WatchStateService(storageService)..init(),
        ),
        ProxyProvider<SettingsService, PlaybackService>(
          update: (_, settings, __) => PlaybackService(settings),
        ),
        Provider(create: (_) => MediaBadgeService()),
      ],
      child: const CineLocalApp(),
    ),
  );
}

class CineLocalApp extends StatelessWidget {
  const CineLocalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cine Local',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFFFF5200), // Cinematic Orange
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5200),
          brightness: Brightness.dark,
          surface: const Color(0xFF1C1C1E), // Apple-style Dark Grey
          background: Colors.black,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.black,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFFE5E5E5)),
        ),
      ),
      home: const MainLayout(),
    );
  }
}

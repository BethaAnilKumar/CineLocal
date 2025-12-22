import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class StorageService {
  static final StorageService _instance = StorageService._internal();

  factory StorageService() {
    return _instance;
  }

  StorageService._internal();

  Directory? _appDataDir;

  Future<void> init() async {
    if (_appDataDir != null) return;

    try {
      final appSupportDir = await getApplicationSupportDirectory();
      // On Windows, getApplicationSupportDirectory usually points to AppData/Roaming/com.betha/cinelocal
      // The prompt specifically asked for %AppData%/CineLocal/
      // So we might need to adjust manually if we want strictly that, but strictly speaking
      // getApplicationSupportDirectory is the "correct" way in Flutter.
      // However, to match the prompt exactly: "%AppData%/CineLocal/"

      // Let's check environment variable for APPDATA on Windows
      if (Platform.isWindows) {
        final appData = Platform.environment['APPDATA'];
        if (appData != null) {
          _appDataDir = Directory(p.join(appData, 'CineLocal'));
        } else {
          // Fallback
          _appDataDir = appSupportDir;
        }
      } else {
        _appDataDir = appSupportDir;
      }

      if (!await _appDataDir!.exists()) {
        await _appDataDir!.create(recursive: true);
      }

      // Ensure specific subdirectories exist
      await Directory(
        p.join(_appDataDir!.path, 'cache', 'images', 'posters'),
      ).create(recursive: true);
      await Directory(
        p.join(_appDataDir!.path, 'cache', 'images', 'backdrops'),
      ).create(recursive: true);
      await Directory(p.join(_appDataDir!.path, 'cache', 'episodes')).create(
        recursive: true,
      ); // For episodes images if needed, or just flat structure
    } catch (e) {
      debugPrint('Error initializing storage: $e');
      rethrow;
    }
  }

  File _getFile(String filename) {
    if (_appDataDir == null) throw Exception("StorageService not initialized");
    return File(p.join(_appDataDir!.path, filename));
  }

  Future<dynamic> readJson(String filename) async {
    final file = _getFile(filename);
    if (!await file.exists()) return null;

    try {
      final content = await file.readAsString();
      if (content.isEmpty) return null;
      return jsonDecode(content);
    } catch (e) {
      debugPrint('Error reading $filename: $e');
      // On corruption, return null so we can start fresh or handle it upstream
      return null;
    }
  }

  Future<void> writeJson(String filename, dynamic data) async {
    final file = _getFile(filename);
    try {
      // Write to temp file first to prevent corruption
      final tempFile = File('${file.path}.tmp');
      await tempFile.writeAsString(jsonEncode(data));
      await tempFile.rename(file.path);
    } catch (e) {
      debugPrint('Error writing $filename: $e');
      rethrow;
    }
  }

  File getCacheFile(String relativePath) {
    if (_appDataDir == null) throw Exception("StorageService not initialized");
    return File(p.join(_appDataDir!.path, 'cache', relativePath));
  }

  Future<void> clearCache() async {
    if (_appDataDir == null) return;
    final cacheDir = Directory(p.join(_appDataDir!.path, 'cache'));
    if (await cacheDir.exists()) {
      try {
        await cacheDir.delete(recursive: true);
        await cacheDir.create();
      } catch (e) {
        debugPrint("Error clearing cache: $e");
      }
    }
  }
}

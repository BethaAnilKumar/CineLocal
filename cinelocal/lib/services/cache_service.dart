import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';

class CacheService {
  final StorageService _storage;
  static const Duration _validity = Duration(days: 7);

  CacheService(this._storage);

  final HttpClient _client = HttpClient();

  Future<dynamic> getMetadata(String cacheKey) async {
    final file = _storage.getCacheFile('tmdb_$cacheKey.json');
    if (!await file.exists()) return null;

    try {
      final content = await file.readAsString();
      final json = jsonDecode(content);

      final timestamp = DateTime.parse(json['_cachedAt']);
      if (DateTime.now().difference(timestamp) > _validity) {
        // Cache expired
        return null;
      }

      return json['data'];
    } catch (e) {
      debugPrint("Error reading cache for $cacheKey: $e");
      return null;
    }
  }

  Future<void> saveMetadata(String cacheKey, dynamic data) async {
    final file = _storage.getCacheFile('tmdb_$cacheKey.json');
    final envelope = {
      '_cachedAt': DateTime.now().toIso8601String(),
      'data': data,
    };
    await file.writeAsString(jsonEncode(envelope));
  }

  Future<File?> getImageFile(String path, {String size = 'w342'}) async {
    // path is like "/poster.jpg"
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final filename = "${size}_$cleanPath";

    final file = _storage.getCacheFile('images/$filename');
    if (await file.exists()) {
      return file;
    }

    // Download
    try {
      final url = Uri.parse('https://image.tmdb.org/t/p/$size/$cleanPath');
      final request = await _client.getUrl(url);
      final response = await request.close();
      if (response.statusCode == 200) {
        await response.pipe(file.openWrite());
        // pipe closes the stream
        return file;
      }
    } catch (e) {
      debugPrint("Error downloading image $path: $e");
    }
    return null;
  }

  final Map<String, Future<File?>> _pendingBackdropDownloads = {};

  /// Downloads and caches a high-quality backdrop.
  /// Tries 'original', then 'w1280', then 'w780'.
  Future<File?> getBackdropFile(String path, String type, int tmdbId) async {
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;

    // We strictly use the tmdbId for naming to ensure one version per movie/show
    // Structure: cache/backdrops/{type}/{tmdbId}.jpg
    final filename = 'backdrops/$type/$tmdbId.jpg';
    final file = _storage.getCacheFile(filename);

    if (await file.exists()) {
      return file;
    }

    // Check if download is already in progress
    if (_pendingBackdropDownloads.containsKey(filename)) {
      return _pendingBackdropDownloads[filename];
    }

    final future = _downloadBackdrop(cleanPath, filename, file);
    _pendingBackdropDownloads[filename] = future;

    return future.whenComplete(() {
      _pendingBackdropDownloads.remove(filename);
    });
  }

  Future<File?> _downloadBackdrop(
    String cleanPath,
    String filename,
    File file,
  ) async {
    // Ensure directory exists
    await file.parent.create(recursive: true);

    // Download Logic with Fallbacks
    final sizes = ['original', 'w1280', 'w780'];

    for (final size in sizes) {
      try {
        final url = Uri.parse('https://image.tmdb.org/t/p/$size/$cleanPath');
        debugPrint("Attempting download backdrop ($size): $url");

        final request = await _client.getUrl(url);
        final response = await request.close();

        if (response.statusCode == 200) {
          await response.pipe(file.openWrite());
          debugPrint("Successfully downloaded backdrop: $filename ($size)");
          return file;
        } else {
          debugPrint(
            "Failed to download backdrop ($size): ${response.statusCode}",
          );
        }
      } catch (e) {
        debugPrint("Error downloading backdrop ($size): $e");
      }
    }

    return null;
  }

  Future<void> clearCache() async {
    await _storage.clearCache();
  }
}

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';

class CacheService {
  final StorageService _storage;
  static const Duration _validity = Duration(days: 7);

  CacheService(this._storage);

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
      final request = await HttpClient().getUrl(url);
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
}

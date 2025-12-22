import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../models/media_item.dart';
import '../models/movie.dart';
import '../models/episode.dart';
import 'filename_parser.dart';

class ScannerService {
  static const Set<String> _extensions = {
    '.mp4',
    '.mkv',
    '.avi',
    '.mov',
    '.wmv',
  };

  Future<List<MediaItem>> scanFolders(List<String> folderPaths) async {
    List<MediaItem> items = [];

    for (var path in folderPaths) {
      final dir = Directory(path);
      if (!await dir.exists()) continue;

      try {
        await for (final entity in dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File) {
            final ext = p.extension(entity.path).toLowerCase();
            if (_extensions.contains(ext)) {
              try {
                final item = _processFile(entity);
                if (item != null) {
                  items.add(item);
                }
              } catch (e) {
                print("Error processing file ${entity.path}: $e");
              }
            }
          }
        }
      } catch (e) {
        print("Error scanning folder $path: $e");
      }
    }

    // Stable sort by title
    items.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );

    return items;
  }

  MediaItem? _processFile(File file) {
    final filename = p.basename(file.path);
    final valid = FilenameParser.parse(filename);

    if (valid.type == MediaType.movie) {
      return Movie(path: file.path, title: valid.title, year: valid.year);
    } else if (valid.type == MediaType.episode) {
      return Episode(
        path: file.path,
        title: valid.title, // Series title usually
        seasonNumber: valid.season ?? 1,
        episodeNumber: valid.episode ?? 1,
        year: valid.year,
      );
    }
    return null;
  }
}

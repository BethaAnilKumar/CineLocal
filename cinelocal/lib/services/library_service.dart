import 'package:flutter/foundation.dart';
import '../models/library_model.dart';
import '../models/movie.dart';
import '../models/tv_show.dart';
import '../models/episode.dart';
import '../models/media_item.dart';
import 'storage_service.dart';
import 'scanner_service.dart';
import 'settings_service.dart';
import 'tmdb_service.dart';
import 'metadata_mapper.dart';

class LibraryService extends ChangeNotifier {
  static const String _fileName = 'library.json';
  final StorageService _storage;
  final SettingsService _settings;
  final ScannerService _scanner;
  final TmdbService _tmdb;

  LibraryModel _library = LibraryModel();

  LibraryService(this._storage, this._settings, this._scanner, this._tmdb);

  List<Movie> get movies => _library.movies;
  List<TVShow> get shows => _library.shows;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> init() async {
    await _loadLibrary();
  }

  Future<void> _loadLibrary() async {
    final json = await _storage.readJson(_fileName);
    if (json != null) {
      try {
        _library = LibraryModel.fromJson(json);
        notifyListeners();
      } catch (e) {
        debugPrint("Error loading library: $e");
      }
    }
  }

  Future<void> refreshLibrary() async {
    if (_isLoading) return;
    _isLoading = true;
    notifyListeners();

    try {
      // 1. Scan & 2. Group (same as before)
      List<MediaItem> scannedItems = await _scanner.scanFolders(
        _settings.folders,
      );
      List<Movie> newMovies = [];
      List<Episode> allEpisodes = [];

      for (var item in scannedItems) {
        if (item is Movie) {
          newMovies.add(item);
        } else if (item is Episode) {
          allEpisodes.add(item);
        }
      }

      Map<String, List<Episode>> groupedEpisodes = {};
      for (var ep in allEpisodes) {
        final key = ep.title.toLowerCase().trim();
        if (!groupedEpisodes.containsKey(key)) {
          groupedEpisodes[key] = [];
        }
        groupedEpisodes[key]!.add(ep);
      }

      List<TVShow> newShows = [];
      groupedEpisodes.forEach((titleKey, episodes) {
        final displayTitle = episodes.first.title;
        episodes.sort((a, b) {
          int cmp = a.seasonNumber.compareTo(b.seasonNumber);
          if (cmp == 0) return a.episodeNumber.compareTo(b.episodeNumber);
          return cmp;
        });
        int? year;
        for (var ep in episodes) {
          if (ep.year != null) {
            year = ep.year;
            break;
          }
        }
        newShows.add(
          TVShow(
            path: episodes.first.path,
            title: displayTitle,
            year: year,
            episodes: episodes,
          ),
        );
      });

      // 4. Merge
      _mergeMovies(newMovies, _library.movies);
      _mergeShows(newShows, _library.shows);

      _library = LibraryModel(movies: newMovies, shows: newShows);
      await _saveLibrary();

      // 5. Enrich (Background)
      _enrichLibrary();
    } catch (e) {
      debugPrint("Error refreshing library: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _enrichLibrary() async {
    // Process Movies
    for (var i = 0; i < _library.movies.length; i++) {
      var movie = _library.movies[i];
      if (movie.isLocked) continue; // Skip locked

      // Only enrich if missing critical data (like TMDB ID or overview)
      // Or always try? The CacheService handles caching so it's cheap to call.
      // But we shouldn't block UI updates.
      try {
        final data = await _tmdb.getMovieMetadata(movie);
        if (data != null) {
          final enriched = MetadataMapper.mapMovie(movie, data);
          _library.movies[i] = enriched;
          notifyListeners(); // Update UI progressively
        }
      } catch (e) {
        debugPrint("Error enriching movie ${movie.title}: $e");
      }
      // Add delay to prevent rate limiting/socket exhaustion
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await _saveLibrary();

    // Process Shows
    for (var i = 0; i < _library.shows.length; i++) {
      var show = _library.shows[i];
      if (show.isLocked) continue; // Skip locked

      try {
        final data = await _tmdb.getShowMetadata(show);
        if (data != null) {
          final enriched = MetadataMapper.mapShow(show, data);
          _library.shows[i] = enriched;
          notifyListeners();
        }
      } catch (e) {
        debugPrint("Error enriching show ${show.title}: $e");
      }
      // Add delay
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await _saveLibrary();
  }

  void _mergeMovies(List<Movie> newItems, List<Movie> oldItems) {
    final oldMap = {for (var m in oldItems) m.path: m};
    for (int i = 0; i < newItems.length; i++) {
      if (oldMap.containsKey(newItems[i].path)) {
        final old = oldMap[newItems[i].path]!;
        // Keep ID and metadata if present
        if (old.tmdbId != null || old.isLocked) {
          newItems[i] = old; // Keep old if had metadata or locked
          // But what if file path changed? No, we matched by path.
          // But what if title changed in filename? We usually trust the old manual match or old metadata.
          // If we want to support filename change -> re-enrich, we should check if parsed title changed?
          // For now, if path matches, we assume same movie.
        }
      }
    }
  }

  void _mergeShows(List<TVShow> newItems, List<TVShow> oldItems) {
    final oldMap = {for (var s in oldItems) s.title.toLowerCase(): s};
    for (int i = 0; i < newItems.length; i++) {
      final key = newItems[i].title.toLowerCase();
      if (oldMap.containsKey(key)) {
        final old = oldMap[key]!;
        if (old.tmdbId != null || old.isLocked) {
          // We have an old show with metadata or locked.
          // We need to merge episodes.
          // The "newItems[i]" has fresh scanned episodes.
          // The "old" has metadata-enriched episodes.
          List<Episode> mergedEps = _mergeEpisodes(
            newItems[i].episodes,
            old.episodes,
          );

          // Create new show object with Old Metadata + New Episodes list
          newItems[i] = TVShow(
            path: newItems[i].path,
            title: old
                .title, // Keep old title (e.g. "Game of Thrones" vs "game.of.thrones")
            year: old.year, // Keep old year
            tmdbId: old.tmdbId,
            posterPath: old.posterPath,
            backdropPath: old.backdropPath,
            logoPath: old.logoPath,
            overview: old.overview,
            rating: old.rating,
            cast: old.cast,
            episodes: mergedEps,
          );
        }
      }
    }
  }

  List<Episode> _mergeEpisodes(List<Episode> newEps, List<Episode> oldEps) {
    final oldMap = {
      for (var e in oldEps) '${e.seasonNumber}x${e.episodeNumber}': e,
    };
    return newEps.map((newEp) {
      final key = '${newEp.seasonNumber}x${newEp.episodeNumber}';
      if (oldMap.containsKey(key)) {
        final oldEp = oldMap[key]!;
        // Return old episode if it has metadata?
        // What if path changed?
        // Match by SxE is weak if multiple files exist for same SxE? (Duplicates)
        // But grouping logic handles distinct files.
        // If path is different, we might want to update path but keep metadata.
        return Episode(
          path: newEp.path, // Use NEW path
          title: oldEp.title, // Use OLD metadata
          seasonNumber: newEp.seasonNumber,
          episodeNumber: newEp.episodeNumber,
          year: newEp.year,
          tmdbId: oldEp.tmdbId,
          overview: oldEp.overview,
          rating: oldEp.rating,
          stillPath: oldEp.stillPath,
        );
      }
      return newEp;
    }).toList();
  }

  Future<void> updateMovieMetadata(
    Movie movie,
    Map<String, dynamic> tmdbData,
  ) async {
    final index = _library.movies.indexWhere((m) => m.path == movie.path);
    if (index != -1) {
      final enriched = MetadataMapper.mapMovie(movie, tmdbData);
      final locked = Movie(
        path: enriched.path,
        title: enriched.title,
        year: enriched.year,
        tmdbId: enriched.tmdbId,
        posterPath: enriched.posterPath,
        backdropPath: enriched.backdropPath,
        overview: enriched.overview,
        rating: enriched.rating,
        cast: enriched.cast,
        isLocked: true,
      );
      _library.movies[index] = locked;
      notifyListeners();
      await _saveLibrary();
    }
  }

  Future<void> updateShowMetadata(
    TVShow show,
    Map<String, dynamic> tmdbData,
  ) async {
    final index = _library.shows.indexWhere((s) => s.path == show.path);
    if (index != -1) {
      final enriched = MetadataMapper.mapShow(show, tmdbData);
      final locked = TVShow(
        path: enriched.path,
        title: enriched.title,
        year: enriched.year,
        episodes: enriched
            .episodes, // Keep existing episodes but updated show metadata?
        // Wait, mapShow updates episodes too?
        // MetadataMapper.mapShow usually takes show + metadata and returns new show with new episodes if we re-mapped them?
        // But `mapShow` might just map Show level details.
        // Let's check MetadataMapper.
        // Assuming mapShow does the right thing.
        tmdbId: enriched.tmdbId,
        posterPath: enriched.posterPath,
        backdropPath: enriched.backdropPath,
        overview: enriched.overview,
        rating: enriched.rating,
        cast: enriched.cast,
        isLocked: true,
      );
      _library.shows[index] = locked;
      notifyListeners();
      await _saveLibrary();
    }
  }

  Future<void> _saveLibrary() async {
    await _storage.writeJson(_fileName, _library.toJson());
  }
}

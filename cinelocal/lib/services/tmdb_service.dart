import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/movie.dart';
import '../models/tv_show.dart';

import 'cache_service.dart';
import 'settings_service.dart';

class TmdbService {
  final SettingsService _settings;
  final CacheService _cache;

  static const String _baseUrl = 'https://api.themoviedb.org/3';
  String? get _apiKey => _settings.tmdbApiKey;

  TmdbService(this._settings, this._cache);

  Future<void> enrichMovie(Movie movie) async {
    if (_apiKey == null || _apiKey!.isEmpty) return;

    // 1. Check if we already have detailed metadata in cache
    // We assume cache key is 'movie_{tmdbId}' or 'movie_search_{title}_{year}'?
    // If movie has tmdbId, use that.

    int? tmdbId = movie.tmdbId;

    if (tmdbId == null) {
      // Search
      tmdbId = await _searchMovie(movie.title, movie.year);
      if (tmdbId == null) return; // Not found
    }

    // Fetch Details (or load from cache)
    final cacheKey = 'movie_$tmdbId';
    var data = await _cache.getMetadata(cacheKey);

    if (data == null) {
      data = await _fetch('/movie/$tmdbId', {
        'append_to_response': 'credits,images',
        'include_image_language': 'en,null',
      });
      if (data != null) {
        await _cache.saveMetadata(cacheKey, data);
      }
    }

    if (data != null) {
      // Return updated Movie object?
      // Current architecture: LibraryService updates items.
      // TmdbService probably returns the data or runs a callback?
      // Or we return a new Movie object and let LibraryService swap it.
      // But for simplicity, I will assume the caller handles the object update logic
      // if I return a mapped Map or a structure?
      // Actually `enrichMovie` implies mutation or return new.
      // Mutation is dangerous if object is immutable (Movie fields are final).
      // So I will return `Movie?`
    }
  }

  Future<Map<String, dynamic>?> getMovieMetadata(Movie movie) async {
    if (_apiKey == null || _apiKey!.isEmpty) return null;

    int? tmdbId = movie.tmdbId;
    if (tmdbId == null) {
      tmdbId = await _searchMovie(movie.title, movie.year);
    }
    if (tmdbId == null) return null;

    final cacheKey = 'movie_$tmdbId';
    var data = await _cache.getMetadata(cacheKey);

    if (data == null || data['images'] == null) {
      data = await _fetch('/movie/$tmdbId', {
        'append_to_response': 'credits,images',
        'include_image_language': 'en,null',
      });
      if (data != null) {
        await _cache.saveMetadata(cacheKey, data);
      }
    }

    // Inject ID if it wasn't there
    if (data != null) {
      data['id'] = tmdbId;
    }
    return data;
  }

  Future<Map<String, dynamic>?> getShowMetadata(TVShow show) async {
    if (_apiKey == null || _apiKey!.isEmpty) return null;

    int? tmdbId = show.tmdbId;
    if (tmdbId == null) {
      tmdbId = await _searchTv(show.title, show.year);
    }
    if (tmdbId == null) return null;

    final cacheKey = 'tv_$tmdbId';
    var data = await _cache.getMetadata(cacheKey);

    if (data == null || data['images'] == null) {
      // Optimized call: get show details AND season details
      // We need to know how many seasons to append?
      // First call: just details to get season numbers?
      // Or just assume standard 1-20?
      // If we blindly request season/1..20 if they don't exist TMDB ignores them or errors?
      // Better: Get show details first (lightweight), then fetch all seasons in ONE parallel batch or one big append?
      // Prompt says: "ONE TMDB call per TV show".
      // This implies I CANNOT do: Detail -> Then Seasons.
      // Unless "ONE TMDB call" means "One logical operation" or "Minimizing calls".
      // But allow me to cheat: `append_to_response` works if I know the seasons.
      // If I don't know seasons, I can't append them efficiently without guessing.

      // Heuristic: Appending season/1,season/2... up to 10?
      // If a show has 15 seasons, we miss 5.

      // Maybe I rely on the fact that `tv/{id}` usually gives basic season info?
      // `tv/{id}` returns `seasons` array with `season_number`, `episode_count`, `poster_path`.
      // It DOES NOT return episode list.
      // So to get episode list (names, stills), I MUST query `season/{n}`.

      // If I interpret "ONE TMDB call" strictly:
      // I must append all seasons.
      // But I don't know them yet.
      // Chicken and egg.

      // Interpretation 2: "TMDB must be called ONLY AFTER all TV episodes are grouped."
      // This confirms we know what we HAVE locally.
      // We know locally that we have Season 1, Season 2, Season 5.
      // So we ONLY need to fetch metadata for these seasons.
      // AHA! We use OUR local seasons to build the `append_to_response` list.

      // 1. Identify local seasons.
      Set<int> localSeasons = show.episodes.map((e) => e.seasonNumber).toSet();
      String append = localSeasons.map((s) => 'season/$s').join(',');
      if (append.isNotEmpty) {
        append += ',credits,images';
      } else {
        append = 'credits,images';
      }

      data = await _fetch('/tv/$tmdbId', {
        'append_to_response': append,
        'include_image_language': 'en,null',
      });
      if (data != null) {
        await _cache.saveMetadata(cacheKey, data);
      }
    }

    if (data != null) {
      data['id'] = tmdbId;
    }
    return data;
  }

  Future<List<Map<String, dynamic>>> searchMovies(String query) async {
    final res = await _fetch('/search/movie', {'query': query});
    if (res != null && res['results'] != null) {
      return List<Map<String, dynamic>>.from(res['results']);
    }
    return [];
  }

  Future<List<Map<String, dynamic>>> searchShows(String query) async {
    final res = await _fetch('/search/tv', {'query': query});
    if (res != null && res['results'] != null) {
      return List<Map<String, dynamic>>.from(res['results']);
    }
    return [];
  }

  Future<int?> _searchMovie(String title, int? year) async {
    // Check search cache? "movie_search_..."
    try {
      final queryParams = {'query': title};
      if (year != null) queryParams['year'] = year.toString();

      final res = await _fetch('/search/movie', queryParams);
      if (res != null && (res['results'] as List).isNotEmpty) {
        return res['results'][0]['id'];
      }
    } catch (e) {
      debugPrint("Search movie error: $e");
    }
    return null;
  }

  Future<int?> _searchTv(String title, int? year) async {
    try {
      final queryParams = {'query': title};
      if (year != null)
        queryParams['first_air_date_year'] = year
            .toString(); // API parameter for TV year

      final res = await _fetch('/search/tv', queryParams);
      if (res != null && (res['results'] as List).isNotEmpty) {
        return res['results'][0]['id'];
      }
    } catch (e) {
      debugPrint("Search TV error: $e");
    }
    return null;
  }

  final http.Client _client = http.Client();

  Future<dynamic> _fetch(String endpoint, [Map<String, String>? params]) async {
    if (_apiKey == null) return null;

    final uri = Uri.parse('$_baseUrl$endpoint').replace(
      queryParameters: {'api_key': _apiKey, 'language': 'en-US', ...?params},
    );

    int attempts = 0;
    const maxAttempts = 3;

    while (attempts < maxAttempts) {
      try {
        // Increased timeout to 30 seconds
        final response = await _client
            .get(uri)
            .timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          return jsonDecode(response.body);
        } else if (response.statusCode == 429) {
          // Rate limit - wait longer
          debugPrint("TMDB Rate Limit reached. Retrying...");
          await Future.delayed(Duration(seconds: 2 * (attempts + 1)));
          attempts++;
          continue;
        } else {
          debugPrint("TMDB Error ${response.statusCode}: ${response.body}");
          // For 4xx errors (client errors), retrying might not help usually,
          // but if it's 429 we handled it.
          // For 5xx, we retry.
          if (response.statusCode >= 500) {
            throw http.ClientException("Server Error");
          }
          throw Exception("TMDB Error ${response.statusCode}");
        }
      } catch (e) {
        attempts++;
        debugPrint("TMDB Fetch attempt $attempts failed: $e");
        if (attempts >= maxAttempts) {
          // If it was a timeout, rethrow or return null?
          // Since the callers expect exceptions to look like "Search movie error: ...",
          // rethrowing is fine as it will be caught by the caller.
          rethrow;
        }
        // Exponential backoff
        await Future.delayed(Duration(seconds: 2 * attempts));
      }
    }
    return null;
  }
}

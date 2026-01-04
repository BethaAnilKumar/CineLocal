import '../models/movie.dart';
import '../models/tv_show.dart';
import '../models/episode.dart';
import '../models/cast_member.dart';

class MetadataMapper {
  static Movie mapMovie(Movie movie, Map<String, dynamic> data) {
    return Movie(
      path: movie.path,
      title: data['title'] ?? movie.title,
      year: DateTime.tryParse(data['release_date'] ?? '')?.year ?? movie.year,
      tmdbId: data['id'],
      posterPath: data['poster_path'],
      backdropPath: data['backdrop_path'],
      logoPath: _extractLogo(data),
      overview: data['overview'],
      rating: (data['vote_average'] as num?)?.toDouble(),
      cast: _mapCast(data['credits']),
    );
  }

  static String? _extractLogo(Map<String, dynamic> data) {
    if (data['images'] != null && data['images']['logos'] != null) {
      final logos = data['images']['logos'] as List;
      if (logos.isNotEmpty) {
        // Try to find English logo, else take first
        final enLogo = logos.firstWhere(
          (l) => l['iso_639_1'] == 'en',
          orElse: () => null,
        );
        if (enLogo != null) return enLogo['file_path'];
        return logos.first['file_path'];
      }
    }
    return null;
  }

  static List<CastMember> _mapCast(dynamic credits) {
    if (credits == null || credits['cast'] == null) return [];
    final list = credits['cast'] as List;
    return list
        .take(10)
        .map(
          (c) => CastMember(
            id: c['id'],
            name: c['name'],
            character: c['character'] ?? '',
            profilePath: c['profile_path'],
          ),
        )
        .toList();
  }

  static TVShow mapShow(TVShow show, Map<String, dynamic> data) {
    // 1. Map Show level details
    final updatedShow = TVShow(
      path: show.path,
      title: data['name'] ?? show.title,
      year: DateTime.tryParse(data['first_air_date'] ?? '')?.year ?? show.year,
      tmdbId: data['id'],
      posterPath: data['poster_path'],
      backdropPath: data['backdrop_path'],
      logoPath: _extractLogo(data),
      overview: data['overview'],
      rating: (data['vote_average'] as num?)?.toDouble(),

      episodes: _mapEpisodes(show.episodes, data),
      cast: _mapCast(data['credits']),
    );
    return updatedShow;
  }

  static List<Episode> _mapEpisodes(
    List<Episode> originalEpisodes,
    Map<String, dynamic> showData,
  ) {
    // data contains keys like "season/1" if we used append_to_response
    // or we might need to look inside "seasons" array if we didn't?
    // But our TmdbService uses append_to_response.

    // Create a lookup for TMDB episode data
    // Map<"SxE"> -> episodeData
    final Map<String, Map<String, dynamic>> tmdbEpMap = {};

    showData.forEach((key, value) {
      if (key.startsWith('season/')) {
        // value is the season details object
        if (value is Map<String, dynamic> && value['episodes'] is List) {
          final seasonNum = value['season_number']; // or parse from key?
          final episodes = value['episodes'] as List;
          for (var epData in episodes) {
            final epNum = epData['episode_number'];
            tmdbEpMap['${seasonNum}x$epNum'] = epData as Map<String, dynamic>;
          }
        }
      }
    });

    return originalEpisodes.map((ep) {
      final key = '${ep.seasonNumber}x${ep.episodeNumber}';
      final mapped = tmdbEpMap[key];

      if (mapped != null) {
        return Episode(
          path: ep.path,
          title: mapped['name'] ?? ep.title,
          seasonNumber: ep.seasonNumber,
          episodeNumber: ep.episodeNumber,
          year: DateTime.tryParse(mapped['air_date'] ?? '')?.year ?? ep.year,
          tmdbId: mapped['id'],
          overview: mapped['overview'],
          rating: (mapped['vote_average'] as num?)?.toDouble(),
          stillPath: mapped['still_path'],
        );
      }
      return ep;
    }).toList();
  }
}

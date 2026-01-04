enum MediaType { movie, tv, episode }

abstract class MediaItem {
  final String path;
  final String title; // Parsed title or TMDB title
  final int? year; // Parsed year
  final MediaType type;

  // Metadata fields (can be null if not yet matched/fetched)
  final int? tmdbId;
  final String? posterPath;
  final String? backdropPath;
  final String? logoPath;
  final String? overview;
  final double? rating;
  final bool isLocked;

  MediaItem({
    required this.path,
    required this.title,
    required this.type,
    this.year,
    this.tmdbId,
    this.posterPath,
    this.backdropPath,
    this.logoPath,
    this.overview,
    this.rating,
    this.isLocked = false,
  });
}

import 'package:json_annotation/json_annotation.dart';
import 'media_item.dart';

part 'episode.g.dart';

@JsonSerializable()
class Episode extends MediaItem {
  final int seasonNumber;
  final int episodeNumber;
  final String? stillPath;

  Episode({
    required String path,
    required String title,
    required this.seasonNumber,
    required this.episodeNumber,
    int? year, // Often null for episodes
    int? tmdbId,
    String? overview,
    double? rating,
    this.stillPath,
  }) : super(
         path: path,
         title: title,
         type: MediaType.episode,
         year: year,
         tmdbId: tmdbId,
         posterPath:
             null, // Episodes usually don't have posters, they have stills
         backdropPath: null,
         overview: overview,
         rating: rating,
       );

  factory Episode.fromJson(Map<String, dynamic> json) =>
      _$EpisodeFromJson(json);
  Map<String, dynamic> toJson() => _$EpisodeToJson(this);
}

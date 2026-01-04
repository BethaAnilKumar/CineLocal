import 'package:json_annotation/json_annotation.dart';
import 'media_item.dart';
import 'cast_member.dart';

part 'movie.g.dart';

@JsonSerializable()
class Movie extends MediaItem {
  final List<CastMember> cast;

  Movie({
    required String path,
    required String title,
    int? year,
    int? tmdbId,
    String? posterPath,
    String? backdropPath,
    String? logoPath,
    String? overview,
    double? rating,
    this.cast = const [],
    bool isLocked = false,
  }) : super(
         path: path,
         title: title,
         type: MediaType.movie,
         year: year,
         tmdbId: tmdbId,
         posterPath: posterPath,
         backdropPath: backdropPath,
         logoPath: logoPath,
         overview: overview,
         rating: rating,
         isLocked: isLocked,
       );

  factory Movie.fromJson(Map<String, dynamic> json) => _$MovieFromJson(json);
  Map<String, dynamic> toJson() => _$MovieToJson(this);
}

import 'package:json_annotation/json_annotation.dart';
import 'media_item.dart';
import 'episode.dart';
import 'cast_member.dart';

part 'tv_show.g.dart';

@JsonSerializable()
class TVShow extends MediaItem {
  final List<Episode> episodes;

  // We can also group by season if we want, but a flat list of episodes is also queryable.
  // However, UI usually wants seasons.
  // Let's store grouped seasons internally or compute them?
  // For serialization, storing episodes is fine.

  final List<CastMember> cast;

  TVShow({
    required String path, // usually root folder of the show
    required String title,
    int? year,
    int? tmdbId,
    String? posterPath,
    String? backdropPath,
    String? logoPath,
    String? overview,
    double? rating,
    this.episodes = const [],
    this.cast = const [],
    bool isLocked = false,
  }) : super(
         path: path,
         title: title,
         type: MediaType.tv,
         year: year,
         tmdbId: tmdbId,
         posterPath: posterPath,
         backdropPath: backdropPath,
         logoPath: logoPath,
         overview: overview,
         rating: rating,
         isLocked: isLocked,
       );

  factory TVShow.fromJson(Map<String, dynamic> json) => _$TVShowFromJson(json);
  Map<String, dynamic> toJson() => _$TVShowToJson(this);
}

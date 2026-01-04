// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'movie.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Movie _$MovieFromJson(Map<String, dynamic> json) => Movie(
  path: json['path'] as String,
  title: json['title'] as String,
  year: (json['year'] as num?)?.toInt(),
  tmdbId: (json['tmdbId'] as num?)?.toInt(),
  posterPath: json['posterPath'] as String?,
  backdropPath: json['backdropPath'] as String?,
  logoPath: json['logoPath'] as String?,
  overview: json['overview'] as String?,
  rating: (json['rating'] as num?)?.toDouble(),
  cast:
      (json['cast'] as List<dynamic>?)
          ?.map((e) => CastMember.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  isLocked: json['isLocked'] as bool? ?? false,
);

Map<String, dynamic> _$MovieToJson(Movie instance) => <String, dynamic>{
  'path': instance.path,
  'title': instance.title,
  'year': instance.year,
  'tmdbId': instance.tmdbId,
  'posterPath': instance.posterPath,
  'backdropPath': instance.backdropPath,
  'logoPath': instance.logoPath,
  'overview': instance.overview,
  'rating': instance.rating,
  'isLocked': instance.isLocked,
  'cast': instance.cast,
};

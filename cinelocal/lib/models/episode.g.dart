// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'episode.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Episode _$EpisodeFromJson(Map<String, dynamic> json) => Episode(
  path: json['path'] as String,
  title: json['title'] as String,
  seasonNumber: (json['seasonNumber'] as num).toInt(),
  episodeNumber: (json['episodeNumber'] as num).toInt(),
  year: (json['year'] as num?)?.toInt(),
  tmdbId: (json['tmdbId'] as num?)?.toInt(),
  overview: json['overview'] as String?,
  rating: (json['rating'] as num?)?.toDouble(),
  stillPath: json['stillPath'] as String?,
);

Map<String, dynamic> _$EpisodeToJson(Episode instance) => <String, dynamic>{
  'path': instance.path,
  'title': instance.title,
  'year': instance.year,
  'tmdbId': instance.tmdbId,
  'overview': instance.overview,
  'rating': instance.rating,
  'seasonNumber': instance.seasonNumber,
  'episodeNumber': instance.episodeNumber,
  'stillPath': instance.stillPath,
};

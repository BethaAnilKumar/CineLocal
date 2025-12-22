// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SettingsModel _$SettingsModelFromJson(Map<String, dynamic> json) =>
    SettingsModel(
      libraryFolders:
          (json['libraryFolders'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      tmdbApiKey: json['tmdbApiKey'] as String?,
      rememberLastPlayer: json['rememberLastPlayer'] as bool? ?? false,
      lastPlayerPath: json['lastPlayerPath'] as String?,
    );

Map<String, dynamic> _$SettingsModelToJson(SettingsModel instance) =>
    <String, dynamic>{
      'libraryFolders': instance.libraryFolders,
      'tmdbApiKey': instance.tmdbApiKey,
      'rememberLastPlayer': instance.rememberLastPlayer,
      'lastPlayerPath': instance.lastPlayerPath,
    };

import 'package:json_annotation/json_annotation.dart';

part 'settings_model.g.dart';

@JsonSerializable()
class SettingsModel {
  List<String> libraryFolders;
  String? tmdbApiKey;
  bool rememberLastPlayer;
  String?
  lastPlayerPath; // Optional: if we ever want to store specific player path

  // Cache config could go here, but prompt says "Clear metadata cache" in settings screen,
  // so maybe just global cache valid flag? Or hardcoded 7 days.
  // The prompt says "Cache validity: 7 days". We don't necessarily need to store this in settings.

  SettingsModel({
    this.libraryFolders = const [],
    this.tmdbApiKey,
    this.rememberLastPlayer = false,
    this.lastPlayerPath,
  });

  factory SettingsModel.fromJson(Map<String, dynamic> json) =>
      _$SettingsModelFromJson(json);
  Map<String, dynamic> toJson() => _$SettingsModelToJson(this);

  SettingsModel copyWith({
    List<String>? libraryFolders,
    String? tmdbApiKey,
    bool? rememberLastPlayer,
    String? lastPlayerPath,
  }) {
    return SettingsModel(
      libraryFolders: libraryFolders ?? this.libraryFolders,
      tmdbApiKey: tmdbApiKey ?? this.tmdbApiKey,
      rememberLastPlayer: rememberLastPlayer ?? this.rememberLastPlayer,
      lastPlayerPath: lastPlayerPath ?? this.lastPlayerPath,
    );
  }
}

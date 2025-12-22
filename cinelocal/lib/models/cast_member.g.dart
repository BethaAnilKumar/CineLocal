// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cast_member.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CastMember _$CastMemberFromJson(Map<String, dynamic> json) => CastMember(
  name: json['name'] as String,
  character: json['character'] as String,
  profilePath: json['profile_path'] as String?,
  id: (json['id'] as num).toInt(),
);

Map<String, dynamic> _$CastMemberToJson(CastMember instance) =>
    <String, dynamic>{
      'name': instance.name,
      'character': instance.character,
      'profile_path': instance.profilePath,
      'id': instance.id,
    };

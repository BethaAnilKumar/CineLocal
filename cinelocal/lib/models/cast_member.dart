import 'package:json_annotation/json_annotation.dart';

part 'cast_member.g.dart';

@JsonSerializable()
class CastMember {
  final String name;
  final String character;
  @JsonKey(name: 'profile_path')
  final String? profilePath;
  final int id;

  CastMember({
    required this.name,
    required this.character,
    this.profilePath,
    required this.id,
  });

  factory CastMember.fromJson(Map<String, dynamic> json) =>
      _$CastMemberFromJson(json);
  Map<String, dynamic> toJson() => _$CastMemberToJson(this);
}

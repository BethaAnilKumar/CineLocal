import 'package:json_annotation/json_annotation.dart';
import 'movie.dart';
import 'tv_show.dart';

part 'library_model.g.dart';

@JsonSerializable()
class LibraryModel {
  List<Movie> movies;
  List<TVShow> shows;

  LibraryModel({this.movies = const [], this.shows = const []});

  factory LibraryModel.fromJson(Map<String, dynamic> json) =>
      _$LibraryModelFromJson(json);
  Map<String, dynamic> toJson() => _$LibraryModelToJson(this);
}

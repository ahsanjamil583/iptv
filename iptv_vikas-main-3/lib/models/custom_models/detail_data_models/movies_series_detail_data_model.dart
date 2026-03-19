import 'package:hive/hive.dart';

part 'movies_series_detail_data_model.g.dart';

@HiveType(typeId: 1)
class MoviesSeriesDetailDataModel {
  MoviesSeriesDetailDataModel({required this.validLogo,required this.m3uPlayUrl,required this.categoryName,required this.categoryId,required this.name,required this.rating,required this.videoAllDetail,required this.streamId , required this.extension , required this.logo ,required this.cast,required this.crew,required this.overview,required this.trailerVideos});

  @HiveField(0)
  final String categoryName;

  @HiveField(1)
  final String categoryId;

  @HiveField(2)
  final String name;

  @HiveField(3)
  final String streamId;

  @HiveField(4)
  final String extension;

  @HiveField(5)
  final String logo;

  @HiveField(6)
  final String rating;

  @HiveField(7)
  final videoAllDetail;

  @HiveField(8)
  final String validLogo;

  @HiveField(9)
  final String m3uPlayUrl;

  @HiveField(10)
  final cast;

  @HiveField(11)
  final crew;

  @HiveField(12)
  final trailerVideos;

  @HiveField(13)
  final overview;


}
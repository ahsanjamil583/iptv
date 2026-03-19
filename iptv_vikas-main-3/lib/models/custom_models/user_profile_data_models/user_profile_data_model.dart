import 'package:hive/hive.dart';
import '../detail_data_models/live_tv_detail_data_model.dart';
import '../detail_data_models/movies_series_detail_data_model.dart';

part 'user_profile_data_model.g.dart';

@HiveType(typeId: 3)
class UserProfileDataModel {
  UserProfileDataModel({required this.name,required this.userName,required this.m3uResponse,required this.password,required this.url,required this.loginType,required this.date , required this.loginStatus , required this.liveTvDetailData ,required this.seriesDetailData , required this.latestMovieData ,required this.fullUrl, required this.movieDetailData  , required this.latestSeriesData,required this.epgData});

  @HiveField(0)
  final String name;

  @HiveField(1)
  final String userName;

  @HiveField(2)
  final String password;

  @HiveField(3)
  final String url;

  @HiveField(4)
  final String loginType;

  @HiveField(5)
  final DateTime date;

  @HiveField(6)
  final bool loginStatus;

  @HiveField(7)
  final Map<String, List<MoviesSeriesDetailDataModel>> movieDetailData;

  @HiveField(8)
  final List<MoviesSeriesDetailDataModel> latestMovieData;

  @HiveField(9)
  final Map<String, List<MoviesSeriesDetailDataModel>> seriesDetailData;

  @HiveField(10)
  final List<MoviesSeriesDetailDataModel> latestSeriesData;

  @HiveField(11)
  final Map<String, List<LiveTvDetailDataModel>> liveTvDetailData;

  @HiveField(12)
  final String fullUrl;

  @HiveField(13)
  final epgData;

  @HiveField(14)
  final m3uResponse;

/*@HiveField(15)
  final String videoUrl;*/




}
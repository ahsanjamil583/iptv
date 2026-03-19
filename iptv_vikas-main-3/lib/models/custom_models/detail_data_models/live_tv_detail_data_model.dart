import 'package:hive/hive.dart';

part 'live_tv_detail_data_model.g.dart';

@HiveType(typeId: 2)
class LiveTvDetailDataModel {
  LiveTvDetailDataModel({required this.validLogo, required this.m3uPlayUrl, required this.httpUserAgent, required this.httpReferrer, required this.logoValidated ,required this.epgListing, required this.categoryName,required this.categoryId,required this.name,required this.streamId , required this.logo , required this.epgChannelId , required this.channelNumber});

  @HiveField(0)
  final String categoryName;

  @HiveField(1)
  final String categoryId;

  @HiveField(2)
  final String name;

  @HiveField(3)
  final String streamId;

  @HiveField(4)
  final String logo;

  @HiveField(5)
  final String epgChannelId;

  @HiveField(6)
  final String channelNumber;

  @HiveField(7)
  final String validLogo;

  @HiveField(8)
  final bool logoValidated;

  @HiveField(9)
  final epgListing;

  @HiveField(10)
  final String m3uPlayUrl;

  @HiveField(11)
  final String? httpReferrer;

  @HiveField(12)
  final String? httpUserAgent;
}
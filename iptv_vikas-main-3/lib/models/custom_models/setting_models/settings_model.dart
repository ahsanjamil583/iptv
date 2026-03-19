// ignore_for_file: prefer_typing_uninitialized_variables, file_names

import 'package:hive/hive.dart';

part 'settings_model.g.dart';

@HiveType(typeId: 8)
class SettingsModel {
  SettingsModel({required this.pictureInPicture, required this.channelHistoryLimit,required this.autoUpdateDays,required this.streamFormat,});

  @HiveField(0)
  final bool pictureInPicture;

  @HiveField(1)
  final String channelHistoryLimit;

  @HiveField(2)
  final String autoUpdateDays;

  @HiveField(3)
  final String streamFormat;

}

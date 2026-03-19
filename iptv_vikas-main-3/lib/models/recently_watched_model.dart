import 'package:hive/hive.dart';

import 'custom_models/favorites_data_models/favorite_model.dart';

part 'recently_watched_model.g.dart';

@HiveType(typeId: 11)
class RecentlyWatchedModel {

  @HiveField(0)
  final String name;

  @HiveField(1)
  final List<FavoriteModel> recentlyModelData;

  RecentlyWatchedModel({
    required this.name,
    required this.recentlyModelData,
  });
}

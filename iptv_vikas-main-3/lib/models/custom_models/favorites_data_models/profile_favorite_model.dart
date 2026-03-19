import 'package:hive/hive.dart';

import 'favorite_model.dart';

part 'profile_favorite_model.g.dart';

@HiveType(typeId: 7)
class ProfileFavoriteModel {
  ProfileFavoriteModel({required this.name,required this.favoriteModelData});

  @HiveField(0)
  final String name;

  @HiveField(1)
  final List<FavoriteModel> favoriteModelData;

}


import 'package:hive/hive.dart';

part 'favorite_model.g.dart';

@HiveType(typeId: 6)
class FavoriteModel {
  FavoriteModel({required this.key,required this.index,required this.type,required this.name});

  @HiveField(0)
  final String key;

  @HiveField(1)
  final int index;

  @HiveField(2)
  final String type;

  @HiveField(3)
  final String name;


}
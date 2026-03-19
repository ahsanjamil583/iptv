import 'package:hive/hive.dart';

part 'resume_video_model.g.dart';

@HiveType(typeId: 10)
class ResumeVideoModel {
  ResumeVideoModel({required this.key,required this.index,required this.type,required this.name,required this.duration});

  @HiveField(0)
  final String key;

  @HiveField(1)
  final int index;

  @HiveField(2)
  final String type;

  @HiveField(3)
  final String name;

  @HiveField(4)
  final double duration;


}
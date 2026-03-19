import 'package:hive/hive.dart';
import 'package:quick_iptv_player/models/custom_models/resume_video_models/resume_video_model.dart';

part 'profile_resume_video_model.g.dart';

@HiveType(typeId: 9)
class ProfileResumeVideoModel {
  ProfileResumeVideoModel({required this.name,required this.resumeVideoData});

  @HiveField(0)
  final String name;

  @HiveField(1)
  final List<ResumeVideoModel> resumeVideoData;

}


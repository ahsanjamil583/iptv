// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_resume_video_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProfileResumeVideoModelAdapter
    extends TypeAdapter<ProfileResumeVideoModel> {
  @override
  final int typeId = 9;

  @override
  ProfileResumeVideoModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProfileResumeVideoModel(
      name: fields[0] as String,
      resumeVideoData: (fields[1] as List).cast<ResumeVideoModel>(),
    );
  }

  @override
  void write(BinaryWriter writer, ProfileResumeVideoModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.resumeVideoData);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileResumeVideoModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

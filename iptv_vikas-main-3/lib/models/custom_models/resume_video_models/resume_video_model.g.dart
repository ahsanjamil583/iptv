// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'resume_video_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ResumeVideoModelAdapter extends TypeAdapter<ResumeVideoModel> {
  @override
  final int typeId = 10;

  @override
  ResumeVideoModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ResumeVideoModel(
      key: fields[0] as String,
      index: fields[1] as int,
      type: fields[2] as String,
      name: fields[3] as String,
      duration: fields[4] as double,
    );
  }

  @override
  void write(BinaryWriter writer, ResumeVideoModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.key)
      ..writeByte(1)
      ..write(obj.index)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.name)
      ..writeByte(4)
      ..write(obj.duration);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResumeVideoModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

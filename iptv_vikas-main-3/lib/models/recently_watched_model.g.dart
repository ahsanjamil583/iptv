// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recently_watched_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecentlyWatchedModelAdapter extends TypeAdapter<RecentlyWatchedModel> {
  @override
  final int typeId = 11;

  @override
  RecentlyWatchedModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RecentlyWatchedModel(
      name: fields[0] as String,
      recentlyModelData: (fields[1] as List).cast<FavoriteModel>(),
    );
  }

  @override
  void write(BinaryWriter writer, RecentlyWatchedModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.recentlyModelData);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecentlyWatchedModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

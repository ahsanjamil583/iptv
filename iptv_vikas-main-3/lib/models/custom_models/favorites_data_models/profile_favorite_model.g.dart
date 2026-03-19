// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_favorite_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ProfileFavoriteModelAdapter extends TypeAdapter<ProfileFavoriteModel> {
  @override
  final int typeId = 7;

  @override
  ProfileFavoriteModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ProfileFavoriteModel(
      name: fields[0] as String,
      favoriteModelData: (fields[1] as List).cast<FavoriteModel>(),
    );
  }

  @override
  void write(BinaryWriter writer, ProfileFavoriteModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.favoriteModelData);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProfileFavoriteModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

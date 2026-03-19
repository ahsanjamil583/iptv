// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'movies_series_detail_data_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MoviesSeriesDetailDataModelAdapter
    extends TypeAdapter<MoviesSeriesDetailDataModel> {
  @override
  final int typeId = 1;

  @override
  MoviesSeriesDetailDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MoviesSeriesDetailDataModel(
      validLogo: fields[8] as String,
      m3uPlayUrl: fields[9] as String,
      categoryName: fields[0] as String,
      categoryId: fields[1] as String,
      name: fields[2] as String,
      rating: fields[6] as String,
      videoAllDetail: fields[7] as dynamic,
      streamId: fields[3] as String,
      extension: fields[4] as String,
      logo: fields[5] as String,
      cast: fields[10] as dynamic,
      crew: fields[11] as dynamic,
      overview: fields[13] as dynamic,
      trailerVideos: fields[12] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, MoviesSeriesDetailDataModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.categoryName)
      ..writeByte(1)
      ..write(obj.categoryId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.streamId)
      ..writeByte(4)
      ..write(obj.extension)
      ..writeByte(5)
      ..write(obj.logo)
      ..writeByte(6)
      ..write(obj.rating)
      ..writeByte(7)
      ..write(obj.videoAllDetail)
      ..writeByte(8)
      ..write(obj.validLogo)
      ..writeByte(9)
      ..write(obj.m3uPlayUrl)
      ..writeByte(10)
      ..write(obj.cast)
      ..writeByte(11)
      ..write(obj.crew)
      ..writeByte(12)
      ..write(obj.trailerVideos)
      ..writeByte(13)
      ..write(obj.overview);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MoviesSeriesDetailDataModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

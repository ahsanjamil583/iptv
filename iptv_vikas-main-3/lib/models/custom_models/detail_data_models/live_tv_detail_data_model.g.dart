// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_tv_detail_data_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class LiveTvDetailDataModelAdapter extends TypeAdapter<LiveTvDetailDataModel> {
  @override
  final int typeId = 2;

  @override
  LiveTvDetailDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return LiveTvDetailDataModel(
      validLogo: fields[7] as String,
      m3uPlayUrl: fields[10] as String,
      httpUserAgent: fields[12] as String?,
      httpReferrer: fields[11] as String?,
      logoValidated: fields[8] as bool,
      epgListing: fields[9] as dynamic,
      categoryName: fields[0] as String,
      categoryId: fields[1] as String,
      name: fields[2] as String,
      streamId: fields[3] as String,
      logo: fields[4] as String,
      epgChannelId: fields[5] as String,
      channelNumber: fields[6] as String,
    );
  }

  @override
  void write(BinaryWriter writer, LiveTvDetailDataModel obj) {
    writer
      ..writeByte(13)
      ..writeByte(0)
      ..write(obj.categoryName)
      ..writeByte(1)
      ..write(obj.categoryId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.streamId)
      ..writeByte(4)
      ..write(obj.logo)
      ..writeByte(5)
      ..write(obj.epgChannelId)
      ..writeByte(6)
      ..write(obj.channelNumber)
      ..writeByte(7)
      ..write(obj.validLogo)
      ..writeByte(8)
      ..write(obj.logoValidated)
      ..writeByte(9)
      ..write(obj.epgListing)
      ..writeByte(10)
      ..write(obj.m3uPlayUrl)
      ..writeByte(11)
      ..write(obj.httpReferrer)
      ..writeByte(12)
      ..write(obj.httpUserAgent);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LiveTvDetailDataModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

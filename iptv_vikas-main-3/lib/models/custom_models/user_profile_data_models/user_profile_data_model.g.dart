// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile_data_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class UserProfileDataModelAdapter extends TypeAdapter<UserProfileDataModel> {
  @override
  final int typeId = 3;

  @override
  UserProfileDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return UserProfileDataModel(
      name: fields[0] as String,
      userName: fields[1] as String,
      m3uResponse: fields[14] as dynamic,
      password: fields[2] as String,
      url: fields[3] as String,
      loginType: fields[4] as String,
      date: fields[5] as DateTime,
      loginStatus: fields[6] as bool,
      liveTvDetailData: (fields[11] as Map).map((dynamic k, dynamic v) =>
          MapEntry(k as String, (v as List).cast<LiveTvDetailDataModel>())),
      seriesDetailData: (fields[9] as Map).map((dynamic k, dynamic v) =>
          MapEntry(
              k as String, (v as List).cast<MoviesSeriesDetailDataModel>())),
      latestMovieData: (fields[8] as List).cast<MoviesSeriesDetailDataModel>(),
      fullUrl: fields[12] as String,
      movieDetailData: (fields[7] as Map).map((dynamic k, dynamic v) =>
          MapEntry(
              k as String, (v as List).cast<MoviesSeriesDetailDataModel>())),
      latestSeriesData:
          (fields[10] as List).cast<MoviesSeriesDetailDataModel>(),
      epgData: fields[13] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, UserProfileDataModel obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.userName)
      ..writeByte(2)
      ..write(obj.password)
      ..writeByte(3)
      ..write(obj.url)
      ..writeByte(4)
      ..write(obj.loginType)
      ..writeByte(5)
      ..write(obj.date)
      ..writeByte(6)
      ..write(obj.loginStatus)
      ..writeByte(7)
      ..write(obj.movieDetailData)
      ..writeByte(8)
      ..write(obj.latestMovieData)
      ..writeByte(9)
      ..write(obj.seriesDetailData)
      ..writeByte(10)
      ..write(obj.latestSeriesData)
      ..writeByte(11)
      ..write(obj.liveTvDetailData)
      ..writeByte(12)
      ..write(obj.fullUrl)
      ..writeByte(13)
      ..write(obj.epgData)
      ..writeByte(14)
      ..write(obj.m3uResponse);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfileDataModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

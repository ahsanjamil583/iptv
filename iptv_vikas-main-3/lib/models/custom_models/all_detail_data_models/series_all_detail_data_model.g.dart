// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'series_all_detail_data_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class SeriesAllDetailDataModelAdapter
    extends TypeAdapter<SeriesAllDetailDataModel> {
  @override
  final int typeId = 11;

  @override
  SeriesAllDetailDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SeriesAllDetailDataModel(
      seasons: (fields[0] as List?)?.cast<dynamic>(),
      info: fields[1] as SeriesAllDetailModelInfo?,
      episodes: (fields[2] as Map?)?.map((dynamic k, dynamic v) =>
          MapEntry(k as String, (v as List).cast<Episode>())),
    );
  }

  @override
  void write(BinaryWriter writer, SeriesAllDetailDataModel obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.seasons)
      ..writeByte(1)
      ..write(obj.info)
      ..writeByte(2)
      ..write(obj.episodes);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeriesAllDetailDataModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class EpisodeAdapter extends TypeAdapter<Episode> {
  @override
  final int typeId = 12;

  @override
  Episode read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Episode(
      id: fields[0] as dynamic,
      episodeNum: fields[1] as dynamic,
      title: fields[2] as dynamic,
      containerExtension: fields[3] as dynamic,
      info: fields[4] as dynamic,
      customSid: fields[5] as dynamic,
      added: fields[6] as dynamic,
      season: fields[7] as dynamic,
      directSource: fields[8] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, Episode obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.episodeNum)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.containerExtension)
      ..writeByte(4)
      ..write(obj.info)
      ..writeByte(5)
      ..write(obj.customSid)
      ..writeByte(6)
      ..write(obj.added)
      ..writeByte(7)
      ..write(obj.season)
      ..writeByte(8)
      ..write(obj.directSource);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EpisodeAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class EpisodeInfoAdapter extends TypeAdapter<EpisodeInfo> {
  @override
  final int typeId = 13;

  @override
  EpisodeInfo read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EpisodeInfo(
      releasedate: fields[0] as dynamic,
      plot: fields[1] as dynamic,
      durationSecs: fields[2] as dynamic,
      duration: fields[3] as dynamic,
      movieImage: fields[4] as dynamic,
      video: fields[5] as dynamic,
      audio: fields[6] as dynamic,
      bitrate: fields[7] as dynamic,
      rating: fields[8] as dynamic,
      season: fields[9] as dynamic,
      tmdbId: fields[10] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, EpisodeInfo obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.releasedate)
      ..writeByte(1)
      ..write(obj.plot)
      ..writeByte(2)
      ..write(obj.durationSecs)
      ..writeByte(3)
      ..write(obj.duration)
      ..writeByte(4)
      ..write(obj.movieImage)
      ..writeByte(5)
      ..write(obj.video)
      ..writeByte(6)
      ..write(obj.audio)
      ..writeByte(7)
      ..write(obj.bitrate)
      ..writeByte(8)
      ..write(obj.rating)
      ..writeByte(9)
      ..write(obj.season)
      ..writeByte(10)
      ..write(obj.tmdbId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EpisodeInfoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SeriesAudioAdapter extends TypeAdapter<SeriesAudio> {
  @override
  final int typeId = 14;

  @override
  SeriesAudio read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SeriesAudio(
      index: fields[0] as dynamic,
      codecName: fields[1] as dynamic,
      codecLongName: fields[2] as dynamic,
      profile: fields[3] as dynamic,
      codecType: fields[4] as dynamic,
      codecTimeBase: fields[5] as dynamic,
      codecTagString: fields[6] as dynamic,
      codecTag: fields[7] as dynamic,
      sampleFmt: fields[8] as dynamic,
      sampleRate: fields[9] as dynamic,
      channels: fields[10] as dynamic,
      channelLayout: fields[11] as dynamic,
      bitsPerSample: fields[12] as dynamic,
      rFrameRate: fields[13] as dynamic,
      avgFrameRate: fields[14] as dynamic,
      timeBase: fields[15] as dynamic,
      startPts: fields[16] as dynamic,
      startTime: fields[17] as dynamic,
      disposition: fields[18] as dynamic,
      tags: fields[19] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, SeriesAudio obj) {
    writer
      ..writeByte(20)
      ..writeByte(0)
      ..write(obj.index)
      ..writeByte(1)
      ..write(obj.codecName)
      ..writeByte(2)
      ..write(obj.codecLongName)
      ..writeByte(3)
      ..write(obj.profile)
      ..writeByte(4)
      ..write(obj.codecType)
      ..writeByte(5)
      ..write(obj.codecTimeBase)
      ..writeByte(6)
      ..write(obj.codecTagString)
      ..writeByte(7)
      ..write(obj.codecTag)
      ..writeByte(8)
      ..write(obj.sampleFmt)
      ..writeByte(9)
      ..write(obj.sampleRate)
      ..writeByte(10)
      ..write(obj.channels)
      ..writeByte(11)
      ..write(obj.channelLayout)
      ..writeByte(12)
      ..write(obj.bitsPerSample)
      ..writeByte(13)
      ..write(obj.rFrameRate)
      ..writeByte(14)
      ..write(obj.avgFrameRate)
      ..writeByte(15)
      ..write(obj.timeBase)
      ..writeByte(16)
      ..write(obj.startPts)
      ..writeByte(17)
      ..write(obj.startTime)
      ..writeByte(18)
      ..write(obj.disposition)
      ..writeByte(19)
      ..write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeriesAudioAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SeriesTagsAdapter extends TypeAdapter<SeriesTags> {
  @override
  final int typeId = 15;

  @override
  SeriesTags read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SeriesTags(
      handlerName: fields[0] as dynamic,
      duration: fields[1] as dynamic,
      encoder: fields[2] as dynamic,
      language: fields[3] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, SeriesTags obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.handlerName)
      ..writeByte(1)
      ..write(obj.duration)
      ..writeByte(2)
      ..write(obj.encoder)
      ..writeByte(3)
      ..write(obj.language);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeriesTagsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SeriesVideoAdapter extends TypeAdapter<SeriesVideo> {
  @override
  final int typeId = 16;

  @override
  SeriesVideo read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SeriesVideo(
      index: fields[0] as dynamic,
      codecName: fields[1] as dynamic,
      codecLongName: fields[2] as dynamic,
      profile: fields[3] as dynamic,
      codecType: fields[4] as dynamic,
      codecTimeBase: fields[5] as dynamic,
      codecTagString: fields[6] as dynamic,
      codecTag: fields[7] as dynamic,
      width: fields[8] as dynamic,
      height: fields[9] as dynamic,
      codedWidth: fields[10] as dynamic,
      codedHeight: fields[11] as dynamic,
      hasBFrames: fields[12] as dynamic,
      sampleAspectRatio: fields[13] as dynamic,
      displayAspectRatio: fields[14] as dynamic,
      pixFmt: fields[15] as dynamic,
      level: fields[16] as dynamic,
      colorRange: fields[17] as dynamic,
      colorSpace: fields[18] as dynamic,
      colorTransfer: fields[19] as dynamic,
      colorPrimaries: fields[20] as dynamic,
      chromaLocation: fields[21] as dynamic,
      fieldOrder: fields[22] as dynamic,
      refs: fields[23] as dynamic,
      isAvc: fields[24] as dynamic,
      nalLengthSize: fields[25] as dynamic,
      rFrameRate: fields[26] as dynamic,
      avgFrameRate: fields[27] as dynamic,
      timeBase: fields[28] as dynamic,
      startPts: fields[29] as dynamic,
      startTime: fields[30] as dynamic,
      bitsPerRawSample: fields[31] as dynamic,
      disposition: fields[32] as dynamic,
      tags: fields[33] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, SeriesVideo obj) {
    writer
      ..writeByte(34)
      ..writeByte(0)
      ..write(obj.index)
      ..writeByte(1)
      ..write(obj.codecName)
      ..writeByte(2)
      ..write(obj.codecLongName)
      ..writeByte(3)
      ..write(obj.profile)
      ..writeByte(4)
      ..write(obj.codecType)
      ..writeByte(5)
      ..write(obj.codecTimeBase)
      ..writeByte(6)
      ..write(obj.codecTagString)
      ..writeByte(7)
      ..write(obj.codecTag)
      ..writeByte(8)
      ..write(obj.width)
      ..writeByte(9)
      ..write(obj.height)
      ..writeByte(10)
      ..write(obj.codedWidth)
      ..writeByte(11)
      ..write(obj.codedHeight)
      ..writeByte(12)
      ..write(obj.hasBFrames)
      ..writeByte(13)
      ..write(obj.sampleAspectRatio)
      ..writeByte(14)
      ..write(obj.displayAspectRatio)
      ..writeByte(15)
      ..write(obj.pixFmt)
      ..writeByte(16)
      ..write(obj.level)
      ..writeByte(17)
      ..write(obj.colorRange)
      ..writeByte(18)
      ..write(obj.colorSpace)
      ..writeByte(19)
      ..write(obj.colorTransfer)
      ..writeByte(20)
      ..write(obj.colorPrimaries)
      ..writeByte(21)
      ..write(obj.chromaLocation)
      ..writeByte(22)
      ..write(obj.fieldOrder)
      ..writeByte(23)
      ..write(obj.refs)
      ..writeByte(24)
      ..write(obj.isAvc)
      ..writeByte(25)
      ..write(obj.nalLengthSize)
      ..writeByte(26)
      ..write(obj.rFrameRate)
      ..writeByte(27)
      ..write(obj.avgFrameRate)
      ..writeByte(28)
      ..write(obj.timeBase)
      ..writeByte(29)
      ..write(obj.startPts)
      ..writeByte(30)
      ..write(obj.startTime)
      ..writeByte(31)
      ..write(obj.bitsPerRawSample)
      ..writeByte(32)
      ..write(obj.disposition)
      ..writeByte(33)
      ..write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeriesVideoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class SeriesAllDetailModelInfoAdapter
    extends TypeAdapter<SeriesAllDetailModelInfo> {
  @override
  final int typeId = 17;

  @override
  SeriesAllDetailModelInfo read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return SeriesAllDetailModelInfo(
      name: fields[0] as dynamic,
      cover: fields[1] as dynamic,
      plot: fields[2] as dynamic,
      cast: fields[3] as dynamic,
      director: fields[4] as dynamic,
      genre: fields[5] as dynamic,
      releaseDate: fields[6] as dynamic,
      lastModified: fields[7] as dynamic,
      rating: fields[8] as dynamic,
      rating5Based: fields[9] as dynamic,
      backdropPath: fields[10] as dynamic,
      youtubeTrailer: fields[11] as dynamic,
      episodeRunTime: fields[12] as dynamic,
      categoryId: fields[13] as dynamic,
      tmdbId: fields[14] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, SeriesAllDetailModelInfo obj) {
    writer
      ..writeByte(15)
      ..writeByte(0)
      ..write(obj.name)
      ..writeByte(1)
      ..write(obj.cover)
      ..writeByte(2)
      ..write(obj.plot)
      ..writeByte(3)
      ..write(obj.cast)
      ..writeByte(4)
      ..write(obj.director)
      ..writeByte(5)
      ..write(obj.genre)
      ..writeByte(6)
      ..write(obj.releaseDate)
      ..writeByte(7)
      ..write(obj.lastModified)
      ..writeByte(8)
      ..write(obj.rating)
      ..writeByte(9)
      ..write(obj.rating5Based)
      ..writeByte(10)
      ..write(obj.backdropPath)
      ..writeByte(11)
      ..write(obj.youtubeTrailer)
      ..writeByte(12)
      ..write(obj.episodeRunTime)
      ..writeByte(13)
      ..write(obj.categoryId)
      ..writeByte(14)
      ..write(obj.tmdbId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeriesAllDetailModelInfoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'movie_all_detail_data_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class MovieAllDetailDataModelAdapter
    extends TypeAdapter<MovieAllDetailDataModel> {
  @override
  final int typeId = 5;

  @override
  MovieAllDetailDataModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MovieAllDetailDataModel(
      info: fields[0] as Info?,
      movieData: fields[1] as MovieData?,
    );
  }

  @override
  void write(BinaryWriter writer, MovieAllDetailDataModel obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.info)
      ..writeByte(1)
      ..write(obj.movieData);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MovieAllDetailDataModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class InfoAdapter extends TypeAdapter<Info> {
  @override
  final int typeId = 20;

  @override
  Info read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Info(
      tmdbUrl: fields[1] as dynamic,
      tmdbId: fields[2] as dynamic,
      name: fields[3] as dynamic,
      oName: fields[4] as dynamic,
      coverBig: fields[5] as dynamic,
      movieImage: fields[6] as dynamic,
      releasedate: fields[7] as dynamic,
      episodeRunTime: fields[8] as dynamic,
      youtubeTrailer: fields[9] as dynamic,
      director: fields[10] as dynamic,
      actors: fields[11] as dynamic,
      cast: fields[12] as dynamic,
      description: fields[13] as dynamic,
      plot: fields[14] as dynamic,
      age: fields[15] as dynamic,
      mpaaRating: fields[16] as dynamic,
      ratingCountKinopoisk: fields[17] as dynamic,
      country: fields[18] as dynamic,
      genre: fields[19] as dynamic,
      backdropPath: fields[20] as dynamic,
      durationSecs: fields[21] as dynamic,
      duration: fields[22] as dynamic,
      video: fields[23] as dynamic,
      audio: fields[24] as dynamic,
      bitrate: fields[25] as dynamic,
      rating: fields[0] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, Info obj) {
    writer
      ..writeByte(26)
      ..writeByte(0)
      ..write(obj.rating)
      ..writeByte(1)
      ..write(obj.tmdbUrl)
      ..writeByte(2)
      ..write(obj.tmdbId)
      ..writeByte(3)
      ..write(obj.name)
      ..writeByte(4)
      ..write(obj.oName)
      ..writeByte(5)
      ..write(obj.coverBig)
      ..writeByte(6)
      ..write(obj.movieImage)
      ..writeByte(7)
      ..write(obj.releasedate)
      ..writeByte(8)
      ..write(obj.episodeRunTime)
      ..writeByte(9)
      ..write(obj.youtubeTrailer)
      ..writeByte(10)
      ..write(obj.director)
      ..writeByte(11)
      ..write(obj.actors)
      ..writeByte(12)
      ..write(obj.cast)
      ..writeByte(13)
      ..write(obj.description)
      ..writeByte(14)
      ..write(obj.plot)
      ..writeByte(15)
      ..write(obj.age)
      ..writeByte(16)
      ..write(obj.mpaaRating)
      ..writeByte(17)
      ..write(obj.ratingCountKinopoisk)
      ..writeByte(18)
      ..write(obj.country)
      ..writeByte(19)
      ..write(obj.genre)
      ..writeByte(20)
      ..write(obj.backdropPath)
      ..writeByte(21)
      ..write(obj.durationSecs)
      ..writeByte(22)
      ..write(obj.duration)
      ..writeByte(23)
      ..write(obj.video)
      ..writeByte(24)
      ..write(obj.audio)
      ..writeByte(25)
      ..write(obj.bitrate);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InfoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AudioAdapter extends TypeAdapter<Audio> {
  @override
  final int typeId = 21;

  @override
  Audio read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Audio(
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
  void write(BinaryWriter writer, Audio obj) {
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
      other is AudioAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class TagsAdapter extends TypeAdapter<Tags> {
  @override
  final int typeId = 22;

  @override
  Tags read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Tags(
      language: fields[0] as dynamic,
      title: fields[1] as dynamic,
      bpsEng: fields[2] as dynamic,
      durationEng: fields[3] as dynamic,
      numberOfFramesEng: fields[4] as dynamic,
      numberOfBytesEng: fields[5] as dynamic,
      statisticsWritingAppEng: fields[6] as dynamic,
      statisticsWritingDateUtcEng: fields[7] as dynamic,
      statisticsTagsEng: fields[8] as dynamic,
      duration: fields[9] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, Tags obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.language)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.bpsEng)
      ..writeByte(3)
      ..write(obj.durationEng)
      ..writeByte(4)
      ..write(obj.numberOfFramesEng)
      ..writeByte(5)
      ..write(obj.numberOfBytesEng)
      ..writeByte(6)
      ..write(obj.statisticsWritingAppEng)
      ..writeByte(7)
      ..write(obj.statisticsWritingDateUtcEng)
      ..writeByte(8)
      ..write(obj.statisticsTagsEng)
      ..writeByte(9)
      ..write(obj.duration);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TagsAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class VideoAdapter extends TypeAdapter<Video> {
  @override
  final int typeId = 23;

  @override
  Video read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Video(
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
      refs: fields[21] as dynamic,
      rFrameRate: fields[22] as dynamic,
      avgFrameRate: fields[23] as dynamic,
      timeBase: fields[24] as dynamic,
      startPts: fields[25] as dynamic,
      startTime: fields[26] as dynamic,
      disposition: fields[27] as dynamic,
      tags: fields[28] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, Video obj) {
    writer
      ..writeByte(29)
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
      ..write(obj.refs)
      ..writeByte(22)
      ..write(obj.rFrameRate)
      ..writeByte(23)
      ..write(obj.avgFrameRate)
      ..writeByte(24)
      ..write(obj.timeBase)
      ..writeByte(25)
      ..write(obj.startPts)
      ..writeByte(26)
      ..write(obj.startTime)
      ..writeByte(27)
      ..write(obj.disposition)
      ..writeByte(28)
      ..write(obj.tags);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class MovieDataAdapter extends TypeAdapter<MovieData> {
  @override
  final int typeId = 24;

  @override
  MovieData read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MovieData(
      streamId: fields[0] as dynamic,
      name: fields[1] as dynamic,
      added: fields[2] as dynamic,
      categoryId: fields[3] as dynamic,
      containerExtension: fields[4] as dynamic,
      customSid: fields[5] as dynamic,
      directSource: fields[6] as dynamic,
    );
  }

  @override
  void write(BinaryWriter writer, MovieData obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.streamId)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.added)
      ..writeByte(3)
      ..write(obj.categoryId)
      ..writeByte(4)
      ..write(obj.containerExtension)
      ..writeByte(5)
      ..write(obj.customSid)
      ..writeByte(6)
      ..write(obj.directSource);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MovieDataAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

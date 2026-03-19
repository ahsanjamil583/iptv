import 'package:hive/hive.dart';

part 'movie_all_detail_data_model.g.dart';

@HiveType(typeId: 5)
class MovieAllDetailDataModel {

  MovieAllDetailDataModel({
    this.info,
    this.movieData,
  });

  @HiveField(0)
  Info? info;

  @HiveField(1)
  MovieData? movieData;

  factory MovieAllDetailDataModel.fromJson(Map<String, dynamic> json) => MovieAllDetailDataModel(
    info: json["info"] == null ? null : Info.fromJson(json["info"]),
    movieData: json["movie_data"] == null ? null : MovieData.fromJson(json["movie_data"]),
  );

  Map<String, dynamic> toJson() => {
    "info": info?.toJson(),
    "movie_data": movieData?.toJson(),
  };

}

@HiveType(typeId: 20)
class Info {
  @HiveField(0)
  dynamic rating;
  @HiveField(1)
  dynamic tmdbUrl;
  @HiveField(2)
  dynamic tmdbId;
  @HiveField(3)
  dynamic name;
  @HiveField(4)
  dynamic oName;
  @HiveField(5)
  dynamic coverBig;
  @HiveField(6)
  dynamic movieImage;
  @HiveField(7)
  dynamic releasedate;
  @HiveField(8)
  dynamic episodeRunTime;
  @HiveField(9)
  dynamic youtubeTrailer;
  @HiveField(10)
  dynamic director;
  @HiveField(11)
  dynamic actors;
  @HiveField(12)
  dynamic cast;
  @HiveField(13)
  dynamic description;
  @HiveField(14)
  dynamic plot;
  @HiveField(15)
  dynamic age;
  @HiveField(16)
  dynamic mpaaRating;
  @HiveField(17)
  dynamic ratingCountKinopoisk;
  @HiveField(18)
  dynamic country;
  @HiveField(19)
  dynamic genre;
  @HiveField(20)
  dynamic backdropPath;
  @HiveField(21)
  dynamic durationSecs;
  @HiveField(22)
  dynamic duration;
  @HiveField(23)
  dynamic video;
  @HiveField(24)
  dynamic audio;
  @HiveField(25)
  dynamic bitrate;

  Info({
    this.tmdbUrl,
    this.tmdbId,
    this.name,
    this.oName,
    this.coverBig,
    this.movieImage,
    this.releasedate,
    this.episodeRunTime,
    this.youtubeTrailer,
    this.director,
    this.actors,
    this.cast,
    this.description,
    this.plot,
    this.age,
    this.mpaaRating,
    this.ratingCountKinopoisk,
    this.country,
    this.genre,
    this.backdropPath,
    this.durationSecs,
    this.duration,
    this.video,
    this.audio,
    this.bitrate,
    this.rating,
  });

  factory Info.fromJson(Map<String, dynamic> json) => Info(
    tmdbUrl: json["tmdb_url"],
    tmdbId: json["tmdb_id"],
    name: json["name"],
    oName: json["o_name"],
    coverBig: json["cover_big"],
    movieImage: json["movie_image"],
    releasedate: json["releasedate"],
    episodeRunTime: json["episode_run_time"],
    youtubeTrailer: json["youtube_trailer"],
    director: json["director"],
    actors: json["actors"],
    cast: json["cast"],
    description: json["description"],
    plot: json["plot"],
    age: json["age"],
    mpaaRating: json["mpaa_rating"],
    ratingCountKinopoisk: json["rating_count_kinopoisk"],
    country: json["country"],
    genre: json["genre"],
    backdropPath: json["backdrop_path"] == null ? [] : List<String>.from(json["backdrop_path"]!.map((x) => x)),
    durationSecs: json["duration_secs"],
    duration: json["duration"],
    bitrate: json["bitrate"],
    rating: json["rating"],
  );

  Map<String, dynamic> toJson() => {
    "tmdb_url": tmdbUrl,
    "tmdb_id": tmdbId,
    "name": name,
    "o_name": oName,
    "cover_big": coverBig,
    "movie_image": movieImage,
    "releasedate": "${releasedate!.year.toString().padLeft(4, '0')}-${releasedate!.month.toString().padLeft(2, '0')}-${releasedate!.day.toString().padLeft(2, '0')}",
    "episode_run_time": episodeRunTime,
    "youtube_trailer": youtubeTrailer,
    "director": director,
    "actors": actors,
    "cast": cast,
    "description": description,
    "plot": plot,
    "age": age,
    "mpaa_rating": mpaaRating,
    "rating_count_kinopoisk": ratingCountKinopoisk,
    "country": country,
    "genre": genre,
    "backdrop_path": backdropPath == null ? [] : List<dynamic>.from(backdropPath!.map((x) => x)),
    "duration_secs": durationSecs,
    "duration": duration,
    "video": video?.toJson(),
    "audio": audio?.toJson(),
    "bitrate": bitrate,
    "rating": rating,
  };
}

@HiveType(typeId: 21)
class Audio {
  @HiveField(0)
  dynamic index;
  @HiveField(1)
  dynamic codecName;
  @HiveField(2)
  dynamic codecLongName;
  @HiveField(3)
  dynamic profile;
  @HiveField(4)
  dynamic codecType;
  @HiveField(5)
  dynamic codecTimeBase;
  @HiveField(6)
  dynamic codecTagString;
  @HiveField(7)
  dynamic codecTag;
  @HiveField(8)
  dynamic sampleFmt;
  @HiveField(9)
  dynamic sampleRate;
  @HiveField(10)
  dynamic channels;
  @HiveField(11)
  dynamic channelLayout;
  @HiveField(12)
  dynamic bitsPerSample;
  @HiveField(13)
  dynamic rFrameRate;
  @HiveField(14)
  dynamic avgFrameRate;
  @HiveField(15)
  dynamic timeBase;
  @HiveField(16)
  dynamic startPts;
  @HiveField(17)
  dynamic startTime;
  @HiveField(18)
  dynamic disposition;
  @HiveField(19)
  dynamic tags;

  Audio({
    this.index,
    this.codecName,
    this.codecLongName,
    this.profile,
    this.codecType,
    this.codecTimeBase,
    this.codecTagString,
    this.codecTag,
    this.sampleFmt,
    this.sampleRate,
    this.channels,
    this.channelLayout,
    this.bitsPerSample,
    this.rFrameRate,
    this.avgFrameRate,
    this.timeBase,
    this.startPts,
    this.startTime,
    this.disposition,
    this.tags,
  });

  factory Audio.fromJson(dynamic json) => Audio(
    index: json["index"],
    codecName: json["codec_name"],
    codecLongName: json["codec_long_name"],
    profile: json["profile"],
    codecType: json["codec_type"],
    codecTimeBase: json["codec_time_base"],
    codecTagString: json["codec_tag_string"],
    codecTag: json["codec_tag"],
    sampleFmt: json["sample_fmt"],
    sampleRate: json["sample_rate"],
    channels: json["channels"],
    channelLayout: json["channel_layout"],
    bitsPerSample: json["bits_per_sample"],
    rFrameRate: json["r_frame_rate"],
    avgFrameRate: json["avg_frame_rate"],
    timeBase: json["time_base"],
    startPts: json["start_pts"],
    startTime: json["start_time"],
    disposition: Map.from(json["disposition"]!).map((k, v) => MapEntry<String, int>(k, v)),
    tags: json["tags"] == null ? null : Tags.fromJson(json["tags"]),
  );

  Map<String, dynamic> toJson() => {
    "index": index,
    "codec_name": codecName,
    "codec_long_name": codecLongName,
    "profile": profile,
    "codec_type": codecType,
    "codec_time_base": codecTimeBase,
    "codec_tag_string": codecTagString,
    "codec_tag": codecTag,
    "sample_fmt": sampleFmt,
    "sample_rate": sampleRate,
    "channels": channels,
    "channel_layout": channelLayout,
    "bits_per_sample": bitsPerSample,
    "r_frame_rate": rFrameRate,
    "avg_frame_rate": avgFrameRate,
    "time_base": timeBase,
    "start_pts": startPts,
    "start_time": startTime,
    "disposition": Map.from(disposition!).map((k, v) => MapEntry<String, dynamic>(k, v)),
    "tags": tags?.toJson(),
  };
}

@HiveType(typeId: 22)
class Tags {
  @HiveField(0)
  dynamic language;
  @HiveField(1)
  dynamic title;
  @HiveField(2)
  dynamic bpsEng;
  @HiveField(3)
  dynamic durationEng;
  @HiveField(4)
  dynamic numberOfFramesEng;
  @HiveField(5)
  dynamic numberOfBytesEng;
  @HiveField(6)
  dynamic statisticsWritingAppEng;
  @HiveField(7)
  dynamic statisticsWritingDateUtcEng;
  @HiveField(8)
  dynamic statisticsTagsEng;
  @HiveField(9)
  dynamic duration;

  Tags({
    this.language,
    this.title,
    this.bpsEng,
    this.durationEng,
    this.numberOfFramesEng,
    this.numberOfBytesEng,
    this.statisticsWritingAppEng,
    this.statisticsWritingDateUtcEng,
    this.statisticsTagsEng,
    this.duration,
  });

  factory Tags.fromJson(dynamic json) => Tags(
    language: json["language"],
    title: json["title"],
    bpsEng: json["BPS-eng"],
    durationEng: json["DURATION-eng"],
    numberOfFramesEng: json["NUMBER_OF_FRAMES-eng"],
    numberOfBytesEng: json["NUMBER_OF_BYTES-eng"],
    statisticsWritingAppEng: json["_STATISTICS_WRITING_APP-eng"],
    statisticsWritingDateUtcEng: json["_STATISTICS_WRITING_DATE_UTC-eng"] == null ? null : DateTime.parse(json["_STATISTICS_WRITING_DATE_UTC-eng"]),
    statisticsTagsEng: json["_STATISTICS_TAGS-eng"],
    duration: json["DURATION"],
  );

  Map<String, dynamic> toJson() => {
    "language": language,
    "title": title,
    "BPS-eng": bpsEng,
    "DURATION-eng": durationEng,
    "NUMBER_OF_FRAMES-eng": numberOfFramesEng,
    "NUMBER_OF_BYTES-eng": numberOfBytesEng,
    "_STATISTICS_WRITING_APP-eng": statisticsWritingAppEng,
    "_STATISTICS_WRITING_DATE_UTC-eng": statisticsWritingDateUtcEng?.toIso8601String(),
    "_STATISTICS_TAGS-eng": statisticsTagsEng,
    "DURATION": duration,
  };
}

@HiveType(typeId: 23)
class Video {
  @HiveField(0)
  dynamic index;
  @HiveField(1)
  dynamic codecName;
  @HiveField(2)
  dynamic codecLongName;
  @HiveField(3)
  dynamic profile;
  @HiveField(4)
  dynamic codecType;
  @HiveField(5)
  dynamic codecTimeBase;
  @HiveField(6)
  dynamic codecTagString;
  @HiveField(7)
  dynamic codecTag;
  @HiveField(8)
  dynamic width;
  @HiveField(9)
  dynamic height;
  @HiveField(10)
  dynamic codedWidth;
  @HiveField(11)
  dynamic codedHeight;
  @HiveField(12)
  dynamic hasBFrames;
  @HiveField(13)
  dynamic sampleAspectRatio;
  @HiveField(14)
  dynamic displayAspectRatio;
  @HiveField(15)
  dynamic pixFmt;
  @HiveField(16)
  dynamic level;
  @HiveField(17)
  dynamic colorRange;
  @HiveField(18)
  dynamic colorSpace;
  @HiveField(19)
  dynamic colorTransfer;
  @HiveField(20)
  dynamic colorPrimaries;
  @HiveField(21)
  dynamic refs;
  @HiveField(22)
  dynamic rFrameRate;
  @HiveField(23)
  dynamic avgFrameRate;
  @HiveField(24)
  dynamic timeBase;
  @HiveField(25)
  dynamic startPts;
  @HiveField(26)
  dynamic startTime;
  @HiveField(27)
  dynamic disposition;
  @HiveField(28)
  dynamic tags;

  Video({
    this.index,
    this.codecName,
    this.codecLongName,
    this.profile,
    this.codecType,
    this.codecTimeBase,
    this.codecTagString,
    this.codecTag,
    this.width,
    this.height,
    this.codedWidth,
    this.codedHeight,
    this.hasBFrames,
    this.sampleAspectRatio,
    this.displayAspectRatio,
    this.pixFmt,
    this.level,
    this.colorRange,
    this.colorSpace,
    this.colorTransfer,
    this.colorPrimaries,
    this.refs,
    this.rFrameRate,
    this.avgFrameRate,
    this.timeBase,
    this.startPts,
    this.startTime,
    this.disposition,
    this.tags,
  });

  factory Video.fromJson(dynamic json) => Video(
    index: json["index"],
    codecName: json["codec_name"],
    codecLongName: json["codec_long_name"],
    profile: json["profile"],
    codecType: json["codec_type"],
    codecTimeBase: json["codec_time_base"],
    codecTagString: json["codec_tag_string"],
    codecTag: json["codec_tag"],
    width: json["width"],
    height: json["height"],
    codedWidth: json["coded_width"],
    codedHeight: json["coded_height"],
    hasBFrames: json["has_b_frames"],
    sampleAspectRatio: json["sample_aspect_ratio"],
    displayAspectRatio: json["display_aspect_ratio"],
    pixFmt: json["pix_fmt"],
    level: json["level"],
    colorRange: json["color_range"],
    colorSpace: json["color_space"],
    colorTransfer: json["color_transfer"],
    colorPrimaries: json["color_primaries"],
    refs: json["refs"],
    rFrameRate: json["r_frame_rate"],
    avgFrameRate: json["avg_frame_rate"],
    timeBase: json["time_base"],
    startPts: json["start_pts"],
    startTime: json["start_time"],
    disposition: Map.from(json["disposition"]!).map((k, v) => MapEntry<String, int>(k, v)),
    tags: json["tags"] == null ? null : Tags.fromJson(json["tags"]),
  );

  Map<String, dynamic> toJson() => {
    "index": index,
    "codec_name": codecName,
    "codec_long_name": codecLongName,
    "profile": profile,
    "codec_type": codecType,
    "codec_time_base": codecTimeBase,
    "codec_tag_string": codecTagString,
    "codec_tag": codecTag,
    "width": width,
    "height": height,
    "coded_width": codedWidth,
    "coded_height": codedHeight,
    "has_b_frames": hasBFrames,
    "sample_aspect_ratio": sampleAspectRatio,
    "display_aspect_ratio": displayAspectRatio,
    "pix_fmt": pixFmt,
    "level": level,
    "color_range": colorRange,
    "color_space": colorSpace,
    "color_transfer": colorTransfer,
    "color_primaries": colorPrimaries,
    "refs": refs,
    "r_frame_rate": rFrameRate,
    "avg_frame_rate": avgFrameRate,
    "time_base": timeBase,
    "start_pts": startPts,
    "start_time": startTime,
    "disposition": Map.from(disposition!).map((k, v) => MapEntry<String, dynamic>(k, v)),
    "tags": tags?.toJson(),
  };
}

@HiveType(typeId: 24)
class MovieData {
  @HiveField(0)
  dynamic streamId;
  @HiveField(1)
  dynamic name;
  @HiveField(2)
  dynamic added;
  @HiveField(3)
  dynamic categoryId;
  @HiveField(4)
  dynamic containerExtension;
  @HiveField(5)
  dynamic customSid;
  @HiveField(6)
  dynamic directSource;

  MovieData({
    this.streamId,
    this.name,
    this.added,
    this.categoryId,
    this.containerExtension,
    this.customSid,
    this.directSource,
  });

  factory MovieData.fromJson(dynamic json) => MovieData(
    streamId: json["stream_id"],
    name: json["name"],
    added: json["added"],
    categoryId: json["category_id"],
    containerExtension: json["container_extension"],
    customSid: json["custom_sid"],
    directSource: json["direct_source"],
  );

  Map<String, dynamic> toJson() => {
    "stream_id": streamId,
    "name": name,
    "added": added,
    "category_id": categoryId,
    "container_extension": containerExtension,
    "custom_sid": customSid,
    "direct_source": directSource,
  };
}
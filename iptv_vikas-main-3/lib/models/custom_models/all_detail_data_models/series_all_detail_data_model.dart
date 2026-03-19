
import 'package:hive_flutter/hive_flutter.dart';

part 'series_all_detail_data_model.g.dart';

@HiveType(typeId: 11)
class SeriesAllDetailDataModel {

  @HiveField(0)
  List<dynamic>? seasons;

  @HiveField(1)
  SeriesAllDetailModelInfo? info;

  @HiveField(2)
  Map<String, List<Episode>>? episodes;

  SeriesAllDetailDataModel({
    this.seasons,
    this.info,
    this.episodes,
  });

  factory SeriesAllDetailDataModel.fromJson(dynamic json) => SeriesAllDetailDataModel(
    seasons: json["seasons"] == null ? [] : List<dynamic>.from(json["seasons"].map((x) => x)),
    info: json["info"] == null ? null : SeriesAllDetailModelInfo.fromJson(json["info"]),
    episodes: Map.from(json["episodes"]).map((k, v) => MapEntry<String, List<Episode>>(k, List<Episode>.from(v.map((x) => Episode.fromJson(x))))),
  );

  Map<String, dynamic> toJson() => {
    "seasons": seasons == null ? [] : List<dynamic>.from(seasons!.map((x) => x)),
    "info": info?.toJson(),
    "episodes": Map.from(episodes!).map((k, v) => MapEntry<String, dynamic>(k, List<dynamic>.from(v.map((x) => x.toJson())))),
  };
}

@HiveType(typeId: 12)
class Episode {
  @HiveField(0)
  dynamic id;
  @HiveField(1)
  dynamic episodeNum;
  @HiveField(2)
  dynamic title;
  @HiveField(3)
  dynamic containerExtension;
  @HiveField(4)
  dynamic info;
  @HiveField(5)
  dynamic customSid;
  @HiveField(6)
  dynamic added;
  @HiveField(7)
  dynamic season;
  @HiveField(8)
  dynamic directSource;

  Episode({
    this.id,
    this.episodeNum,
    this.title,
    this.containerExtension,
    this.info,
    this.customSid,
    this.added,
    this.season,
    this.directSource,
  });

  factory Episode.fromJson(dynamic json) => Episode(
    id: json["id"],
    episodeNum: json["episode_num"],
    title: json["title"],
    containerExtension: json["container_extension"],
    info: json["info"] == null || json["info"].isEmpty ? null : EpisodeInfo.fromJson(json["info"]),
    customSid: json["custom_sid"],
    added: json["added"],
    season: json["season"],
    directSource: json["direct_source"],
  );

  Map<String, dynamic> toJson() => {
    "id": id,
    "episode_num": episodeNum,
    "title": title,
    "container_extension": containerExtension,
    "info": info?.toJson(),
    "custom_sid": customSid,
    "added": added,
    "season": season,
    "direct_source": directSource,
  };
}

@HiveType(typeId: 13)
class EpisodeInfo {
  @HiveField(0)
  dynamic releasedate;
  @HiveField(1)
  dynamic plot;
  @HiveField(2)
  dynamic durationSecs;
  @HiveField(3)
  dynamic duration;
  @HiveField(4)
  dynamic movieImage;
  @HiveField(5)
  dynamic video;
  @HiveField(6)
  dynamic audio;
  @HiveField(7)
  dynamic bitrate;
  @HiveField(8)
  dynamic rating;
  @HiveField(9)
  dynamic season;
  @HiveField(10)
  dynamic tmdbId;

  EpisodeInfo({
    this.releasedate,
    this.plot,
    this.durationSecs,
    this.duration,
    this.movieImage,
    this.video,
    this.audio,
    this.bitrate,
    this.rating,
    this.season,
    this.tmdbId,
  });

  factory EpisodeInfo.fromJson(dynamic json) => EpisodeInfo(
    releasedate: json["releasedate"],
    plot: json["plot"],
    durationSecs: json["duration_secs"],
    duration: json["duration"],
    movieImage: json["movie_image"],
    bitrate: json["bitrate"],
    rating: json["rating"],
    season: json["season"],
    tmdbId: json["tmdb_id"],
  );

  Map<String, dynamic> toJson() => {
    "releasedate": releasedate,
    "plot": plot,
    "duration_secs": durationSecs,
    "duration": duration,
    "movie_image": movieImage,
    "video": video?.toJson(),
    "audio": audio?.toJson(),
    "bitrate": bitrate,
    "rating": rating,
    "season": season,
    "tmdb_id": tmdbId,
  };
}

@HiveType(typeId: 14)
class SeriesAudio {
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

  SeriesAudio({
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

  factory SeriesAudio.fromJson(dynamic json) => SeriesAudio(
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
    disposition: Map.from(json["disposition"]).map((k, v) => MapEntry<String, int>(k, v)),
    tags: json["tags"] == null ? null : SeriesTags.fromJson(json["tags"]),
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

@HiveType(typeId: 15)
class SeriesTags {
  @HiveField(0)
  dynamic handlerName;
  @HiveField(1)
  dynamic duration;
  @HiveField(2)
  dynamic encoder;
  @HiveField(3)
  dynamic language;

  SeriesTags({
    this.handlerName,
    this.duration,
    this.encoder,
    this.language,
  });

  factory SeriesTags.fromJson(dynamic json) => SeriesTags(
    handlerName: json["HANDLER_NAME"],
    duration: json["DURATION"],
    encoder: json["ENCODER"],
    language: json["language"],
  );

  Map<String, dynamic> toJson() => {
    "HANDLER_NAME": handlerName,
    "DURATION": duration,
    "ENCODER": encoder,
    "language": language,
  };
}

@HiveType(typeId: 16)
class SeriesVideo {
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
  dynamic chromaLocation;
  @HiveField(22)
  dynamic fieldOrder;
  @HiveField(23)
  dynamic refs;
  @HiveField(24)
  dynamic isAvc;
  @HiveField(25)
  dynamic nalLengthSize;
  @HiveField(26)
  dynamic rFrameRate;
  @HiveField(27)
  dynamic avgFrameRate;
  @HiveField(28)
  dynamic timeBase;
  @HiveField(29)
  dynamic startPts;
  @HiveField(30)
  dynamic startTime;
  @HiveField(31)
  dynamic bitsPerRawSample;
  @HiveField(32)
  dynamic disposition;
  @HiveField(33)
  dynamic tags;

  SeriesVideo({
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
    this.chromaLocation,
    this.fieldOrder,
    this.refs,
    this.isAvc,
    this.nalLengthSize,
    this.rFrameRate,
    this.avgFrameRate,
    this.timeBase,
    this.startPts,
    this.startTime,
    this.bitsPerRawSample,
    this.disposition,
    this.tags,
  });

  factory SeriesVideo.fromJson(dynamic json) => SeriesVideo(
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
    chromaLocation: json["chroma_location"],
    fieldOrder: json["field_order"],
    refs: json["refs"],
    isAvc: json["is_avc"],
    nalLengthSize: json["nal_length_size"],
    rFrameRate: json["r_frame_rate"],
    avgFrameRate: json["avg_frame_rate"],
    timeBase: json["time_base"],
    startPts: json["start_pts"],
    startTime: json["start_time"],
    bitsPerRawSample: json["bits_per_raw_sample"],
    disposition: Map.from(json["disposition"]).map((k, v) => MapEntry<String, int>(k, v)),
    tags: json["tags"] == null ? null : SeriesTags.fromJson(json["tags"]),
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
    "chroma_location": chromaLocation,
    "field_order": fieldOrder,
    "refs": refs,
    "is_avc": isAvc,
    "nal_length_size": nalLengthSize,
    "r_frame_rate": rFrameRate,
    "avg_frame_rate": avgFrameRate,
    "time_base": timeBase,
    "start_pts": startPts,
    "start_time": startTime,
    "bits_per_raw_sample": bitsPerRawSample,
    "disposition": Map.from(disposition).map((k, v) => MapEntry<String, dynamic>(k, v)),
    "tags": tags?.toJson(),
  };
}

@HiveType(typeId: 17)
class SeriesAllDetailModelInfo {
  @HiveField(0)
  dynamic name;
  @HiveField(1)
  dynamic cover;
  @HiveField(2)
  dynamic plot;
  @HiveField(3)
  dynamic cast;
  @HiveField(4)
  dynamic director;
  @HiveField(5)
  dynamic genre;
  @HiveField(6)
  dynamic releaseDate;
  @HiveField(7)
  dynamic lastModified;
  @HiveField(8)
  dynamic rating;
  @HiveField(9)
  dynamic rating5Based;
  @HiveField(10)
  dynamic backdropPath;
  @HiveField(11)
  dynamic youtubeTrailer;
  @HiveField(12)
  dynamic episodeRunTime;
  @HiveField(13)
  dynamic categoryId;
  @HiveField(14)
  dynamic tmdbId;

  SeriesAllDetailModelInfo({
    this.name,
    this.cover,
    this.plot,
    this.cast,
    this.director,
    this.genre,
    this.releaseDate,
    this.lastModified,
    this.rating,
    this.rating5Based,
    this.backdropPath,
    this.youtubeTrailer,
    this.episodeRunTime,
    this.categoryId,
    this.tmdbId,
  });

  factory SeriesAllDetailModelInfo.fromJson(dynamic json) => SeriesAllDetailModelInfo(
    name: json["name"],
    cover: json["cover"],
    plot: json["plot"],
    cast: json["cast"],
    director: json["director"],
    genre: json["genre"],
    releaseDate: json["releaseDate"],
    lastModified: json["last_modified"],
    rating: json["rating"],
    rating5Based: json["rating_5based"],
    backdropPath: json["backdrop_path"],
    youtubeTrailer: json["youtube_trailer"],
    episodeRunTime: json["episode_run_time"],
    categoryId: json["category_id"],
    tmdbId: json["tmdb"],
  );

  Map<String, dynamic> toJson() => {
    "name": name,
    "cover": cover,
    "plot": plot,
    "cast": cast,
    "director": director,
    "genre": genre,
    "releaseDate": releaseDate,
    "last_modified": lastModified,
    "rating": rating,
    "rating_5based": rating5Based,
    "backdrop_path": backdropPath,
    "youtube_trailer": youtubeTrailer,
    "episode_run_time": episodeRunTime,
    "category_id": categoryId,
    "tmdb": tmdbId,
  };
}

class EnumValues<T> {
  Map<String, T> map;
  late Map<T, String> reverseMap;

  EnumValues(this.map);

  Map<T, String> get reverse {
    reverseMap = map.map((k, v) => MapEntry(v, k));
    return reverseMap;
  }
}

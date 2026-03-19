/// Enum representing different types of video content
enum StreamType {
  /// Live TV streams (IPTV channels)
  liveTV,
  
  /// On-demand movies
  movie,
  
  /// TV series episodes
  series,
}

extension StreamTypeExtension on StreamType {
  /// Returns true if this is a live stream (no seeking allowed)
  bool get isLive => this == StreamType.liveTV;
  
  /// Returns true if this is on-demand content (seeking allowed)
  bool get isOnDemand => this == StreamType.movie || this == StreamType.series;
  
  /// Returns the appropriate video extension for this stream type
  String get defaultExtension {
    switch (this) {
      case StreamType.liveTV:
        return 'ts';
      case StreamType.movie:
      case StreamType.series:
        return 'mp4';
    }
  }
  
  /// Returns the cache size in bytes for this stream type
  int get cacheSize {
    switch (this) {
      case StreamType.liveTV:
        return 5 * 1024 * 1024; // 5MB for live
      case StreamType.movie:
      case StreamType.series:
        return 100 * 1024 * 1024; // 100MB for on-demand
    }
  }
}

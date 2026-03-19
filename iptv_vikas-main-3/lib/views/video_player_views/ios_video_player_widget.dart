import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:path_provider/path_provider.dart'; // ✅ ADD THIS for temp directory

/// iOS Video Player using media_kit (supports MKV and other formats)
class IosVideoPlayerWidget extends StatefulWidget {
  final List<String> videoUrls; // List of URLs to try (fallback support)
  final String? httpReferrer;
  final String? httpUserAgent;
  final bool isLiveStream;
  final double? resumePosition;
  final Function(Duration position, Duration duration)? onProgress;
  final Function()? onInitialized;
  final Function()? onPlay;
  final Function()? onPause;
  final Function()? onBufferingStart;
  final Function()? onBufferingEnd;
  final Function(String error)? onError;
  final Function()? onFinished;
  final Function(List<Map<String, dynamic>> tracks)? onSubtitleTracksChanged;

  const IosVideoPlayerWidget({
    super.key,
    required this.videoUrls,
    this.httpReferrer,
    this.httpUserAgent,
    this.isLiveStream = false,
    this.resumePosition,
    this.onProgress,
    this.onInitialized,
    this.onPlay,
    this.onPause,
    this.onBufferingStart,
    this.onBufferingEnd,
    this.onError,
    this.onFinished,
    this.onSubtitleTracksChanged,
  });

  @override
  State<IosVideoPlayerWidget> createState() => IosVideoPlayerWidgetState();
}

class IosVideoPlayerWidgetState extends State<IosVideoPlayerWidget> {
  late final Player _player;
  late final VideoController _controller;
  
  final RxBool isPlaying = false.obs;
  final RxBool isBuffering = true.obs;
  final RxDouble currentPosition = 0.0.obs;
  final RxDouble totalDuration = 0.0.obs;
  
  int _currentUrlIndex = 0;
  bool _hasInitialized = false;
  
  // Live stream reconnection
  bool _isReconnecting = false;
  Timer? _reconnectTimer;
  int _reconnectCount = 0;
  static const int _maxReconnects = 50;
  String? _activeUrl; // Track the currently playing URL for channel switching

  // ✅ NEW: Subtitle variables
  String? _currentSubtitleSource;
  String _currentSubtitleLanguage = 'en';
  
  StreamSubscription? _playingSubscription;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _bufferingSubscription;
  StreamSubscription? _completedSubscription;
  StreamSubscription? _errorSubscription;
  StreamSubscription? _tracksSubscription;
  final Map<String, SubtitleTrack> _embeddedSubtitleTracks = <String, SubtitleTrack>{};

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }
  
  String get _currentUrl => widget.videoUrls[_currentUrlIndex];

  void _initializePlayer() {
    debugPrint('[IosVideoPlayer] Initializing with URLs: ${widget.videoUrls.join(" -> ")}');
    debugPrint('[IosVideoPlayer] Trying URL ${_currentUrlIndex + 1}/${widget.videoUrls.length}: $_currentUrl');
    
    _player = Player(
      configuration: const PlayerConfiguration(
        bufferSize: 32 * 1024 * 1024, // 32MB buffer
      ),
    );
    _controller = VideoController(_player);
    
    // Configure mpv options for live streams before opening media
    if (widget.isLiveStream) {
      _configureLiveStreamOptions();
    }
    
    // Setup event listeners
    _playingSubscription = _player.stream.playing.listen((playing) {
      isPlaying.value = playing;
      if (playing) {
        _reconnectCount = 0; // Reset reconnect count on successful playback
        widget.onPlay?.call();
      } else {
        widget.onPause?.call();
      }
    });
    
    _positionSubscription = _player.stream.position.listen((position) {
      currentPosition.value = position.inSeconds.toDouble();
      // Reset reconnect count when we get meaningful progress
      if (widget.isLiveStream && position.inSeconds > 3) {
        _reconnectCount = 0;
      }
      widget.onProgress?.call(position, Duration(seconds: totalDuration.value.toInt()));
    });
    
    _durationSubscription = _player.stream.duration.listen((duration) {
      totalDuration.value = duration.inSeconds.toDouble();
      if (duration.inSeconds > 0 && !_hasInitialized) {
        _hasInitialized = true;
        isBuffering.value = false;
        widget.onInitialized?.call();
        debugPrint('[IosVideoPlayer] Initialized - duration: ${duration.inSeconds}s, isLive: ${widget.isLiveStream}');
      }
    });
    
    _bufferingSubscription = _player.stream.buffering.listen((buffering) {
      isBuffering.value = buffering;
      if (buffering) {
        widget.onBufferingStart?.call();
      } else {
        widget.onBufferingEnd?.call();
      }
    });
    
    _completedSubscription = _player.stream.completed.listen((completed) {
      if (completed) {
        debugPrint('[IosVideoPlayer] Playback completed (isLive: ${widget.isLiveStream})');
        if (widget.isLiveStream) {
          // Live streams should auto-reconnect, not signal "finished"
          _reconnectLiveStream();
        } else {
          widget.onFinished?.call();
        }
      }
    });
    
    _errorSubscription = _player.stream.error.listen((error) {
      if (error.isNotEmpty) {
        debugPrint('[IosVideoPlayer] Error: $error');
        
        // Ignore non-fatal audio warnings - video can still play without audio
        if (error.contains('audio device') || error.contains('no sound')) {
          debugPrint('[IosVideoPlayer] Ignoring non-fatal audio warning');
          return;
        }
        
        // For live streams, try reconnecting on error
        if (widget.isLiveStream && _hasInitialized) {
          debugPrint('[IosVideoPlayer] Live stream error - will reconnect');
          _reconnectLiveStream();
          return;
        }
        
        // Only try fallback if video hasn't initialized yet
        if (!_hasInitialized && _currentUrlIndex < widget.videoUrls.length - 1) {
          _currentUrlIndex++;
          debugPrint('[IosVideoPlayer] Trying fallback URL ${_currentUrlIndex + 1}/${widget.videoUrls.length}: $_currentUrl');
          _openMedia();
        } else if (!_hasInitialized) {
          // All URLs failed and video never initialized
          widget.onError?.call(error);
        }
        // If video has initialized, ignore errors (stream might recover)
      }
    });

    _tracksSubscription = _player.stream.tracks.listen((tracks) {
      final subtitleTracks = tracks.subtitle
          .where((track) => track.id != 'auto' && track.id != 'no')
          .toList();

      _embeddedSubtitleTracks
        ..clear()
        ..addEntries(subtitleTracks.map((track) => MapEntry(track.id, track)));

      debugPrint(
        '[IosVideoPlayer] Embedded subtitle tracks detected: '
        '${subtitleTracks.map((track) => '${track.id}:${track.language ?? track.title ?? 'unknown'}').join(', ')}',
      );

      widget.onSubtitleTracksChanged?.call(
        subtitleTracks.map((track) {
          final language = track.language ?? 'unknown';
          return {
            'id': track.id,
            'name': track.title ?? (language == 'unknown' ? 'Embedded subtitle' : language.toUpperCase()),
            'language': language,
          };
        }).toList(),
      );
    });
    
    // Open media with headers
    _openMedia();
  }

  /// Configure mpv options for live IPTV stream handling
  Future<void> _configureLiveStreamOptions() async {
    try {
      // Access the native mpv player to set live stream options
      final platform = _player.platform;
      if (platform is NativePlayer) {
        // Increase demuxer buffer for live streams
        await platform.setProperty('cache', 'yes');
        await platform.setProperty('cache-secs', '30');
        await platform.setProperty('demuxer-max-bytes', '50MiB');
        await platform.setProperty('demuxer-max-back-bytes', '15MiB');
        // Tell mpv this is not seekable (live stream)
        await platform.setProperty('force-seekable', 'no');
        // FFmpeg reconnect options for HTTP streams
        await platform.setProperty('stream-lavf-o',
            'reconnect=1,reconnect_streamed=1,reconnect_delay_max=5,reconnect_on_network_error=1');
        debugPrint('[IosVideoPlayer] Live stream mpv options configured successfully');
      }
    } catch (e) {
      debugPrint('[IosVideoPlayer] Could not set live stream mpv options: $e');
    }
  }

  /// Auto-reconnect for live streams when playback completes or errors
  void _reconnectLiveStream() {
    if (_isReconnecting || !mounted) return;
    _isReconnecting = true;
    _reconnectCount++;

    if (_reconnectCount > _maxReconnects) {
      debugPrint('[IosVideoPlayer] Max reconnects ($_maxReconnects) reached');
      _isReconnecting = false;
      widget.onError?.call('Live stream disconnected after $_maxReconnects attempts');
      return;
    }

    // Progressive delay: 1s, 2s, 3s... up to 5s max
    final delaySec = _reconnectCount.clamp(1, 5);
    debugPrint('[IosVideoPlayer] Live stream reconnecting in ${delaySec}s (attempt $_reconnectCount/$_maxReconnects)...');
    widget.onBufferingStart?.call();

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySec), () {
      if (mounted) {
        _hasInitialized = false;
        _openMedia();
        _isReconnecting = false;
      }
    });
  }

  void _openMedia({String? overrideUrl}) {
    final url = overrideUrl ?? _activeUrl ?? _currentUrl;
    if (overrideUrl != null) {
      _activeUrl = overrideUrl;
    }
    
    final headers = <String, String>{
      'User-Agent': widget.httpUserAgent ?? 
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148',
    };
    
    if (widget.httpReferrer != null) {
      headers['Referer'] = '${widget.httpReferrer}/';
    }
    
    debugPrint('[IosVideoPlayer] Opening media: $url (isLive: ${widget.isLiveStream})');
    _player.open(
      Media(url, httpHeaders: headers),
      play: true,
    );
    
    // Resume if needed (not for live streams)
    if (!widget.isLiveStream && widget.resumePosition != null && widget.resumePosition! > 0) {
      Future.delayed(const Duration(milliseconds: 500), () {
        seekTo(widget.resumePosition!);
      });
    }
  }

  /// Change the media URL (used for channel switching on iOS)
  void changeMedia(String url) {
    debugPrint('[IosVideoPlayer] Changing media to: $url');
    _reconnectTimer?.cancel();
    _isReconnecting = false;
    _reconnectCount = 0;
    _hasInitialized = false;
    _currentUrlIndex = 0;
    isBuffering.value = true;
    widget.onBufferingStart?.call();
    _openMedia(overrideUrl: url);

    // ✅ NEW: Restore subtitle state after media change
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_currentSubtitleSource != null) {
        setSubtitles(_currentSubtitleSource, _currentSubtitleLanguage);
      }
    });
  }

  // Public methods for external control
  void play() {
    _player.play();
  }

  void pause() {
    _player.pause();
  }

  void seekTo(double seconds) {
    _player.seek(Duration(seconds: seconds.toInt()));
  }

  void seekForward(int seconds) {
    final newPos = currentPosition.value + seconds;
    seekTo(newPos.clamp(0, totalDuration.value));
  }

  void seekBackward(int seconds) {
    final newPos = currentPosition.value - seconds;
    seekTo(newPos.clamp(0, totalDuration.value));
  }

  void setVolume(double volume) {
    _player.setVolume(volume * 100); // media_kit uses 0-100
  }

  void setPlaybackSpeed(double speed) {
    _player.setRate(speed);
  }

  // ✅ FIXED: Set subtitles method with null safety
    // ✅ FINAL VERSION
  void setSubtitles(String? subtitleSource, String language) {
    _currentSubtitleSource = subtitleSource;
    _currentSubtitleLanguage = language;
    
    if (subtitleSource == null || subtitleSource.isEmpty) {
      _player.setSubtitleTrack(SubtitleTrack.no());
      debugPrint('[IosVideoPlayer] Subtitles disabled');
    } else if (subtitleSource.startsWith('embedded:')) {
      final trackId = subtitleSource.substring('embedded:'.length);
      final track = _embeddedSubtitleTracks[trackId];
      if (track == null) {
        debugPrint('[IosVideoPlayer] Embedded subtitle track not found: $trackId');
        return;
      }
      _player.setSubtitleTrack(track);
      debugPrint('[IosVideoPlayer] Embedded subtitles enabled: $trackId');
    } else if (subtitleSource.startsWith('http')) {
      try {
        _player.setSubtitleTrack(
          SubtitleTrack.uri(
            subtitleSource,
            language: language,
            title: language.toUpperCase(),
          ),
        );
        debugPrint('[IosVideoPlayer] External subtitles enabled: $subtitleSource');
      } catch (e) {
        debugPrint('[IosVideoPlayer] Error setting subtitles: $e');
      }
    } else {
      debugPrint('[IosVideoPlayer] Sample subtitles enabled (language: $language)');
      _saveAndLoadSubtitles(subtitleSource, language);
    }
  }

  // ✅ FIXED: Helper to save subtitle content to temp file and load
   // ✅ FIXED: Helper to save subtitle content to temp file and load
  void _saveAndLoadSubtitles(String content, String language) async {
    try {
      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final subDir = Directory('${tempDir.path}/subtitles');
      
      // Create directory if it doesn't exist
      if (!await subDir.exists()) {
        await subDir.create(recursive: true);
      }
      
      // Create subtitle file
      final tempFile = File('${subDir.path}/subtitle_$language.srt');
      await tempFile.writeAsString(content);
      
      // Load the subtitle file
      if (await tempFile.exists()) {
        final fileUri = tempFile.uri.toString();
        _player.setSubtitleTrack(
          SubtitleTrack.uri(
            fileUri,
            language: language,
            title: language.toUpperCase(),
          ),
        );
        debugPrint('[IosVideoPlayer] Loaded subtitles from temp file: $fileUri');
      } else {
        debugPrint('[IosVideoPlayer] Subtitle file not created');
      }
    } catch (e) {
      debugPrint('[IosVideoPlayer] Error saving/loading subtitles: $e');
    }
  }

  bool _disposed = false;

  /// Explicitly stop and dispose the player (call before orientation change)
  Future<void> disposePlayer() async {
    if (_disposed) return;
    _disposed = true;
    debugPrint('[IosVideoPlayer] Explicit disposePlayer called');
    _reconnectTimer?.cancel();
    _playingSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _bufferingSubscription?.cancel();
    _completedSubscription?.cancel();
    _errorSubscription?.cancel();
    _tracksSubscription?.cancel();
    await _player.stop();
    await _player.dispose();
  }

  @override
  void dispose() {
    if (!_disposed) {
      debugPrint('[IosVideoPlayer] Disposing');
      _reconnectTimer?.cancel();
      _playingSubscription?.cancel();
      _positionSubscription?.cancel();
      _durationSubscription?.cancel();
      _bufferingSubscription?.cancel();
      _completedSubscription?.cancel();
      _errorSubscription?.cancel();
      _tracksSubscription?.cancel();
      _player.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Video widget
        Video(
          controller: _controller,
          fill: Colors.black,
          controls: NoVideoControls, // We use custom controls
        ),
        
        // Buffering indicator
        Obx(() => isBuffering.value
            ? const CircularProgressIndicator(
                color: AppColors.primaryColor,
                strokeWidth: 3,
              )
            : const SizedBox.shrink()),
      ],
    );
  }
}

/// No controls overlay for media_kit
Widget NoVideoControls(VideoState state) {
  return const SizedBox.shrink();
}

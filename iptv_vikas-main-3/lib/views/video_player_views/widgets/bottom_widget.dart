import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/services/cast_service.dart';
import 'package:quick_iptv_player/view_models/settings_view_model.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../../routes/app_pages.dart';

class BottomWidget extends StatefulWidget {
  const BottomWidget({
    super.key,
    required this.type,
    required this.havePiPMode,
    this.onPipPressed,
    this.onNextEpisodePressed,
    this.playbackContext,
  });

  final String? type;
  final bool havePiPMode;
  final VoidCallback? onPipPressed;
  final VoidCallback? onNextEpisodePressed;
  final List<dynamic>? playbackContext;

  @override
  State<BottomWidget> createState() => _BottomWidgetState();
}

class _BottomWidgetState extends State<BottomWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final SettingsViewModel settingsViewModel = Get.find();
  final CastService _castService = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  OverlayEntry? _aspectRatioToastEntry;
  Timer? _aspectRatioToastTimer;

  bool get _isLiveTv => (widget.type ?? '').toLowerCase().contains('live');
  bool get _isSeries => (widget.type ?? '').toLowerCase().contains('series');

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.isPlaying);
    _listen(videoPlayerViewModel.showVolumeOverlay);
    _listen(videoPlayerViewModel.isFullscreen);
    _listen(videoPlayerViewModel.isInPipMode);
    _listen(videoPlayerViewModel.hasNextEpisode);
    _listen(videoPlayerViewModel.nextEpisodeTitle);
    _listen(videoPlayerViewModel.nextEpisodePayloadRx);
    _listen(videoPlayerViewModel.selectedAspectRatio);
    _listen(settingsViewModel.enablePip);
    _listen(_castService.isCasting);
    _listen(_castService.remotePlayerState);
  }

  void _listen(dynamic rx) {
    _subscriptions.add(rx.listen((_) {
      if (mounted) {
        setState(() {});
      }
    }));
  }

  @override
  void dispose() {
    _removeAspectRatioToast();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value) {
      return const Offstage();
    }

    return Positioned.fill(
      child: Stack(
        children: [
          Align(
            alignment: const Alignment(0, 0.12),
            child: SafeArea(
              child: _isLiveTv
                  ? _mainPlayPauseButton()
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _circleIcon(
                          icon: Icons.replay_10_rounded,
                          onTap: _seekBackward10Seconds,
                        ),
                        const SizedBox(width: 42),
                        _mainPlayPauseButton(),
                        const SizedBox(width: 42),
                        _circleIcon(
                          icon: Icons.forward_10_rounded,
                          onTap: _seekForward10Seconds,
                        ),
                      ],
                    ),
            ),
          ),
          Positioned(
            right: 18,
            bottom: _isLiveTv ? 58 : 96,
            child: SafeArea(
              top: false,
              left: false,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: _buildBottomRightActions(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBottomRightActions() {
    final List<Widget> items = [];

    if (_isSeries) {
      if (videoPlayerViewModel.showNextEpisodeButton) {
        items.add(
          _actionSpacing(
            _labeledActionButton(
              icon: Icons.skip_next_rounded,
              label: 'Next Episode',
              onTap: widget.onNextEpisodePressed,
            ),
          ),
        );
      }

      items.add(
        _actionSpacing(
          _aspectRatioActionButton(onTap: _handleAspectRatioPressed),
        ),
      );

      if (widget.havePiPMode &&
          settingsViewModel.enablePip.value &&
          !_castService.isCasting.value &&
          !_castService.isConnecting.value) {
        items.add(
          _actionSpacing(
            _squareIcon(
              icon: Icons.picture_in_picture_alt_rounded,
              onTap: _handlePipPressed,
            ),
          ),
        );
      }

      if (videoPlayerViewModel.showMultiscreenButton) {
        items.add(
          _actionSpacing(
            _squareIcon(
              icon: Icons.space_dashboard_outlined,
              onTap: _handleMultiscreenPressed,
            ),
          ),
        );
      }

      items.add(
        _squareIcon(
          icon: videoPlayerViewModel.isFullscreen.value
              ? Icons.fullscreen_exit_rounded
              : Icons.fullscreen_rounded,
          onTap: _handleFullscreenPressed,
        ),
      );

      return items;
    }

    if (_isLiveTv) {
      items.add(
        _actionSpacing(
          _aspectRatioActionButton(onTap: _handleAspectRatioPressed),
        ),
      );

      if (widget.havePiPMode &&
          settingsViewModel.enablePip.value &&
          !_castService.isCasting.value &&
          !_castService.isConnecting.value) {
        items.add(
          _actionSpacing(
            _squareIcon(
              icon: Icons.picture_in_picture_alt_rounded,
              onTap: _handlePipPressed,
            ),
          ),
        );
      }

      if (videoPlayerViewModel.showMultiscreenButton) {
        items.add(
          _actionSpacing(
            _squareIcon(
              icon: Icons.space_dashboard_outlined,
              onTap: _handleMultiscreenPressed,
            ),
          ),
        );
      }

      items.add(
        _squareIcon(
          icon: videoPlayerViewModel.isFullscreen.value
              ? Icons.fullscreen_exit_rounded
              : Icons.fullscreen_rounded,
          onTap: _handleFullscreenPressed,
        ),
      );

      return items;
    }

    items.add(
      _actionSpacing(
        _aspectRatioActionButton(onTap: _handleAspectRatioPressed),
      ),
    );

    if (widget.havePiPMode &&
        settingsViewModel.enablePip.value &&
        !_castService.isCasting.value &&
        !_castService.isConnecting.value) {
      items.add(
        _actionSpacing(
          _squareIcon(
            icon: Icons.picture_in_picture_alt_rounded,
            onTap: _handlePipPressed,
          ),
        ),
      );
    }

    if (videoPlayerViewModel.showMultiscreenButton) {
      items.add(
        _actionSpacing(
          _squareIcon(
            icon: Icons.space_dashboard_outlined,
            onTap: _handleMultiscreenPressed,
          ),
        ),
      );
    }

    items.add(
      _squareIcon(
        icon: videoPlayerViewModel.isFullscreen.value
            ? Icons.fullscreen_exit_rounded
            : Icons.fullscreen_rounded,
        onTap: _handleFullscreenPressed,
      ),
    );

    return items;
  }

  Widget _actionSpacing(Widget child) {
    return Padding(
      padding: const EdgeInsets.only(right: 18),
      child: child,
    );
  }

  Widget _mainPlayPauseButton() {
    final bool isCastActive = _castService.isCasting.value;
    final String remoteState = _castService.remotePlayerState.value;
    final bool showPauseIcon = isCastActive
        ? remoteState == 'PLAYING' || remoteState == 'BUFFERING'
        : videoPlayerViewModel.isPlaying.value;

    return GestureDetector(
      onTap: videoPlayerViewModel.togglePlayPause,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Center(
          child: Icon(
            showPauseIcon ? Icons.pause_rounded : Icons.play_arrow_rounded,
            color: Colors.white,
            size: 42,
          ),
        ),
      ),
    );
  }

  Widget _circleIcon({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Center(
          child: Icon(
            icon,
            color: Colors.white,
            size: 34,
          ),
        ),
      ),
    );
  }

  Widget _squareIcon({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Center(
          child: Icon(
            icon,
            color: Colors.white,
            size: 30,
          ),
        ),
      ),
    );
  }

  Widget _labeledActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 34),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.26),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontFamily: 'youtubeSansSemiBold',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _aspectRatioActionButton({
    required VoidCallback? onTap,
  }) {
    return _squareIcon(
      icon: Icons.aspect_ratio_rounded,
      onTap: onTap,
    );
  }

  void _seekForward10Seconds() {
    videoPlayerViewModel.tenSecondsForwardOrBackwardVideo(true, 10);
  }

  void _seekBackward10Seconds() {
    videoPlayerViewModel.tenSecondsForwardOrBackwardVideo(false, 10);
  }

  void _handlePipPressed() {
    if (videoPlayerViewModel.isPlayerTransitionActive) {
      return;
    }
    if (_castService.isCasting.value || _castService.isConnecting.value) {
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
      Get.snackbar(
        'Casting Active',
        'Keep this screen open while casting live video so the LED stream stays stable.',
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
      return;
    }
    widget.onPipPressed?.call();
  }

  void _handleFullscreenPressed() {
    if (videoPlayerViewModel.isPlayerTransitionActive) {
      return;
    }
    videoPlayerViewModel.toggleFullscreen();
  }

  void _handleMultiscreenPressed() {
    if (videoPlayerViewModel.isPlayerTransitionActive) {
      return;
    }

    Get.toNamed(
      Routes.multiScreenView,
      arguments: [
        'multiScreen',
        widget.playbackContext ?? const <dynamic>[],
      ],
    );
  }

  void _handleAspectRatioPressed() {
    if (videoPlayerViewModel.isPlayerTransitionActive) {
      return;
    }
    videoPlayerViewModel.cycleAspectRatio();
    _showAspectRatioToast(videoPlayerViewModel.getCurrentAspectRatioName());
  }

  void _showAspectRatioToast(String label) {
    _removeAspectRatioToast();
    final overlay = Overlay.of(context);
    if (overlay == null) {
      return;
    }

    _aspectRatioToastEntry = OverlayEntry(
      builder: (context) {
        return Positioned.fill(
          child: IgnorePointer(
            child: SafeArea(
              child: Align(
                alignment: const Alignment(0, -0.20),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x4D000000),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            height: 1.0,
                            decoration: TextDecoration.none,
                            decorationColor: Colors.transparent,
                            decorationThickness: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_aspectRatioToastEntry!);
    _aspectRatioToastTimer = Timer(
      const Duration(seconds: 2),
      _removeAspectRatioToast,
    );
  }

  void _removeAspectRatioToast() {
    _aspectRatioToastTimer?.cancel();
    _aspectRatioToastTimer = null;
    _aspectRatioToastEntry?.remove();
    _aspectRatioToastEntry = null;
  }

  IconData _aspectRatioOptionIcon(String label) {
    switch (label) {
      case 'Fit':
        return Icons.fit_screen_rounded;
      case 'Fill':
        return Icons.crop_free_rounded;
      case '16:9':
        return Icons.crop_16_9_rounded;
      case '4:3':
        return Icons.crop_3_2_rounded;
      case 'Orig':
        return Icons.hd_rounded;
      default:
        return Icons.aspect_ratio_rounded;
    }
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/services/airplay_service.dart';
import 'package:quick_iptv_player/services/cast_service.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../../src/colors/colors.dart';
import 'native_air_play_button.dart';

class TopButtonsWidget extends StatefulWidget {
  const TopButtonsWidget({
    required this.type,
    this.onClosePressed,
    super.key,
  });

  final String? type;
  final VoidCallback? onClosePressed;

  @override
  State<TopButtonsWidget> createState() => _TopButtonsWidgetState();
}

class _TopButtonsWidgetState extends State<TopButtonsWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final CastService castService = Get.find();
  final AirPlayService airPlayService = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.isInPipMode);
    _listen(videoPlayerViewModel.selectedSubtitle);
    _listen(castService.isCasting);
    _listen(castService.isConnecting);
    _listen(castService.castStatus);
    _listen(airPlayService.isConnected);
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
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!videoPlayerViewModel.visibleControls.value &&
        !videoPlayerViewModel.lockVideoPlayer.value) {
      return const Offstage();
    }

    if (videoPlayerViewModel.isInPipMode.value) {
      return const Offstage();
    }

    if (videoPlayerViewModel.lockVideoPlayer.value) {
      return Positioned(
        top: 16,
        right: 16,
        child: SafeArea(
          child: _iconButton(
            icon: Icons.lock,
            onTap: () {
              videoPlayerViewModel.toggleScreenLock();
              setState(() {});
            },
          ),
        ),
      );
    }

    return Positioned(
      top: 10,
      left: 14,
      right: 14,
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            _iconButton(
              icon: Icons.close_rounded,
              onTap: () => Get.back(),
            ),
            const Spacer(),
            if (videoPlayerViewModel.showAirPlayButton) ...[
              _airplayButton(),
              const SizedBox(width: 12),
            ],
            if (videoPlayerViewModel.showCastButton) ...[
              _castButton(context),
              const SizedBox(width: 12),
            ],
            _iconButton(
              icon: videoPlayerViewModel.isSubtitleEnabled
                  ? Icons.closed_caption_rounded
                  : Icons.closed_caption_off_rounded,
              onTap: () async {
                await videoPlayerViewModel.togglePreferredSubtitle();
                if (mounted) {
                  setState(() {});
                }
              },
            ),
            const SizedBox(width: 12),
            _iconButton(
              icon: Icons.lock_open_rounded,
              onTap: () {
                videoPlayerViewModel.toggleScreenLock();
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _airplayButton() {
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        children: [
          const Center(child: NativeAirPlayButton()),
          if (airPlayService.isConnected.value)
            const Positioned(
              right: 2,
              top: 2,
              child: Icon(
                Icons.circle,
                size: 8,
                color: AppColors.primaryColor,
              ),
            ),
        ],
      ),
    );
  }

  Widget _castButton(BuildContext context) {
    final Widget icon = castService.isConnecting.value
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
        : Icon(
            castService.isCasting.value
                ? Icons.cast_connected_rounded
                : Icons.cast_rounded,
            color: Colors.white,
            size: 26,
          );

    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        onPressed: () async {
          if (castService.isCasting.value) {
            videoPlayerViewModel.showCastControls(context);
            return;
          }

          final hasMedia = videoPlayerViewModel.prepareCurrentMediaForCasting();
          if (!hasMedia) {
            Get.snackbar(
              'Cast Error',
              'No active media found. Please start playback first.',
              backgroundColor: Colors.red,
              colorText: Colors.white,
              snackPosition: SnackPosition.BOTTOM,
            );
            return;
          }

          castService.showDeviceDialog(context);
        },
        padding: EdgeInsets.zero,
        splashRadius: 22,
        icon: icon,
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        splashRadius: 22,
        icon: Icon(
          icon,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }
}

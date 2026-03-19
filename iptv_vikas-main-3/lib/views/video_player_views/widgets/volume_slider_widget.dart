import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:syncfusion_flutter_sliders/sliders.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../../view_models/video_player_view_model.dart';

class VolumeSliderWidget extends StatefulWidget {
  const VolumeSliderWidget({super.key});

  @override
  State<VolumeSliderWidget> createState() => _VolumeSliderWidgetState();
}

class _VolumeSliderWidgetState extends State<VolumeSliderWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.isInPipMode);
    _listen(videoPlayerViewModel.showVolumeOverlay);
    _listen(videoPlayerViewModel.setVolumeValue);
  }

  void _listen(dynamic rx) {
    _subscriptions.add(rx.listen((_) {
      if (mounted) setState(() {});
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
    if (videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value ||
        !videoPlayerViewModel.showVolumeOverlay.value) {
      return const Offstage();
    }

    final mediaQuery = MediaQuery.of(context);
    final safeHeight = mediaQuery.size.height -
        mediaQuery.padding.top -
        mediaQuery.padding.bottom;
    final sliderHeight = safeHeight.clamp(120.0, 220.0) - 48.0;

    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 44),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.volume_up_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: sliderHeight,
                    child: Listener(
                      onPointerDown: (_) {
                        videoPlayerViewModel.volumeListener.value = true;
                      },
                      onPointerUp: (_) {
                        videoPlayerViewModel.volumeListener.value = false;
                      },
                      child: SfSlider.vertical(
                        min: 0.0,
                        max: 1.0,
                        value: videoPlayerViewModel.setVolumeValue.value,
                        activeColor: Colors.white,
                        inactiveColor: Colors.white.withOpacity(0.35),
                        thumbIcon: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        onChanged: (dynamic value) {
                          final volume = (value as double).clamp(0.0, 1.0);

                          setState(() {
                            videoPlayerViewModel.setVolumeValue.value = volume;
                          });

                          VolumeController.instance.setVolume(volume);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

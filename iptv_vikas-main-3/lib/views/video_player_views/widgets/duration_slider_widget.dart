import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/video_player_view_model.dart';

class DurationSliderWidget extends StatefulWidget {
  const DurationSliderWidget({super.key, this.type});

  final String? type;

  @override
  State<DurationSliderWidget> createState() => _DurationSliderWidgetState();
}

class _DurationSliderWidgetState extends State<DurationSliderWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.isInPipMode);
    _listen(videoPlayerViewModel.position);
    _listen(videoPlayerViewModel.duration);
    _listen(videoPlayerViewModel.movieOrSeriesDuration);
    _listen(videoPlayerViewModel.sliderValue);
    _listen(videoPlayerViewModel.validPosition);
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
    final hidden = videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value ||
        widget.type == "live tv";
    if (hidden) {
      return const Offstage();
    }

    return Positioned(
      bottom: 12.0,
      left: 8.0,
      right: 8.0,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    videoPlayerViewModel.position.value.isEmpty
                        ? '00:00'
                        : videoPlayerViewModel.position.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Slider(
                      inactiveColor: AppColors.greyColor,
                      activeColor: AppColors.primaryColor,
                      value: videoPlayerViewModel.position.value.isEmpty
                          ? 0.0
                          : (videoPlayerViewModel.movieOrSeriesDuration.value ==
                                  0.0
                              ? 0.0
                              : videoPlayerViewModel.sliderValue.value.clamp(
                                  0.0,
                                  videoPlayerViewModel
                                      .movieOrSeriesDuration.value,
                                )),
                      min: 0.0,
                      max: !videoPlayerViewModel.validPosition.value ||
                              videoPlayerViewModel
                                      .movieOrSeriesDuration.value <=
                                  0
                          ? 1.0
                          : videoPlayerViewModel.movieOrSeriesDuration.value,
                      onChanged: videoPlayerViewModel.validPosition.value
                          ? videoPlayerViewModel.onSliderPositionChanged
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    videoPlayerViewModel.duration.value.isEmpty
                        ? '00:00'
                        : videoPlayerViewModel.duration.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

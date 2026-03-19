import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:syncfusion_flutter_sliders/sliders.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/video_player_view_model.dart';

class BrightnessSliderWidget extends StatefulWidget {
  const BrightnessSliderWidget({super.key});

  @override
  State<BrightnessSliderWidget> createState() => _BrightnessSliderWidgetState();
}

class _BrightnessSliderWidgetState extends State<BrightnessSliderWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.setBrightnessValue);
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
    if (videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value) {
      return const Offstage();
    }

    final mediaQuery = MediaQuery.of(context);
    final safeHeight = mediaQuery.size.height -
        mediaQuery.padding.top -
        mediaQuery.padding.bottom;
    final sliderHeight = safeHeight.clamp(120.0, 220.0) - 48.0;
    final leftPadding =
        MediaQuery.orientationOf(context) == Orientation.portrait ? 8.0 : 18.0;

    return Positioned.fill(
      child: SafeArea(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(left: leftPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 44),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/icons/player_icons/brightness_icon.svg',
                    fit: BoxFit.scaleDown,
                  ),
                  SizedBox(
                    height: sliderHeight,
                    child: Listener(
                      onPointerUp: (event) {
                        videoPlayerViewModel.brightnessListener.value = false;
                      },
                      onPointerDown: (event) {
                        videoPlayerViewModel.brightnessListener.value = true;
                      },
                      child: SfSlider.vertical(
                        min: 0.0,
                        inactiveColor: AppColors.greyColor,
                        activeColor: AppColors.whiteColor,
                        max: 1.0,
                        value: videoPlayerViewModel.setBrightnessValue.value,
                        onChanged: (value) {
                          setState(() {
                            videoPlayerViewModel.setBrightnessValue.value =
                                value;
                          });
                          ScreenBrightness().setApplicationScreenBrightness(
                            videoPlayerViewModel.setBrightnessValue.value,
                          );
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

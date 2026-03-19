import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/video_player_view_model.dart';

class NameTextWidget extends StatefulWidget {
  const NameTextWidget({super.key, this.name});

  final String? name;

  @override
  State<NameTextWidget> createState() => _NameTextWidgetState();
}

class _NameTextWidgetState extends State<NameTextWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.lockVideoPlayer);
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.isInPipMode);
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
        !videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value) {
      return const Offstage();
    }

    return Positioned(
      top: MediaQuery.orientationOf(context) == Orientation.portrait
          ? 80.0
          : 16.0,
      left: 0.0,
      right: 0.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Text(
            widget.name ?? '',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16.0,
              color: AppColors.whiteColor,
              fontFamily: 'youtubeSansBold',
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

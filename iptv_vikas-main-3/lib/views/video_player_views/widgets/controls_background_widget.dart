import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../../src/colors/colors.dart';

class ControlsBackgroundWidget extends StatefulWidget {
  const ControlsBackgroundWidget({super.key});

  @override
  State<ControlsBackgroundWidget> createState() =>
      _ControlsBackgroundWidgetState();
}

class _ControlsBackgroundWidgetState extends State<ControlsBackgroundWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _subscriptions.add(videoPlayerViewModel.visibleControls.listen((_) {
      if (mounted) {
        setState(() {});
      }
    }));
    _subscriptions.add(videoPlayerViewModel.isInPipMode.listen((_) {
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
    if (!videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value) {
      return const Offstage();
    }

    return Positioned.fill(
      child: InkWell(
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        splashColor: Colors.transparent,
        onTap: videoPlayerViewModel.toggleControlsVisibility,
        child: ColoredBox(
          color: AppColors.blackColor.withOpacity(0.5),
        ),
      ),
    );
  }
}

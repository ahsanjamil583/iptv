import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../../src/colors/colors.dart';

class BufferIndicatorWidget extends StatefulWidget {
  const BufferIndicatorWidget({super.key});

  @override
  State<BufferIndicatorWidget> createState() => _BufferIndicatorWidgetState();
}

class _BufferIndicatorWidgetState extends State<BufferIndicatorWidget> {
  final VideoPlayerViewModel videoPlayerViewModel = Get.find();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(videoPlayerViewModel.visibleControls);
    _listen(videoPlayerViewModel.isBuffering);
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
    if (videoPlayerViewModel.visibleControls.value ||
        videoPlayerViewModel.isInPipMode.value ||
        !videoPlayerViewModel.isBuffering.value) {
      return const Offstage();
    }

    return const Positioned.fill(
      child: Center(
        child: CircularProgressIndicator(color: AppColors.primaryColor),
      ),
    );
  }
}

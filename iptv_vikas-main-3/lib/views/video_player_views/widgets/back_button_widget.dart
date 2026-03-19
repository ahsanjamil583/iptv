import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/video_player_view_model.dart';
import '../ios_video_player_widget.dart';

final VideoPlayerViewModel videoPlayerViewModel = Get.find();

class BackButtonWidget extends StatelessWidget {
  const BackButtonWidget({
    super.key,
    this.name,
    this.index,
    this.type,
    this.keyValue,
    this.iosPlayerKey,
    this.onClosePressed,
  });

  final String? type;
  final String? keyValue;
  final int? index;
  final String? name;
  final GlobalKey<IosVideoPlayerWidgetState>? iosPlayerKey;
  final VoidCallback? onClosePressed;

  @override
  Widget build(BuildContext context) {
    final isLiveTv = (type ?? '').toLowerCase().contains('live');
    if (!isLiveTv ||
        videoPlayerViewModel.lockVideoPlayer.value ||
        !videoPlayerViewModel.visibleControls.value) {
      return const Offstage();
    }

    return Positioned(
      top: 16,
      left: 16,
      child: SafeArea(
        child: InkWell(
          onTap: onClosePressed,
          child: const SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              Icons.close_rounded,
              color: AppColors.whiteColor,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}

// ignore_for_file: must_be_immutable

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:better_player_plus/better_player_plus.dart';
import 'package:get/get.dart';

import '../../../components/multi_view_placeholder_widget.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/multi_screen_view_model.dart';

MultiScreenViewModel multiScreenViewModel = Get.find();

class SingleVideoPlayerWidget extends StatefulWidget {
  bool? isLoading;
  bool? isVideoInitialized;
  dynamic videoController;
  Function()? onTapPlaceholder;
  Function()? onTapVolumeButton;
  Function()? onTapFullScreen;
  int? volume;
  bool? isBuffering;
  int? index;
  SingleVideoPlayerWidget({super.key,this.isBuffering,this.videoController,this.onTapVolumeButton,this.onTapPlaceholder,this.isLoading,this.volume,this.isVideoInitialized,this.index,this.onTapFullScreen});

  @override
  State<SingleVideoPlayerWidget> createState() => _SingleVideoPlayerWidgetState();
}

class _SingleVideoPlayerWidgetState extends State<SingleVideoPlayerWidget> {
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(multiScreenViewModel.slotErrors);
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

  Widget _errorOverlay(int slotIndex) {
    final errorMessage = multiScreenViewModel.slotErrors[slotIndex];
    return ClipRect(
      child: Container(
        color: Colors.black.withOpacity(0.78),
        padding: const EdgeInsets.all(10),
        child: Center(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.white, size: 24),
                  const SizedBox(height: 8),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => multiScreenViewModel.retrySlot(slotIndex),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppColors.primaryColor,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontFamily: 'youtubeSansSemiBold',
                        ),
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

  @override
  Widget build(BuildContext context) {
    final slotIndex = widget.index ?? 0;
    final hasError = multiScreenViewModel.slotErrors[slotIndex].isNotEmpty;
    return Expanded(
      child:widget.isLoading!?AspectRatio(
        aspectRatio: 16/9,
        child: InkWell(
          onTap: widget.onTapFullScreen,
          child: Stack(
            children: [
              Container(
                child: widget.videoController != null 
                  ? BetterPlayer(
                      controller: widget.videoController!,
                    )
                  : Center(child: CircularProgressIndicator(color: AppColors.primaryColor)),
              ),
              (widget.isVideoInitialized! && widget.isBuffering!)?Positioned(
                top: 0.0,
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: Center(child: CircularProgressIndicator(color: AppColors.primaryColor,)),
              ):Offstage(),
              if (hasError)
                Positioned.fill(
                  child: _errorOverlay(slotIndex),
                ),
              Positioned(
                top: 0.0,
                left: 0.0,
                child: InkWell(
                    onTap: widget.onTapVolumeButton,
                    child: SizedBox(
                        width: 50,
                        height: 50,
                        child: Icon(widget.volume==0?Icons.volume_off:Icons.volume_up,size: 24,color: AppColors.whiteColor,))),
              ),
            ],
          ),
        ),
      ):(hasError
          ? _errorOverlay(slotIndex)
          : MultiViewPlaceholderWidget(
              onTap: widget.onTapPlaceholder,
            )),
    );
  }
}

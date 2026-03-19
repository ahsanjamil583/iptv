import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/video_player_view_model.dart';

import '../../../src/colors/colors.dart';

VideoPlayerViewModel videoPlayerViewModel = Get.find();

class PlaybackErrorWidget extends StatelessWidget {
  const PlaybackErrorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final VideoPlayerViewModel videoPlayerViewModel = Get.find();
    
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.white70,
              size: 64.0,
            ),
            const SizedBox(height: 16.0),
            const Text(
              "Playback Error",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.0,
                fontFamily: "youtubeSansBold"
              ),
            ),
            const SizedBox(height: 8.0),
            const Text(
              "Something went wrong with the stream.",
              style: TextStyle(
                color: Colors.white54,
                fontSize: 14.0,
                fontFamily: "youtubeSans"
              ),
            ),
            const SizedBox(height: 24.0),
            ElevatedButton.icon(
              onPressed: () => videoPlayerViewModel.retryPlayback(),
              icon: const Icon(Icons.refresh),
              label: const Text("Retry"),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

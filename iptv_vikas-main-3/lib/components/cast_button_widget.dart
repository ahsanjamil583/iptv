import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/cast_service.dart';
import '../view_models/video_player_view_model.dart';


class CastButtonWidget extends StatefulWidget {
  final VoidCallback? onDeviceSelected;
  
  const CastButtonWidget({super.key, this.onDeviceSelected});

  @override
  State<CastButtonWidget> createState() => _CastButtonWidgetState();
}

class _CastButtonWidgetState extends State<CastButtonWidget> {
  final CastService castService = Get.find<CastService>();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(castService.isCasting);
    _listen(castService.isConnecting);
    _listen(castService.castStatus);
    _listen(castService.castingDeviceName);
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
    if (castService.isCasting.value) {
      return _buildCastingActive(castService);
    }

    return IconButton(
      icon: const Icon(Icons.cast, color: Colors.white),
      onPressed: () => castService.showDeviceDialog(context),
    );
  }
  
  Widget _buildCastingActive(CastService castService) {
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.cast_connected, color: Colors.blue),
          onPressed: () => _showCastControls(),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
  
//   void _showDeviceDialog(BuildContext context, CastService castService) {
//     showModalBottomSheet(
//       context: context,
//       backgroundColor: Colors.black87,
//       builder: (context) {
//         return FutureBuilder<List<dynamic>>(
//           future: _getDevices(castService),
//           builder: (context, snapshot) {
//             if (snapshot.connectionState == ConnectionState.waiting) {
//               return const Center(child: CircularProgressIndicator());
//             }
            
//             final devices = snapshot.data ?? [];
            
//             return Container(
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   const Text(
//                     'Select Cast Device',
//                     style: TextStyle(color: Colors.white, fontSize: 18),
//                   ),
//                   const SizedBox(height: 20),
                  
//                   // Chromecast devices
//                   if (devices.isNotEmpty)
//                     ...devices.map((device) => ListTile(
//                       leading: const Icon(Icons.tv, color: Colors.white70),
//                       title: Text(
//                         device.name,
//                         style: const TextStyle(color: Colors.white),
//                       ),
//                       onTap: () async {
//   final videoPlayerViewModel = Get.find<VideoPlayerViewModel>();

//   castService.setPendingMedia(
//     url: videoPlayerViewModel.lastUrl ?? '',
//     title: videoPlayerViewModel.currentMediaTitle.value,
//     thumbnailUrl: videoPlayerViewModel.currentMediaThumbnail.value,
//     referrer: videoPlayerViewModel.lastReferrer,
//     userAgent: videoPlayerViewModel.lastUserAgent,
//   );

//   Navigator.pop(context);
//   await castService.connectToDevice(device);
// },

//                     )).toList(),
                  
//                   // AirPlay (iOS)
//                   if (GetPlatform.isIOS)
//                     ListTile(
//                       leading: const Icon(Icons.apple, color: Colors.white70),
//                       title: const Text(
//                         'AirPlay',
//                         style: TextStyle(color: Colors.white),
//                       ),
//                       onTap: () {
//                         Navigator.pop(context);
//                         // AirPlay handled by native button
//                       },
//                     ),
                  
//                   if (devices.isEmpty && !GetPlatform.isIOS)
//                     const Padding(
//                       padding: EdgeInsets.all(20),
//                       child: Text(
//                         'No cast devices found',
//                         style: TextStyle(color: Colors.white54),
//                       ),
//                     ),
//                 ],
//               ),
//             );
//           },
//         );
//       },
//     );
//   }
  
  Future<List<dynamic>> _getDevices(CastService castService) async {
    return await castService.searchDevices();
  }
  
  void _showCastControls() {
    // Show mini controller for cast session
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        color: Colors.black87,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Casting to',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              Get.find<CastService>().castingDeviceName.value,
              style: const TextStyle(color: Colors.white, fontSize: 18),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  icon: const Icon(Icons.pause, color: Colors.white),
                  onPressed: () => Get.find<CastService>().pause(),
                ),
                IconButton(
                  icon: const Icon(Icons.play_arrow, color: Colors.white),
                  onPressed: () => Get.find<CastService>().play(),
                ),
                IconButton(
                  icon: const Icon(Icons.stop, color: Colors.red),
                  onPressed: () {
                    Get.find<CastService>().stop();
                    Get.back(); 
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

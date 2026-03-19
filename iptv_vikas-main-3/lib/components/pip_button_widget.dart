import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/pip_service.dart';
import '../view_models/premium_view_model.dart';

class PipButtonWidget extends StatefulWidget {
  const PipButtonWidget({super.key});

  @override
  State<PipButtonWidget> createState() => _PipButtonWidgetState();
}

class _PipButtonWidgetState extends State<PipButtonWidget> {
  final PipService pipService = Get.find<PipService>();
  final PremiumViewModel premiumVM = Get.find<PremiumViewModel>();
  final List<StreamSubscription<dynamic>> _subscriptions = [];

  @override
  void initState() {
    super.initState();
    _listen(pipService.isPipAvailable);
    _listen(pipService.isPipMode);
    _listen(premiumVM.removeAds);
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
    if (!pipService.isPipAvailable.value || premiumVM.removeAds.value) {
      return const SizedBox.shrink();
    }

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(
          pipService.isPipMode.value
              ? Icons.picture_in_picture_alt
              : Icons.picture_in_picture,
          color: pipService.isPipMode.value ? Colors.blue : Colors.white,
          size: 24,
        ),
        onPressed: () async {
          final hasPermission = await pipService.checkPipPermission();

          if (hasPermission) {
            await pipService.enterPipMode();
          } else {
            _showPermissionDialog(context, pipService);
          }
        },
        tooltip: 'Picture in Picture',
      ),
    );
  }
  
  void _showPermissionDialog(BuildContext context, PipService pipService) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text(
          'Enable Picture-in-Picture',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'To use Picture-in-Picture mode, please enable it in system settings.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              pipService.openPipSettings();
            },
            child: const Text('Open Settings', style: TextStyle(color: Colors.blue)),
          ),
        ],
      ),
    );
  }
}

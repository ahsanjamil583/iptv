import 'package:cast/cast.dart' as cast;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/cast_service.dart';
import '../view_models/video_player_view_model.dart';

class CastDialog extends StatelessWidget {
  const CastDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isDismissible: true,
      enableDrag: true,
      useSafeArea: true,
      backgroundColor: Colors.black87,
      isScrollControlled: true,
      builder: (_) => const CastDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final castService = Get.find<CastService>();

    return SafeArea(
      child: Obx(() {
        final devices = castService.discoveredDevices;
        final error = castService.connectionError.value;

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Select Cast Device',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                castService.isDiscovering.value
                    ? 'Searching for Chromecast devices'
                    : 'Choose a TV to start casting',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: castService.isDiscovering.value
                            ? const _CastLoadingState()
                            : devices.isEmpty
                                ? const _CastEmptyState()
                                : _DeviceList(
                                    devices: devices,
                                    onDeviceSelected: (device) async {
                                      final videoPlayerViewModel =
                                          Get.find<VideoPlayerViewModel>();

                                      final url = videoPlayerViewModel.lastUrl;
                                      if (url == null || url.isEmpty) {
                                        _showSnack(
                                          'Cast Error',
                                          'No active stream URL found. Please start playback first.',
                                        );
                                        return;
                                      }

                                      castService.setPendingMedia(
                                        url: url,
                                        title: videoPlayerViewModel
                                                .currentMediaTitle
                                                .value
                                                .isNotEmpty
                                            ? videoPlayerViewModel
                                                .currentMediaTitle.value
                                            : 'IPTV Stream',
                                        thumbnailUrl: videoPlayerViewModel
                                                .currentMediaThumbnail
                                                .value
                                                .isNotEmpty
                                            ? videoPlayerViewModel
                                                .currentMediaThumbnail.value
                                            : null,
                                        referrer:
                                            videoPlayerViewModel.lastReferrer,
                                        userAgent:
                                            videoPlayerViewModel.lastUserAgent,
                                      );
                                      videoPlayerViewModel.visibleControls.value = true;
                                      videoPlayerViewModel.hideControlsTimer();

                                      debugPrint(
                                        '[CastDialog] Device selected | '
                                        'name=${device.name} host=${device.host}',
                                      );

                                      Navigator.pop(context);
                                      final connected =
                                          await castService.connectToDevice(
                                        device,
                                        showErrorFeedback: false,
                                      );
                                      debugPrint(
                                        '[CastDialog] Connection result | '
                                        'name=${device.name} connected=$connected '
                                        'status=${castService.castStatus.value} '
                                        'error=${castService.connectionError.value}',
                                      );
                                      if (!connected) {
                                        _showConnectionFailedMessage(
                                          castService,
                                        );
                                      }
                                    },
                                  ),
                      ),
                      const SizedBox(height: 12),
                      _ManualPairCard(
                        onTap: () => _showTvCodeDialog(context),
                      ),
                      if (error.isNotEmpty && !castService.isConnecting.value) ...[
                        const SizedBox(height: 12),
                        _buildErrorCard(error),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  void _showConnectionFailedMessage(CastService castService) {
    final message = castService.connectionError.value.trim().isEmpty
        ? 'Unable to connect to TV. Please try again.'
        : castService.connectionError.value.trim();
    _showSnack(
      'Casting',
      message,
    );
  }

  void _showSnack(String title, String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
      Get.snackbar(
        title,
        message,
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    });
  }

  Widget _buildErrorCard(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.redAccent.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        error,
        style: const TextStyle(color: Colors.white70),
      ),
    );
  }

  Future<void> _showTvCodeDialog(BuildContext context) async {
    final TextEditingController controller = TextEditingController();
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF171717),
          title: const Text(
            'Link with TV Code',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the code shown on your TV.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'TV code',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.06),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Manual TV-code pairing is not available for local Chromecast discovery in this build yet. Use a nearby device from the list above to cast now.',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              onPressed: () {
                final code = controller.text.trim();
                Navigator.of(dialogContext).pop();
                if (code.isEmpty) {
                  _showSnack(
                    'TV Code',
                    'Please enter the TV code first.',
                  );
                  return;
                }
                _showSnack(
                  'TV Code',
                  'Nearby device casting is available now. Select your TV from the list to continue.',
                );
              },
              child: const Text('Link'),
            ),
          ],
        );
      },
    );
    controller.dispose();
  }
}

class _CastLoadingState extends StatelessWidget {
  const _CastLoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(height: 16),
          Text(
            'Searching for nearby TVs...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _CastEmptyState extends StatelessWidget {
  const _CastEmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.cast_connected_outlined,
            color: Colors.white.withValues(alpha: 0.75),
            size: 36,
          ),
          const SizedBox(height: 12),
          const Text(
            'No devices found',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Make sure your phone and TV are on the same Wi-Fi network, then try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({
    required this.devices,
    required this.onDeviceSelected,
  });

  final List<cast.CastDevice> devices;
  final ValueChanged<cast.CastDevice> onDeviceSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: devices.length,
      separatorBuilder: (_, __) => const Divider(color: Colors.white12),
      itemBuilder: (_, index) {
        final cast.CastDevice device = devices[index];
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.tv, color: Colors.white),
          title: Text(
            device.name,
            style: const TextStyle(color: Colors.white),
          ),
          subtitle: Text(
            '${device.host}:${device.port}',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: Colors.white38,
          ),
          onTap: () => onDeviceSelected(device),
        );
      },
    );
  }
}

class _ManualPairCard extends StatelessWidget {
  const _ManualPairCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.04),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.connected_tv,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Link with TV Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Enter a code from your TV for manual pairing',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white38),
            ],
          ),
        ),
      ),
    );
  }
}

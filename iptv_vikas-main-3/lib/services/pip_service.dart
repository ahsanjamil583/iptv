import 'package:fl_pip/fl_pip.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class PipService extends GetxService {
  static PipService get to => Get.find();

  final isPipMode = false.obs;
  final isPipAvailable = false.obs;

  static const MethodChannel _pipChannel =
      MethodChannel('pip_permission_channel');

  @override
  void onInit() {
    super.onInit();
    debugPrint('[PiP Service] Initializing');
    _checkPipAvailability();
  }

  Future<void> _checkPipAvailability() async {
    debugPrint('[PiP Service] Checking availability...');

    if (GetPlatform.isAndroid) {
      try {
        final available = await _pipChannel.invokeMethod('isPipAvailable');
        isPipAvailable.value = available == true;
        debugPrint(
          '[PiP Service] Available on Android: ${isPipAvailable.value}',
        );
      } catch (e) {
        debugPrint('[PiP Service] Error checking availability: $e');
        isPipAvailable.value = false;
      }
      return;
    }

    if (GetPlatform.isIOS) {
      isPipAvailable.value = await _checkIOSPiPAvailability();
      debugPrint('[PiP Service] Available on iOS: ${isPipAvailable.value}');
    }
  }

  Future<bool> _checkIOSPiPAvailability() async {
    return true;
  }

  Future<bool> enterPipMode({
    int aspectRatioWidth = 4,
    int aspectRatioHeight = 3,
  }) async {
    debugPrint('[PiP] Attempting to enter PiP mode');

    if (isPipMode.value) {
      debugPrint('[PiP] Already in PiP mode - ignoring duplicate request');
      return true;
    }

    if (!isPipAvailable.value) {
      Get.snackbar(
        'PiP Unavailable',
        'Picture-in-Picture is not supported on this device',
        backgroundColor: Colors.orange,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }

    try {
      if (GetPlatform.isAndroid) {
        final entered = await _pipChannel.invokeMethod(
          'enterPipMode',
          {
            'aspectRatioWidth': aspectRatioWidth,
            'aspectRatioHeight': aspectRatioHeight,
          },
        );
        isPipMode.value = entered == true;
        return isPipMode.value;
      }

      if (GetPlatform.isIOS) {
        isPipMode.value = await FlPiP().enable(
          ios: const FlPiPiOSConfig(),
          android: FlPiPAndroidConfig(
            aspectRatio: Rational(aspectRatioWidth, aspectRatioHeight),
          ),
        );
        return isPipMode.value;
      }
    } catch (e) {
      debugPrint('[PiP] Error entering PiP: $e');
      Get.snackbar(
        'PiP Error',
        'Failed to enter Picture-in-Picture mode',
        backgroundColor: Colors.red,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    }

    return false;
  }

  Future<bool> checkPipPermission() async {
    if (!GetPlatform.isAndroid) {
      return true;
    }

    try {
      final result = await _pipChannel.invokeMethod('checkPiPPermission');
      debugPrint('[PiP] Permission check result: $result');
      return result == true;
    } catch (e) {
      debugPrint('[PiP] Permission check error: $e');
      return false;
    }
  }

  Future<void> openPipSettings() async {
    try {
      await _pipChannel.invokeMethod('openPipSettings');
    } catch (e) {
      debugPrint('[PiP] Error opening settings: $e');
    }
  }

  Future<void> setAutoPipEnabled(bool enabled) async {
    if (!GetPlatform.isAndroid) {
      return;
    }

    try {
      await _pipChannel.invokeMethod('setAutoPipEnabled', {
        'enabled': enabled,
      });
    } catch (e) {
      debugPrint('[PiP] Error updating auto PiP state: $e');
    }
  }

  Future<void> exitPipMode() async {
    isPipMode.value = false;
  }
}

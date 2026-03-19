import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class AirPlayService extends GetxService {
  static const MethodChannel _channel =
      MethodChannel('com.nimdechavest.iptvplayer/airplay');

  final isConnected = false.obs;
  final status = 'AirPlay'.obs;

  @override
  void onInit() {
    super.onInit();
    _channel.setMethodCallHandler(_handleCallback);
  }

  Future<void> showAirPlayMenu() async {
    try {
      await _channel.invokeMethod('showAirPlayDialog');
      status.value = 'Opening AirPlay';
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
    } on PlatformException catch (e) {
      status.value = 'AirPlay unavailable';
      debugPrint('[AirPlayService] Failed to open menu: ${e.message}');
      if (Get.isSnackbarOpen) {
        Get.closeCurrentSnackbar();
      }
      Get.snackbar(
        'AirPlay',
        'AirPlay is unavailable on this device right now.',
        backgroundColor: Colors.black87,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      status.value = 'AirPlay unavailable';
      debugPrint('[AirPlayService] Unexpected AirPlay error: $e');
    }
  }

  Future<void> _handleCallback(MethodCall call) async {
    if (call.method != 'airPlayStatus') {
      return;
    }

    final payload = call.arguments as Map?;
    final connected = payload?['connected'] == true;
    final routeName = payload?['routeName']?.toString();
    isConnected.value = connected;
    status.value = connected
        ? 'AirPlay: ${routeName?.isNotEmpty == true ? routeName : 'Connected'}'
        : 'AirPlay';
  }
}

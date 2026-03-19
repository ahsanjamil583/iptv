import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AirPlayController with ChangeNotifier {
  static const _channel = MethodChannel('com.nimdechavest.iptvplayer/airplay');

  bool isAirPlayConnected = false;

  AirPlayController() {
    _channel.setMethodCallHandler(_nativeCallHandler);
  }

  Future<void> showAirPlayMenu() async {
    try {
      await _channel.invokeMethod('showAirPlayDialog');
    } on PlatformException catch (e) {
      debugPrint("Failed to show AirPlay menu: '${e.message}'.");
    }
  }

  Future<void> _nativeCallHandler(MethodCall call) async {
    if (call.method == "airPlayStatus") {
      final connected = (call.arguments as Map)["connected"] ?? false;
      isAirPlayConnected = connected;
      notifyListeners();
      debugPrint("AirPlay connected: $connected");
    }
  }
}

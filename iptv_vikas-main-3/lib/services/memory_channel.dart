import 'package:flutter/services.dart';

class MemoryChannel {
  static const MethodChannel _channel = MethodChannel('quick_iptv_player/memory');
  
  static Future<Map<String, double>> getMemoryInfo() async {
    try {
      final Map<dynamic, dynamic> result = 
          await _channel.invokeMethod('getMemoryInfo');
      
      return {
        'used': (result['used'] ?? 0).toDouble(),
        'max': (result['max'] ?? 0).toDouble(),
        'free': (result['free'] ?? 0).toDouble(),
      };
    } catch (e) {
      print('Error getting memory info: $e');
      return {'used': 0, 'max': 0, 'free': 0};
    }
  }
}
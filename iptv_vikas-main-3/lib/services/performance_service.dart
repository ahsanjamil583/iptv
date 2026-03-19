import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';


class PerformanceService extends GetxService {
  static PerformanceService get to => Get.find();
  
  // Performance metrics
  final frameDropCount = 0.obs;
  final slowFrameCount = 0.obs;
  final totalFrames = 0.obs;
  final averageFps = 60.0.obs;
  
  // Memory metrics
  final memoryUsage = 0.0.obs;
  final maxMemory = 0.0.obs;
  
  // Network metrics
  final totalApiCalls = 0.obs;
  final failedApiCalls = 0.obs;
  final averageResponseTime = 0.0.obs;
  
  Timer? _performanceTimer;
  Timer? _memoryTimer;
  
  @override
  void onInit() {
    super.onInit();
    _startMonitoring();
  }
  
  @override
  void onClose() {
    _performanceTimer?.cancel();
    _memoryTimer?.cancel();
    super.onClose();
  }
  
  void _startMonitoring() {
    // Monitor frame rate
    _performanceTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _checkFrameRate();
    });
    
    // Monitor memory
    _memoryTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkMemoryUsage();
    });
  }
  
  void _checkFrameRate() {
    // This is a simplified version - actual frame rate monitoring
    // requires more complex implementation with SchedulerBinding
    debugPrint('[Performance] Checking frame rate...');
  }
  
  void _checkMemoryUsage() {
    // Check memory usage (Android only)
    if (GetPlatform.isAndroid) {
      try {
        final runtime = Runtime.getRuntime();
        final maxMemoryBytes = runtime.maxMemory();
        final usedMemoryBytes = runtime.totalMemory() - runtime.freeMemory();
        
        maxMemory.value = maxMemoryBytes / (1024 * 1024); // MB
        memoryUsage.value = usedMemoryBytes / (1024 * 1024); // MB
        
        debugPrint('[Performance] Memory: ${memoryUsage.value.toStringAsFixed(1)}MB / ${maxMemory.value.toStringAsFixed(1)}MB');
        
        // Alert if memory usage too high
        if (memoryUsage.value > maxMemory.value * 0.8) {
          debugPrint('[Performance] ⚠️ High memory usage!');
          // Get.find<CrashlyticsService>().logEvent('high_memory_usage', parameters: {
          //   'memory_mb': memoryUsage.value,
          //   'max_memory_mb': maxMemory.value,
          // });
          if (!kDebugMode) {
        FirebaseCrashlytics.instance.log('High memory usage: ${memoryUsage.value}%');
      }
        }
      } catch (e) {
        debugPrint('[Performance] Error checking memory: $e');
      }
    }
  }
  
  // Track API call
  void trackApiCall(String endpoint, int statusCode, Duration duration) {
    totalApiCalls.value++;
    
    if (statusCode >= 400) {
      failedApiCalls.value++;
    }
    
    // Update average response time
    final currentAvg = averageResponseTime.value;
    final totalCalls = totalApiCalls.value;
    averageResponseTime.value = (currentAvg * (totalCalls - 1) + duration.inMilliseconds) / totalCalls;
    
    // Log slow API calls (> 2 seconds)
    if (duration.inMilliseconds > 2000) {
      debugPrint('[Performance] ⚠️ Slow API: $endpoint took ${duration.inMilliseconds}ms');
      // Get.find<CrashlyticsService>().logEvent('slow_api_call', parameters: {
      //   'endpoint': endpoint,
      //   'time_ms': duration.inMilliseconds,
      //   'status': statusCode,
      // });
      if (!kDebugMode) {
        FirebaseCrashlytics.instance.log('Slow API call: $endpoint took ${duration.inMilliseconds}ms');
      }
    }
  }
  
  // Track frame drop
  void trackFrameDrop() {
    frameDropCount.value++;
    totalFrames.value++;
    
    // Log if too many frame drops
    if (frameDropCount.value > 100) {
      debugPrint('[Performance] ⚠️ High frame drops: ${frameDropCount.value}');
      if (!kDebugMode) {
        FirebaseCrashlytics.instance.log('High frame drops: ${frameDropCount.value}');
      }
      frameDropCount.value = 0; // Reset counter
    }
  }
  
  // Track slow frame
  void trackSlowFrame() {
    slowFrameCount.value++;
    totalFrames.value++;
    
    if (slowFrameCount.value > 50) {
      debugPrint('[Performance] ⚠️ Many slow frames: ${slowFrameCount.value}');
      slowFrameCount.value = 0;
    }
  }
  
  // Get performance summary
  String getPerformanceSummary() {
    return '''
=== PERFORMANCE SUMMARY ===
📊 Frames: $totalFrames total
   - Frame drops: $frameDropCount
   - Slow frames: $slowFrameCount
   - Avg FPS: ${averageFps.value.toStringAsFixed(1)}

💾 Memory: ${memoryUsage.value.toStringAsFixed(1)}MB / ${maxMemory.value.toStringAsFixed(1)}MB

🌐 API Calls: $totalApiCalls total
   - Failed: $failedApiCalls
   - Avg response: ${averageResponseTime.value.toStringAsFixed(0)}ms
==========================
''';
  }
}

// Helper for Android memory (add at top of file)
class Runtime {
  static Runtime getRuntime() => Runtime._();
  Runtime._();
  
  int maxMemory() => 1024 * 1024 * 200; // 200MB example
  int totalMemory() => 1024 * 1024 * 150; // 150MB example
  int freeMemory() => 1024 * 1024 * 50; // 50MB example
}
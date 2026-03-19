import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart'; 

class CrashlyticsService extends GetxService {
  static CrashlyticsService get to => Get.find();
  
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;
  
  // Crash counters
  final totalCrashes = 0.obs;
  final totalErrors = 0.obs;
  
  @override
  void onInit() {
    super.onInit();
    _initialize();
  }
  
  Future<void> _initialize() async {
    if (kDebugMode) {
      // Debug mode mein crash reporting disable
      await _crashlytics.setCrashlyticsCollectionEnabled(false);
      debugPrint('[Crashlytics] Disabled in debug mode');
    } else {
      // Release mode mein enable
      await _crashlytics.setCrashlyticsCollectionEnabled(true);
      
      // Set user identifier (if available)
      _setUserInfo();
      
      debugPrint('[Crashlytics] Initialized');
    }
  }
  
  void _setUserInfo() {
    try {
      final loginVM = Get.find<LoginViewModel>();
      final userId = loginVM.userProfileInformation.value?.userName ?? 'anonymous';
      _crashlytics.setUserIdentifier(userId);
      
      // Custom keys
      _crashlytics.setCustomKey('app_version', '1.0.0');
      _crashlytics.setCustomKey('platform', GetPlatform.isAndroid ? 'android' : 'ios');
    } catch (e) {
      debugPrint('[Crashlytics] Error setting user info: $e');
    }
  }
  
  // Log non-fatal errors
  Future<void> logError(
    String message, {
    dynamic error,
    StackTrace? stackTrace,
    Map<String, dynamic>? keys,
  }) async {
    if (kDebugMode) return;
    
    try {
      totalErrors.value++;
      
      // Add custom keys
      if (keys != null) {
        keys.forEach((key, value) {
          _crashlytics.setCustomKey(key, value.toString());
        });
      }
      
      // Record error
      await _crashlytics.recordError(
        error ?? message,
        stackTrace,
        fatal: false,
        reason: message,
      );
      
      debugPrint('[Crashlytics] Error logged: $message');
    } catch (e) {
      debugPrint('[Crashlytics] Failed to log error: $e');
    }
  }
  
  // Log fatal crashes
  Future<void> logFatalError(
    dynamic error,
    StackTrace stackTrace, {
    String? reason,
  }) async {
    if (kDebugMode) return;
    
    try {
      totalCrashes.value++;
      
      await _crashlytics.recordError(
        error,
        stackTrace,
        fatal: true,
        reason: reason,
      );
      
      debugPrint('[Crashlytics] Fatal error logged');
    } catch (e) {
      debugPrint('[Crashlytics] Failed to log fatal error: $e');
    }
  }
  
  // Log custom events
  Future<void> logEvent(String name, {Map<String, dynamic>? parameters}) async {
    if (kDebugMode) return;
    
    try {
      // Convert to strings for Crashlytics
      final stringParams = parameters?.map((key, value) => 
        MapEntry(key, value.toString())
      );
      
      await _crashlytics.log('$name: $stringParams');
      debugPrint('[Crashlytics] Event logged: $name');
    } catch (e) {
      debugPrint('[Crashlytics] Failed to log event: $e');
    }
  }
  
  // Test crash (for debugging)
  void testCrash() {
    if (kDebugMode) {
      debugPrint('[Crashlytics] Test crash triggered');
      throw Exception('Test crash for Crashlytics');
    }
  }
}

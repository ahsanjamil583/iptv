import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class FirebaseService extends GetxService {
  static FirebaseService get to => Get.find();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  
  FirebaseAnalytics get analytics => _analytics;
  
  FirebaseAnalyticsObserver get observer => FirebaseAnalyticsObserver(analytics: _analytics);

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      
      // Enable crashlytics for non-debug builds
      if (!kDebugMode) {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      }
      
      debugPrint('✅ Firebase initialized successfully');
      
      // Log app open event
      await logEvent('app_opened');
      
    } catch (e) {
      debugPrint('❌ Firebase initialization error: $e');
    }
  }

  // Log custom events
  Future<void> logEvent(String eventName, {Map<String, Object>? parameters}) async {
    try {
      await _analytics.logEvent(
        name: eventName,
        parameters: parameters,
      );
      debugPrint('📊 Firebase event logged: $eventName');
    } catch (e) {
      debugPrint('❌ Failed to log event: $e');
    }
  }

  // Set user properties
  Future<void> setUserProperty(String name, String value) async {
    try {
      await _analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      debugPrint('❌ Failed to set user property: $e');
    }
  }

  // Track screen views
  Future<void> setCurrentScreen(String screenName) async {
    try {
      // await _analytics.setCurrentScreen(screenName: screenName);
      await _analytics.logScreenView(
  screenName: screenName,
  screenClass: 'Flutter',
);
      debugPrint('📱 Screen viewed: $screenName');
    } catch (e) {
      debugPrint('❌ Failed to set current screen: $e');
    }
  }

  // Log errors to Crashlytics
  Future<void> logError(String message, {StackTrace? stackTrace}) async {
    if (kDebugMode) return;
    
    try {
      await FirebaseCrashlytics.instance.recordError(
        message,
        stackTrace,
        fatal: false,
      );
    } catch (e) {
      debugPrint('❌ Failed to log error: $e');
    }
  }
}

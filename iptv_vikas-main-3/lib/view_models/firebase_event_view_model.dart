import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/firebase_service.dart'; // FirebaseService import

class FirebaseEventViewModel extends GetxController {
  
  final FirebaseService _firebaseService = Get.find<FirebaseService>();

  // ✅ Track screen views (your existing method enhanced)
  Future<void> firebaseCustomEvent({required String screenName}) async {
    debugPrint("📱 Screen viewed: $screenName");
    try {
      await _firebaseService.setCurrentScreen(screenName);
      debugPrint("✅ Screen tracked successfully");
    } catch (e) {
      debugPrint("❌ Error tracking screen: $e");
    }
  }

  // ✅ Track video started
  Future<void> trackVideoStarted({
    required String videoId,
    required String videoType,
    required String videoName,
    String? category,
  }) async {
    debugPrint("▶️ Video started: $videoName");
    
    await _firebaseService.logEvent(
      'video_started',
      parameters: {
        'video_id': videoId,
        'video_type': videoType,
        'video_name': videoName,
        'category': category ?? 'unknown',
        'timestamp': DateTime.now().toIso8601String(),
      }.map((key, value) => MapEntry(key, value as Object)),
    );
  }

  // ✅ Track video completed
  Future<void> trackVideoCompleted({
    required String videoId,
    required String videoType,
    required String videoName,
    required int watchTimeSeconds,
  }) async {
    debugPrint("⏹️ Video completed: $videoName ($watchTimeSeconds seconds)");
    
    await _firebaseService.logEvent(
      'video_completed',
      parameters: {
        'video_id': videoId,
        'video_type': videoType,
        'video_name': videoName,
        'watch_time_seconds': watchTimeSeconds,
      },
    );
  }

  // ✅ Track video paused
  Future<void> trackVideoPaused({
    required String videoId,
    required int positionSeconds,
  }) async {
    await _firebaseService.logEvent(
      'video_paused',
      parameters: {
        'video_id': videoId,
        'position_seconds': positionSeconds,
      },
    );
  }

  // ✅ Track user login
  Future<void> trackLogin({
    required String loginType, // 'api' or 'm3u'
    required String username,
  }) async {
    debugPrint("🔐 User logged in: $username ($loginType)");
    
    await _firebaseService.logEvent(
      'user_login',
      parameters: {
        'login_type': loginType,
        'username': username,
      },
    );
    
    // Set user property for analytics
    await _firebaseService.setUserProperty('login_type', loginType);
  }

  // ✅ Track channel change (Live TV)
  Future<void> trackChannelChange({
    required String channelName,
    required String category,
    required String channelId,
  }) async {
    debugPrint("📺 Channel changed: $channelName");
    
    await _firebaseService.logEvent(
      'channel_changed',
      parameters: {
        'channel_name': channelName,
        'category': category,
        'channel_id': channelId,
      },
    );
  }

  // ✅ Track favorite added/removed
  Future<void> trackFavorite({
    required String contentType, // 'movie', 'series', 'live_tv'
    required String contentName,
    required String action, // 'add' or 'remove'
  }) async {
    await _firebaseService.logEvent(
      'favorite_$action',
      parameters: {
        'content_type': contentType,
        'content_name': contentName,
      },
    );
  }

  // ✅ Track search
  Future<void> trackSearch({
    required String searchQuery,
    required String searchType, // 'movies', 'series', 'live_tv', 'all'
    required int resultCount,
  }) async {
    debugPrint("🔍 Search: '$searchQuery' ($resultCount results)");
    
    await _firebaseService.logEvent(
      'search_performed',
      parameters: {
        'search_query': searchQuery,
        'search_type': searchType,
        'result_count': resultCount,
      },
    );
  }

  // ✅ Track ad events
  Future<void> trackAdImpression({
    required String adType, // 'banner', 'interstitial', 'native'
    required String placement,
  }) async {
    await _firebaseService.logEvent(
      'ad_impression',
      parameters: {
        'ad_type': adType,
        'placement': placement,
      },
    );
  }

  Future<void> trackAdClick({
    required String adType,
  }) async {
    await _firebaseService.logEvent(
      'ad_click',
      parameters: {
        'ad_type': adType,
      },
    );
  }

  // ✅ Track errors
  Future<void> trackError({
    required String errorType,
    required String errorMessage,
    StackTrace? stackTrace,
  }) async {
    debugPrint("❌ Error: $errorType - $errorMessage");
    
    await _firebaseService.logEvent(
      'error_occurred',
      parameters: {
        'error_type': errorType,
        'error_message': errorMessage,
      },
    );
    
    // Also log to Crashlytics
    await _firebaseService.logError('$errorType: $errorMessage', stackTrace: stackTrace);
  }

  // ✅ Track app performance
  Future<void> trackAppStart() async {
    await _firebaseService.logEvent('app_started');
  }

  Future<void> trackAppClose() async {
    await _firebaseService.logEvent('app_closed');
  }

  // ✅ Track subscription events
  Future<void> trackSubscriptionStarted({
    required String planId,
    required String planName,
  }) async {
    await _firebaseService.logEvent(
      'subscription_started',
      parameters: {
        'plan_id': planId,
        'plan_name': planName,
      },
    );
  }

  Future<void> trackSubscriptionConverted({
    required String planId,
    required double price,
    required String currency,
  }) async {
    await _firebaseService.logEvent(
      'subscription_converted',
      parameters: {
        'plan_id': planId,
        'price': price,
        'currency': currency,
      },
    );
  }
}

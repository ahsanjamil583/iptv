import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  /// Logs a custom event
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
  }) async {
    final sanitizedParameters = <String, Object>{};
    parameters?.forEach((key, value) {
      if (value != null) {
        sanitizedParameters[key] = value;
      }
    });
    await _analytics.logEvent(
      name: name,
      parameters: sanitizedParameters,
    );
    print("LogEvent: $name  - $sanitizedParameters");
  }

  /// Sets a user property for segmentation
  Future<void> setUserProperty({
    required String name,
    required String value,
  }) async {
    await _analytics.setUserProperty(name: name, value: value);
  }

  /// Tracks screen view
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    await _analytics.logScreenView(
      screenName: screenName,
      screenClass: screenClass,
    );
    print("LogEvent: $screenName  - $screenClass");
  }

  Future<void> logAdImpression({
    required String adType,
    required String placement,
  }) async {
    await logEvent(
      name: 'ad_impression',
      parameters: {
        'ad_type': adType,
        'placement': placement,
      },
    );
  }

  Future<void> logAdClick({
    required String adType,
    required String placement,
  }) async {
    await logEvent(
      name: 'ad_click',
      parameters: {
        'ad_type': adType,
        'placement': placement,
      },
    );
  }

  Future<void> logSubscriptionEvent({
    required String eventName,
    required String productId,
    String? packageType,
    String? store,
  }) async {
    await logEvent(
      name: eventName,
      parameters: {
        'product_id': productId,
        'package_type': packageType,
        'store': store,
      },
    );
  }

  Future<void> logOnboardingEvent({
    required String eventName,
    required String variant,
    Map<String, Object?>? extra,
  }) async {
    await logEvent(
      name: eventName,
      parameters: {
        'variant': variant,
        ...?extra,
      },
    );
  }

  Future<void> logError({
    required String name,
    required String message,
    StackTrace? stackTrace,
  }) async {
    await logEvent(
      name: name,
      parameters: {'message': message},
    );
    await FirebaseCrashlytics.instance.recordError(message, stackTrace);
  }
}

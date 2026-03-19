import 'dart:math';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingExperimentService {
  static const String _variantStorageKey = 'onboarding_variant';
  static const String _overrideKey = 'onboarding_variant_override';
  static const String _enabledKey = 'onboarding_experiment_enabled';

  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  Future<void> initialize() async {
    await _remoteConfig.setDefaults(const <String, dynamic>{
      _enabledKey: true,
      _overrideKey: 'auto',
    });
    await _remoteConfig.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await _remoteConfig.fetchAndActivate();
  }

  Future<String> getAssignedVariant() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = _remoteConfig.getBool(_enabledKey);
    if (!enabled) {
      await prefs.setString(_variantStorageKey, 'a');
      return 'a';
    }

    final override = _remoteConfig.getString(_overrideKey).trim().toLowerCase();
    if (override == 'a' || override == 'b' || override == 'c') {
      await prefs.setString(_variantStorageKey, override);
      return override;
    }

    final cached = prefs.getString(_variantStorageKey);
    if (cached == 'a' || cached == 'b' || cached == 'c') {
      return cached!;
    }

    const variants = <String>['a', 'b', 'c'];
    final assigned = variants[Random().nextInt(variants.length)];
    await prefs.setString(_variantStorageKey, assigned);
    return assigned;
  }
}

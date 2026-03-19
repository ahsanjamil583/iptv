import 'package:shared_preferences/shared_preferences.dart';
import 'package:in_app_review/in_app_review.dart';

class InAppReviewHelper {
  static const _launchCountKey = 'launch_count';
  static const _reviewDoneKey = 'review_done';

  static Future<void> handleAppLaunch() async {
    final prefs = await SharedPreferences.getInstance();

    final alreadyReviewed = prefs.getBool(_reviewDoneKey) ?? false;
    if (alreadyReviewed) return;

    int launchCount = prefs.getInt(_launchCountKey) ?? 0;
    launchCount++;
    await prefs.setInt(_launchCountKey, launchCount);
    if (launchCount >= 3) {
      final inAppReview = InAppReview.instance;

      if (await inAppReview.isAvailable()) {
        await inAppReview.requestReview();
        await prefs.setBool(_reviewDoneKey, true);
      } else {
        await inAppReview.openStoreListing(appStoreId: '6738207538');
        await prefs.setBool(_reviewDoneKey, true);
      }
    }
  }
}

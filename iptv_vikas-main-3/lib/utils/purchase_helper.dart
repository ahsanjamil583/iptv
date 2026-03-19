import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../src/colors/colors.dart';
import '../src/constants/constants.dart';
import '../view_models/premium_view_model.dart';
import '../views/premium_views/paywall_dialog.dart';

class PurchaseHelper {
  const PurchaseHelper._();

  static Future<void> showFeedback({
    required String title,
    required String message,
    bool isError = false,
  }) async {
    Get.closeAllSnackbars();
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor:
          isError ? const Color(0xFF451A1A) : const Color(0xFF0F2E26),
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
      borderRadius: 16,
      duration: Duration(seconds: isError ? 4 : 3),
    );
  }

  static Future<bool> requirePremiumAccess({
    required PremiumViewModel premiumViewModel,
    required String featureName,
    String? featureDescription,
    PaywallDialogStyle style = PaywallDialogStyle.fullscreen,
  }) async {
    if (!premiumViewModel.shouldLockPremiumFeature()) {
      return true;
    }

    await Get.dialog<void>(
      PaywallDialog(
        featureName: featureName,
        featureDescription: featureDescription ??
            'Upgrade to premium to unlock $featureName without interruptions.',
        style: style,
      ),
      barrierDismissible: true,
      useSafeArea: true,
    );
    return premiumViewModel.isPremium;
  }

  static Future<void> openPrivacyPolicy() async {
    await _openExternal(Constants.privacyUrl);
  }

  static Future<void> openTermsOfUse() async {
    await _openExternal(Constants.termOfUse);
  }

  static String purchaseButtonLabel(PremiumViewModel premiumViewModel) {
    final package = premiumViewModel.selectedPackage;
    if (package == null) {
      return 'Loading Plans...';
    }
    return 'Continue with ${premiumViewModel.packageDisplayName(package)}';
  }

  static Future<void> _openExternal(String url) async {
    await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  }
}

class PremiumEntryPoint extends StatelessWidget {
  const PremiumEntryPoint({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = Icons.workspace_premium_rounded,
  });

  final String label;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.primaryColor.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: AppColors.primaryColor.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, color: Colors.amber, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontFamily: 'youtubeSansSemiBold',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../src/colors/colors.dart';
import '../../src/constants/constants.dart';
import '../../view_models/premium_view_model.dart';
import '../../widgets/premium_badge.dart';

enum PaywallDialogStyle {
  fullscreen,
  compact,
}

class PaywallDialog extends StatefulWidget {
  const PaywallDialog({
    super.key,
    required this.featureName,
    required this.featureDescription,
    this.style = PaywallDialogStyle.fullscreen,
  });

  final String featureName;
  final String featureDescription;
  final PaywallDialogStyle style;

  @override
  State<PaywallDialog> createState() => _PaywallDialogState();
}

class _PaywallDialogState extends State<PaywallDialog> {
  final PremiumViewModel premiumViewModel = Get.find<PremiumViewModel>();
  Worker? _successWorker;
  Worker? _errorWorker;

  bool get _isCompact => widget.style == PaywallDialogStyle.compact;

  @override
  void initState() {
    super.initState();
    premiumViewModel.clearMessages();
    _successWorker =
        ever<String?>(premiumViewModel.successMessage, (String? value) {
      if (value == null || !mounted) {
        return;
      }
      _showMessage(title: 'Premium Active', message: value);
      if (Get.isDialogOpen ?? false) {
        Get.back<void>();
      }
    });
    _errorWorker =
        ever<String?>(premiumViewModel.errorMessage, (String? value) {
      if (value == null || !mounted) {
        return;
      }
      _showMessage(title: 'Purchase Error', message: value, isError: true);
    });
  }

  @override
  void dispose() {
    _successWorker?.dispose();
    _errorWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: _isCompact
          ? const EdgeInsets.all(20)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _isCompact ? 420 : 560,
          maxHeight:
              MediaQuery.of(context).size.height * (_isCompact ? 0.8 : 0.92),
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.backgroundColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white10),
          ),
          child: SafeArea(
            child: Obx(() {
              final isBusy = premiumViewModel.isPurchasing.value ||
                  premiumViewModel.isRestoringPurchases.value;

              return Stack(
                children: <Widget>[
                  SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _header(),
                        const SizedBox(height: 20),
                        _heroCard(),
                        const SizedBox(height: 16),
                        _packageList(),
                        const SizedBox(height: 16),
                        _primaryButton(),
                        const SizedBox(height: 12),
                        _restoreButton(),
                        const SizedBox(height: 12),
                        _legalLinks(),
                      ],
                    ),
                  ),
                  if (isBusy)
                    const Positioned.fill(
                      child: ColoredBox(
                        color: Color(0x55000000),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.featureName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontFamily: 'youtubeSansBold',
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.featureDescription,
                style: const TextStyle(
                  color: AppColors.greyColor,
                  fontSize: 14,
                  fontFamily: 'youtubeSans',
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: Get.back,
          child: Container(
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close_rounded, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _heroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[Color(0xFF1A2738), Color(0xFF0F1825)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          PremiumBadge(label: 'Premium'),
          SizedBox(height: 14),
          Text(
            'Go ad-free and keep your premium access synced across devices.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontFamily: 'youtubeSansBold',
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Unlock premium streaming, faster access to upgrades, and a cleaner viewing experience.',
            style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 13,
              fontFamily: 'youtubeSans',
            ),
          ),
        ],
      ),
    );
  }

  Widget _packageList() {
    if (premiumViewModel.products.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: const Text(
          'No subscription plans are available right now. Please try again in a moment.',
          style: TextStyle(
            color: AppColors.greyColor,
            fontFamily: 'youtubeSans',
          ),
        ),
      );
    }

    return Column(
      children: List<Widget>.generate(
        premiumViewModel.products.length,
        (int index) => _packageTile(
          premiumViewModel.products[index],
          index,
        ),
      ),
    );
  }

  Widget _packageTile(Package package, int index) {
    final isSelected = premiumViewModel.selectedIndex.value == index;
    final badge = premiumViewModel.packageBadge(package);
    return InkWell(
      onTap: () => premiumViewModel.selectedIndex.value = index,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryColor.withValues(alpha: 0.14)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : Colors.white10,
          ),
        ),
        child: Row(
          children: <Widget>[
            _selectionIndicator(isSelected),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          premiumViewModel.packageDisplayName(package),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontFamily: 'youtubeSansBold',
                          ),
                        ),
                      ),
                      if (badge != null)
                        PremiumBadge(label: badge, compact: true),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    package.storeProduct.priceString,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    premiumViewModel.packageSubtitle(package),
                    style: const TextStyle(
                      color: AppColors.greyColor,
                      fontSize: 12,
                      fontFamily: 'youtubeSans',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _primaryButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: premiumViewModel.products.isEmpty
            ? null
            : () async {
                await premiumViewModel.purchaseSelectedPackage();
              },
        child: Text(
          premiumViewModel.products.isEmpty
              ? 'Loading Plans...'
              : 'Continue with ${premiumViewModel.packageDisplayName(premiumViewModel.selectedPackage!)}',
          style: const TextStyle(
            fontSize: 15,
            fontFamily: 'youtubeSansBold',
          ),
        ),
      ),
    );
  }

  Widget _restoreButton() {
    return Center(
      child: TextButton(
        onPressed: () async {
          await premiumViewModel.restorePurchase();
        },
        child: Text(
          premiumViewModel.isRestoringPurchases.value
              ? 'Restoring purchases...'
              : 'Restore Purchases',
          style: const TextStyle(
            color: AppColors.greyColor,
            fontSize: 14,
            fontFamily: 'youtubeSansSemiBold',
          ),
        ),
      ),
    );
  }

  Widget _legalLinks() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _legalLink('Privacy Policy', Constants.privacyUrl),
        Container(
          height: 10,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: Colors.white24,
        ),
        _legalLink('Terms of Use', Constants.termOfUse),
      ],
    );
  }

  Widget _legalLink(String title, String url) {
    return InkWell(
      onTap: () async {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      },
      child: Text(
        title,
        style: const TextStyle(
          color: AppColors.greyColor,
          fontSize: 12,
          fontFamily: 'youtubeSansSemiBold',
        ),
      ),
    );
  }

  void _showMessage({
    required String title,
    required String message,
    bool isError = false,
  }) {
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

  Widget _selectionIndicator(bool isSelected) {
    return Container(
      height: 22,
      width: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? AppColors.primaryColor : Colors.white38,
          width: 2,
        ),
      ),
      child: Center(
        child: Container(
          height: 10,
          width: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected ? AppColors.primaryColor : Colors.transparent,
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../src/colors/colors.dart';
import '../../utils/purchase_helper.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/premium_view_model.dart';
import '../../widgets/premium_badge.dart';

class PremiumView extends StatefulWidget {
  const PremiumView({super.key});

  @override
  State<PremiumView> createState() => _PremiumViewState();
}

class _PremiumViewState extends State<PremiumView> {
  final PremiumViewModel premiumViewModel = Get.find<PremiumViewModel>();
  final FirebaseEventViewModel firebaseEventViewModel = Get.find();

  static const List<String> _features = <String>[
    'Ad-free streaming on all supported screens',
    'Purchase sync across your devices',
    'Priority access to premium-only upgrades',
  ];

  Worker? _successWorker;
  Worker? _errorWorker;

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'premium_screen');
    premiumViewModel.initialize();
    _successWorker =
        ever<String?>(premiumViewModel.successMessage, (String? value) {
      if (value == null) {
        return;
      }
      PurchaseHelper.showFeedback(
        title: 'Premium Active',
        message: value,
      );
    });
    _errorWorker =
        ever<String?>(premiumViewModel.errorMessage, (String? value) {
      if (value == null) {
        return;
      }
      PurchaseHelper.showFeedback(
        title: 'Purchase Error',
        message: value,
        isError: true,
      );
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
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Obx(() {
          final isBusy = premiumViewModel.isPurchasing.value ||
              premiumViewModel.isRestoringPurchases.value;

          return Stack(
            children: <Widget>[
              Positioned.fill(child: _backgroundImage()),
              Positioned(
                top: 16,
                right: 16,
                child: _backButton(),
              ),
              Positioned.fill(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 88, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _heroHeader(),
                      const SizedBox(height: 20),
                      if (premiumViewModel.isPremium) _statusCard(),
                      if (premiumViewModel.isPremium)
                        const SizedBox(height: 20),
                      _featuresCard(),
                      const SizedBox(height: 20),
                      if (premiumViewModel.products.isNotEmpty)
                        _packageSelector()
                      else
                        _emptyOfferingsState(),
                      const SizedBox(height: 20),
                      _primaryButton(),
                      const SizedBox(height: 16),
                      _restoreButton(),
                      const SizedBox(height: 16),
                      _legalLinks(),
                      const SizedBox(height: 12),
                      _testingHint(),
                    ],
                  ),
                ),
              ),
              if (isBusy)
                const Positioned.fill(
                  child: ColoredBox(
                    color: Color(0x66000000),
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
    );
  }

  Widget _backgroundImage() {
    return Image.asset(
      'assets/images/bg_img.png',
      fit: BoxFit.cover,
    );
  }

  Widget _backButton() {
    return InkWell(
      onTap: Get.back,
      child: Container(
        height: 42,
        width: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(width: 1, color: Colors.white12),
        ),
        child: const Icon(Icons.close_rounded, color: Colors.white),
      ),
    );
  }

  Widget _heroHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        PremiumBadge(label: 'Premium'),
        SizedBox(height: 12),
        Text(
          'Go Premium',
          style: TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontFamily: 'youtubeSansBold',
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Unlock ad-free streaming, keep your purchase synced across devices, and access premium upgrades faster.',
          style: TextStyle(
            color: AppColors.greyColor,
            fontSize: 14,
            fontFamily: 'youtubeSans',
          ),
        ),
      ],
    );
  }

  Widget _statusCard() {
    final expiration = premiumViewModel.expirationDate.value;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Your premium access is active',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontFamily: 'youtubeSansBold',
            ),
          ),
          const SizedBox(height: 6),
          Text(
            premiumViewModel.activeProductId.value == null
                ? 'Your entitlement is currently active.'
                : 'Current plan: ${premiumViewModel.activeProductId.value}',
            style: const TextStyle(
              color: AppColors.greyColor,
              fontSize: 13,
              fontFamily: 'youtubeSans',
            ),
          ),
          if (expiration != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'Renews / expires on ${expiration.toLocal().toString().split('.').first}',
              style: const TextStyle(
                color: AppColors.greyColor,
                fontSize: 12,
                fontFamily: 'youtubeSans',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _featuresCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(width: 1, color: Colors.white12),
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        color: Colors.white.withValues(alpha: 0.04),
      ),
      child: Column(
        children: _features.map((String feature) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: <Widget>[
                const Icon(Icons.check_circle, color: AppColors.primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature,
                    style: const TextStyle(
                      color: AppColors.whiteColor,
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _packageSelector() {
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
    return GestureDetector(
      onTap: () => premiumViewModel.selectedIndex.value = index,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryColor.withValues(alpha: 0.12)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : Colors.white12,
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
                  const SizedBox(height: 4),
                  Text(
                    package.storeProduct.priceString,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    premiumViewModel.packageSubtitle(package),
                    style: TextStyle(
                      color: AppColors.greyColor.withValues(alpha: 0.95),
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

  Widget _emptyOfferingsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        premiumViewModel.lastErrorMessage.value ??
            'Subscription offerings are loading. If they do not appear, verify your RevenueCat dashboard and store product configuration.',
        style: const TextStyle(
          color: AppColors.greyColor,
          fontSize: 13,
          fontFamily: 'youtubeSans',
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
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: premiumViewModel.products.isEmpty
            ? null
            : () async {
                await premiumViewModel.purchaseSelectedPackage();
              },
        child: Text(
          PurchaseHelper.purchaseButtonLabel(premiumViewModel),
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
      child: InkWell(
        onTap: () async {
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
        _legalLink('PRIVACY POLICY', PurchaseHelper.openPrivacyPolicy),
        Container(
          height: 10,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: AppColors.whiteColor.withValues(alpha: 0.5),
        ),
        _legalLink('TERMS OF USE', PurchaseHelper.openTermsOfUse),
      ],
    );
  }

  Widget _legalLink(String title, Future<void> Function() onTap) {
    return InkWell(
      onTap: onTap,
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

  Widget _testingHint() {
    return Center(
      child: Text(
        'Environment: ${premiumViewModel.revenueCatEnvironment}',
        style: TextStyle(
          color: AppColors.greyColor.withValues(alpha: 0.7),
          fontSize: 11,
          fontFamily: 'youtubeSans',
        ),
      ),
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

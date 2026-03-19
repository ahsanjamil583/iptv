import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../services/revenuecat_service.dart';
import 'login_view_model.dart';

class PremiumViewModel extends GetxController {
  PremiumViewModel();

  final RevenueCatService _revenueCatService = Get.find<RevenueCatService>();
  final LoginViewModel loginViewModel = Get.find<LoginViewModel>();

  final RxInt selectedIndex = 0.obs;
  final RxnString successMessage = RxnString();
  final RxnString errorMessage = RxnString();

  Worker? _offeringsWorker;

  RxBool get isPurchasing => _revenueCatService.isBusy;
  RxBool get isRestoringPurchases => _revenueCatService.isRestoring;
  RxBool get removeAds => _revenueCatService.hasPremiumAccess;
  RxBool get isInitialized => _revenueCatService.isInitialized;
  RxBool get hasActiveSubscription => _revenueCatService.hasPremiumAccess;
  RxBool get hasCachedPremiumAccess =>
      _revenueCatService.hasCachedPremiumAccess;
  RxBool get isLoadingOfferings => _revenueCatService.isLoadingOfferings;
  RxList<Package> get availablePackages => _revenueCatService.availablePackages;
  RxnString get activeProductId => _revenueCatService.activeProductId;
  RxnString get activeEntitlementId => _revenueCatService.activeEntitlementId;
  Rxn<DateTime> get expirationDate => _revenueCatService.expirationDate;
  RxnString get lastErrorMessage => _revenueCatService.lastErrorMessage;

  List<Package> get products => availablePackages;
  bool get isPremium => removeAds.value;
  bool get hasExpiredSubscription => _revenueCatService.hasExpiredSubscription;
  String get entitlementId => _revenueCatService.premiumEntitlementId;
  String get revenueCatEnvironment => _revenueCatService.configuredEnvironment;

  Package? get selectedPackage {
    if (products.isEmpty) {
      return null;
    }
    if (selectedIndex.value >= products.length) {
      selectedIndex.value = 0;
    }
    return products[selectedIndex.value];
  }

  Future<void> initialize([BuildContext? context]) async {
    await _revenueCatService.initialize();
    await loginViewModel.checkLoginUser();
    if (hasExpiredSubscription) {
      successMessage.value = null;
      errorMessage.value =
          'Your premium subscription has expired. Renew to restore premium access.';
    }
    update();
  }

  Future<void> refreshSubscriptionStatus() async {
    clearMessages();
    try {
      await _revenueCatService.refreshCustomerInfo(
          source: 'view_model_refresh');
      await loginViewModel.checkLoginUser();
    } on RevenueCatPurchaseException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value =
          'We could not refresh your subscription status right now.';
    }
  }

  Future<void> reloadOfferings() async {
    clearMessages();
    try {
      await _revenueCatService.refreshOfferings();
    } on RevenueCatPurchaseException catch (error) {
      errorMessage.value = error.message;
    } catch (_) {
      errorMessage.value =
          'We could not load subscription plans right now. Please try again.';
    }
  }

  Future<bool> requestPurchase(Package package) async {
    clearMessages();
    try {
      await _revenueCatService.purchasePackage(package);
      await loginViewModel.checkLoginUser();
      successMessage.value =
          'Premium unlocked successfully. Your subscription is now active.';
      return true;
    } on RevenueCatPurchaseException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value =
          'Something went wrong while completing the purchase. Please try again.';
      return false;
    }
  }

  Future<bool> purchaseSelectedPackage() async {
    final package = selectedPackage;
    if (package == null) {
      errorMessage.value = 'No purchase option is available right now.';
      return false;
    }
    return requestPurchase(package);
  }

  Future<bool> restorePurchase() async {
    clearMessages();
    try {
      await _revenueCatService.restorePurchases();
      await loginViewModel.checkLoginUser();
      if (isPremium) {
        successMessage.value =
            'Purchases restored successfully. Premium access is active.';
      } else {
        errorMessage.value =
            'No previous purchases were found for this account.';
      }
      return isPremium;
    } on RevenueCatPurchaseException catch (error) {
      errorMessage.value = error.message;
      return false;
    } catch (_) {
      errorMessage.value =
          'We could not restore purchases right now. Please try again.';
      return false;
    }
  }

  void clearMessages() {
    successMessage.value = null;
    errorMessage.value = null;
  }

  Package? get bestValuePackage {
    if (products.isEmpty) {
      return null;
    }
    return products.firstWhereOrNull(
          (Package package) => package.packageType == PackageType.annual,
        ) ??
        products.firstWhereOrNull(
          (Package package) =>
              package.storeProduct.identifier ==
              _revenueCatService.yearlyProductId,
        ) ??
        products.first;
  }

  bool isBestValuePackage(Package package) {
    return bestValuePackage?.identifier == package.identifier;
  }

  String packageDisplayName(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 'Weekly';
      case PackageType.monthly:
        return 'Monthly';
      case PackageType.annual:
        return 'Yearly';
      case PackageType.lifetime:
        return 'Lifetime';
      default:
        final id = package.storeProduct.identifier;
        if (id == _revenueCatService.monthlyProductId ||
            id == 'monthly_plan_id') {
          return 'Monthly';
        }
        if (id == _revenueCatService.yearlyProductId ||
            id == 'yearly_subscription') {
          return 'Yearly';
        }
        if (id == _revenueCatService.lifetimeProductId ||
            id == 'lifetime_plan_id') {
          return 'Lifetime';
        }
        return package.storeProduct.title.split('(').first.trim();
    }
  }

  String packageSubtitle(Package package) {
    if (package.storeProduct.description.trim().isNotEmpty) {
      return package.storeProduct.description.trim();
    }
    switch (package.packageType) {
      case PackageType.monthly:
        return 'Flexible monthly billing for premium access.';
      case PackageType.annual:
        return 'Best long-term value with yearly billing.';
      case PackageType.lifetime:
        return 'One-time purchase for permanent premium access.';
      default:
        return 'Unlock premium streaming benefits.';
    }
  }

  String? packageBadge(Package package) {
    if (isBestValuePackage(package)) {
      return 'Best Value';
    }
    if (package.packageType == PackageType.lifetime) {
      return 'Lifetime';
    }
    return null;
  }

  bool matchesConfiguredProductId(Package package) {
    return package.storeProduct.identifier ==
            _revenueCatService.monthlyProductId ||
        package.storeProduct.identifier == _revenueCatService.yearlyProductId ||
        package.storeProduct.identifier ==
            _revenueCatService.lifetimeProductId ||
        RevenueCatService.legacyProductIds.contains(
          package.storeProduct.identifier,
        );
  }

  bool shouldLockPremiumFeature([bool isPremiumFeature = true]) {
    return isPremiumFeature && !isPremium;
  }

  @override
  void onInit() {
    super.onInit();
    _offeringsWorker = ever<List<Package>>(availablePackages, (_) {
      if (selectedIndex.value >= products.length && products.isNotEmpty) {
        selectedIndex.value = 0;
      }
    });
  }

  @override
  void onClose() {
    _offeringsWorker?.dispose();
    super.onClose();
  }
}

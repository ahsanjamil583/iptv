import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/analytics_service.dart';

class RevenueCatPurchaseException implements Exception {
  RevenueCatPurchaseException({
    required this.code,
    required this.message,
    this.details,
  });

  final String code;
  final String message;
  final String? details;
}

class RevenueCatService extends GetxService {
  static RevenueCatService get to => Get.find<RevenueCatService>();

  static const String removeAdsBoxName = 'removeAds';
  static const String cachedPremiumKey = 'removeAds';
  static const String cachedProductIdKey = 'premium_product_id';
  static const String cachedEntitlementIdKey = 'premium_entitlement_id';
  static const String cachedExpirationDateKey = 'premium_expiration_date';
  static const String cachedLastSyncedAtKey = 'premium_last_synced_at';

  static const String _defaultPremiumEntitlementId = 'premium';
  static const String _defaultMonthlyProductId = 'app.monthly';
  static const String _defaultYearlyProductId = 'app.yearly';
  static const String _defaultLifetimeProductId = 'app.lifetime';

  static const Set<String> legacyProductIds = <String>{
    'weekly_plan_id',
    'monthly_plan_id',
    'lifetime_plan_id',
    'weekly_subscription',
    'monthly_subscription',
    'yearly_subscription',
  };

  static const String _defaultAndroidApiKey =
      'goog_acFQIjRgitZUEZRNaIKHfvoNDHx';
  static const String _defaultIosApiKey = 'appl_XlmEdjaEDzlMWLTzuGyToksQrHN';
  static const String _androidApiKey =
      String.fromEnvironment('REVENUECAT_ANDROID_API_KEY');
  static const String _iosApiKey =
      String.fromEnvironment('REVENUECAT_IOS_API_KEY');
  static const String _configuredEntitlementId =
      String.fromEnvironment('REVENUECAT_ENTITLEMENT_ID');
  static const String _configuredMonthlyProductId =
      String.fromEnvironment('REVENUECAT_MONTHLY_PRODUCT_ID');
  static const String _configuredYearlyProductId =
      String.fromEnvironment('REVENUECAT_YEARLY_PRODUCT_ID');
  static const String _configuredLifetimeProductId =
      String.fromEnvironment('REVENUECAT_LIFETIME_PRODUCT_ID');
  static const String _configuredEnvironment =
      String.fromEnvironment('REVENUECAT_ENV', defaultValue: 'production');

  final RxBool isInitialized = false.obs;
  final RxBool isBusy = false.obs;
  final RxBool isLoadingOfferings = false.obs;
  final RxBool isRestoring = false.obs;
  final RxBool hasPremiumAccess = false.obs;
  final RxBool hasCachedPremiumAccess = false.obs;
  final RxList<Package> availablePackages = <Package>[].obs;
  final Rxn<CustomerInfo> customerInfo = Rxn<CustomerInfo>();
  final RxnString activeProductId = RxnString();
  final RxnString activeEntitlementId = RxnString();
  final Rxn<DateTime> expirationDate = Rxn<DateTime>();
  final RxnString lastErrorMessage = RxnString();

  CustomerInfoUpdateListener? _customerInfoListener;
  Future<void>? _initializationFuture;
  bool _hadPremiumBeforeUpdate = false;

  String get premiumEntitlementId => _configuredEntitlementId.isNotEmpty
      ? _configuredEntitlementId
      : _defaultPremiumEntitlementId;

  String get monthlyProductId => _configuredMonthlyProductId.isNotEmpty
      ? _configuredMonthlyProductId
      : _defaultMonthlyProductId;

  String get yearlyProductId => _configuredYearlyProductId.isNotEmpty
      ? _configuredYearlyProductId
      : _defaultYearlyProductId;

  String get lifetimeProductId => _configuredLifetimeProductId.isNotEmpty
      ? _configuredLifetimeProductId
      : _defaultLifetimeProductId;

  String get apiKey => Platform.isIOS
      ? (_iosApiKey.isNotEmpty ? _iosApiKey : _defaultIosApiKey)
      : (_androidApiKey.isNotEmpty ? _androidApiKey : _defaultAndroidApiKey);

  bool get hasValidConfiguration => apiKey.isNotEmpty;
  bool get hasExpiredSubscription =>
      !hasPremiumAccess.value &&
      expirationDate.value != null &&
      expirationDate.value!.isBefore(DateTime.now());
  String get configuredEnvironment => _configuredEnvironment;

  Future<void> initialize() {
    return _initializationFuture ??= _initializeInternal();
  }

  Future<void> _initializeInternal() async {
    final cachedStatus = await _loadCachedStatus();
    hasCachedPremiumAccess.value = cachedStatus;
    hasPremiumAccess.value = cachedStatus;

    if (!hasValidConfiguration) {
      lastErrorMessage.value = 'RevenueCat API key is missing.';
      isInitialized.value = true;
      return;
    }

    try {
      await Purchases.setLogLevel(
        kDebugMode ? LogLevel.debug : LogLevel.warn,
      );

      await Purchases.configure(
        PurchasesConfiguration(apiKey)
          ..entitlementVerificationMode =
              EntitlementVerificationMode.informational,
      );

      _customerInfoListener ??= (CustomerInfo info) {
        _applyCustomerInfo(info, source: 'listener');
      };
      Purchases.addCustomerInfoUpdateListener(_customerInfoListener!);

      await refreshOfferings();
      await refreshCustomerInfo(source: 'init');
    } on RevenueCatPurchaseException catch (error, stackTrace) {
      lastErrorMessage.value = error.message;
      await AnalyticsService().logError(
        name: 'revenuecat_initialize_failed',
        message: error.message,
        stackTrace: stackTrace,
      );
    } catch (error, stackTrace) {
      lastErrorMessage.value = error.toString();
      await AnalyticsService().logError(
        name: 'revenuecat_initialize_failed',
        message: error.toString(),
        stackTrace: stackTrace,
      );
    } finally {
      isInitialized.value = true;
    }
  }

  Future<void> refreshOfferings() async {
    isLoadingOfferings.value = true;
    lastErrorMessage.value = null;
    try {
      final offerings = await Purchases.getOfferings();
      final currentOffering = offerings.current;
      if (currentOffering == null) {
        availablePackages.clear();
        throw RevenueCatPurchaseException(
          code: 'offerings_empty',
          message: 'No purchase options are available right now.',
        );
      }

      final supportedPackages =
          currentOffering.availablePackages.where(_isSupportedPackage).toList();
      final packages = (supportedPackages.isNotEmpty
          ? supportedPackages
          : currentOffering.availablePackages.toList())
        ..sort(
          (Package a, Package b) =>
              _packageSortWeight(a).compareTo(_packageSortWeight(b)),
        );
      availablePackages.assignAll(packages);
      if (packages.isEmpty) {
        throw RevenueCatPurchaseException(
          code: 'products_not_found',
          message:
              'RevenueCat is connected, but the configured products were not found in the current offering.',
        );
      }
      final missingConfiguredProducts = <String>[
        if (!packages.any(
          (Package package) =>
              package.storeProduct.identifier == lifetimeProductId,
        ))
          lifetimeProductId,
        if (!packages.any(
          (Package package) =>
              package.storeProduct.identifier == monthlyProductId,
        ))
          monthlyProductId,
        if (!packages.any(
          (Package package) =>
              package.storeProduct.identifier == yearlyProductId,
        ))
          yearlyProductId,
      ];
      if (missingConfiguredProducts.isNotEmpty) {
        lastErrorMessage.value =
            'Some products are not available yet: ${missingConfiguredProducts.join(', ')}';
        debugPrint(
          '[RevenueCat] Missing configured products: ${missingConfiguredProducts.join(', ')}',
        );
      }
    } on PlatformException catch (error, stackTrace) {
      final mapped = _mapPlatformError(error);
      lastErrorMessage.value = mapped.message;
      await AnalyticsService().logError(
        name: 'revenuecat_offerings_failed',
        message: mapped.message,
        stackTrace: stackTrace,
      );
      rethrow;
    } on RevenueCatPurchaseException catch (error, stackTrace) {
      lastErrorMessage.value = error.message;
      await AnalyticsService().logError(
        name: 'revenuecat_offerings_failed',
        message: error.message,
        stackTrace: stackTrace,
      );
      rethrow;
    } finally {
      isLoadingOfferings.value = false;
    }
  }

  Future<CustomerInfo> refreshCustomerInfo({String source = 'manual'}) async {
    try {
      final info = await Purchases.getCustomerInfo();
      await _applyCustomerInfo(info, source: source);
      return info;
    } on PlatformException catch (error, stackTrace) {
      final mapped = _mapPlatformError(error);
      lastErrorMessage.value = mapped.message;
      await AnalyticsService().logError(
        name: 'revenuecat_customer_info_failed',
        message: mapped.message,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<CustomerInfo> purchasePackage(Package package) async {
    isBusy.value = true;
    lastErrorMessage.value = null;

    await AnalyticsService().logEvent(
      name: 'purchase_started',
      parameters: {
        'product_id': package.storeProduct.identifier,
        'package_type': package.packageType.name,
        'store': Platform.operatingSystem,
      },
    );

    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      await _applyCustomerInfo(result.customerInfo, source: 'purchase');
      await AnalyticsService().logEvent(
        name: 'purchase_success',
        parameters: {
          'product_id': package.storeProduct.identifier,
          'package_type': package.packageType.name,
          'store': Platform.operatingSystem,
        },
      );
      return result.customerInfo;
    } on PlatformException catch (error, stackTrace) {
      final mapped = _mapPlatformError(error);
      lastErrorMessage.value = mapped.message;
      await AnalyticsService().logEvent(
        name: 'purchase_failure',
        parameters: {
          'product_id': package.storeProduct.identifier,
          'package_type': package.packageType.name,
          'error_code': mapped.code,
          'message': mapped.message,
          'store': Platform.operatingSystem,
        },
      );
      if (mapped.code != 'purchase_cancelled') {
        await AnalyticsService().logError(
          name: 'purchase_failure_error',
          message: mapped.message,
          stackTrace: stackTrace,
        );
      }
      throw mapped;
    } finally {
      isBusy.value = false;
    }
  }

  Future<CustomerInfo> restorePurchases() async {
    isRestoring.value = true;
    lastErrorMessage.value = null;
    try {
      final info = await Purchases.restorePurchases();
      await _applyCustomerInfo(info, source: 'restore');
      await AnalyticsService().logEvent(
        name: 'restore_purchases',
        parameters: {
          'restored': hasPremiumAccess.value,
          'store': Platform.operatingSystem,
        },
      );
      return info;
    } on PlatformException catch (error, stackTrace) {
      final mapped = _mapPlatformError(error);
      lastErrorMessage.value = mapped.message;
      await AnalyticsService().logError(
        name: 'restore_purchases_failed',
        message: mapped.message,
        stackTrace: stackTrace,
      );
      throw mapped;
    } finally {
      isRestoring.value = false;
    }
  }

  bool isPremiumFeatureLocked([bool featureIsPremium = true]) {
    return featureIsPremium && !hasPremiumAccess.value;
  }

  Future<void> _applyCustomerInfo(
    CustomerInfo info, {
    required String source,
  }) async {
    customerInfo.value = info;
    final entitlement = info.entitlements.active[premiumEntitlementId] ??
        info.entitlements.active.values.firstOrNull;
    final hadPremium = _hadPremiumBeforeUpdate;
    final hasPremium = entitlement != null;
    final newExpirationDate = _parseDate(entitlement?.expirationDate);

    hasPremiumAccess.value = hasPremium;
    activeEntitlementId.value = entitlement?.identifier;
    activeProductId.value = entitlement?.productIdentifier;
    expirationDate.value = newExpirationDate;

    await _cachePremiumState(
      hasPremium: hasPremium,
      productId: entitlement?.productIdentifier,
      entitlementId: entitlement?.identifier,
      expirationDate: newExpirationDate,
    );

    if (!hadPremium && hasPremium) {
      await AnalyticsService().logSubscriptionEvent(
        eventName: 'subscription_started',
        productId: entitlement.productIdentifier,
        packageType: entitlement.identifier,
        store: Platform.operatingSystem,
      );
    } else if (hadPremium && !hasPremium) {
      await AnalyticsService().logSubscriptionEvent(
        eventName: 'subscription_expired',
        productId: activeProductId.value ?? '',
        packageType: activeEntitlementId.value,
        store: Platform.operatingSystem,
      );
    }

    _hadPremiumBeforeUpdate = hasPremium;
    debugPrint(
        '[RevenueCat] Applied customer info from $source | premium=$hasPremium');
  }

  Future<bool> _loadCachedStatus() async {
    final box = await _getStatusBox();
    final premium = box.get(cachedPremiumKey, defaultValue: false) as bool;
    activeProductId.value = box.get(cachedProductIdKey) as String?;
    activeEntitlementId.value = box.get(cachedEntitlementIdKey) as String?;
    final cachedExpiration = box.get(cachedExpirationDateKey) as String?;
    expirationDate.value = _parseDate(cachedExpiration);
    _hadPremiumBeforeUpdate = premium;
    return premium;
  }

  Future<void> _cachePremiumState({
    required bool hasPremium,
    String? productId,
    String? entitlementId,
    DateTime? expirationDate,
  }) async {
    final box = await _getStatusBox();
    await box.put(cachedPremiumKey, hasPremium);
    await box.put(cachedProductIdKey, productId);
    await box.put(cachedEntitlementIdKey, entitlementId);
    await box.put(cachedExpirationDateKey, expirationDate?.toIso8601String());
    await box.put(cachedLastSyncedAtKey, DateTime.now().toIso8601String());
  }

  Future<Box> _getStatusBox() async {
    if (Hive.isBoxOpen(removeAdsBoxName)) {
      return Hive.box(removeAdsBoxName);
    }
    return Hive.openBox(removeAdsBoxName);
  }

  bool _isSupportedPackage(Package package) {
    final identifier = package.storeProduct.identifier;
    return identifier == monthlyProductId ||
        identifier == yearlyProductId ||
        identifier == lifetimeProductId ||
        legacyProductIds.contains(identifier);
  }

  Package? findPackageByProductId(String productId) {
    return availablePackages.firstWhereOrNull(
      (Package package) => package.storeProduct.identifier == productId,
    );
  }

  int _packageSortWeight(Package package) {
    switch (package.packageType) {
      case PackageType.weekly:
        return 0;
      case PackageType.monthly:
        return 1;
      case PackageType.annual:
        return 2;
      case PackageType.lifetime:
        return 3;
      default:
        return 9;
    }
  }

  DateTime? _parseDate(Object? value) {
    if (value is DateTime) {
      return value;
    }
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  RevenueCatPurchaseException _mapPlatformError(PlatformException error) {
    final code = PurchasesErrorHelper.getErrorCode(error);
    switch (code) {
      case PurchasesErrorCode.purchaseCancelledError:
        return RevenueCatPurchaseException(
          code: 'purchase_cancelled',
          message: 'Purchase cancelled.',
        );
      case PurchasesErrorCode.networkError:
        return RevenueCatPurchaseException(
          code: 'network_error',
          message: 'Network issue. Please check your connection and try again.',
        );
      case PurchasesErrorCode.purchaseNotAllowedError:
        return RevenueCatPurchaseException(
          code: 'payment_not_allowed',
          message: 'Purchases are not allowed on this device.',
        );
      case PurchasesErrorCode.productNotAvailableForPurchaseError:
        return RevenueCatPurchaseException(
          code: 'product_not_found',
          message: 'This subscription is not available right now.',
        );
      case PurchasesErrorCode.receiptAlreadyInUseError:
      case PurchasesErrorCode.invalidReceiptError:
        return RevenueCatPurchaseException(
          code: 'receipt_validation_failed',
          message: 'We could not validate this purchase receipt.',
        );
      case PurchasesErrorCode.paymentPendingError:
        return RevenueCatPurchaseException(
          code: 'payment_pending',
          message: 'Your payment is pending approval.',
        );
      default:
        return RevenueCatPurchaseException(
          code: code.name,
          message: error.message ?? 'Something went wrong with the purchase.',
          details: error.details?.toString(),
        );
    }
  }

  @override
  void onClose() {
    if (_customerInfoListener != null) {
      Purchases.removeCustomerInfoUpdateListener(_customerInfoListener!);
    }
    super.onClose();
  }
}

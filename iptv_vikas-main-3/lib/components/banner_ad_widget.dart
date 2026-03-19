import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_service.dart';
import '../view_models/premium_view_model.dart';

class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({
    super.key,
    this.placement = AdBannerPlacement.dashboardBottom,
  });

  final AdBannerPlacement placement;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  final PremiumViewModel _premiumViewModel = Get.find<PremiumViewModel>();
  final AdService _adService = Get.find<AdService>();

  BannerAd? _bannerAd;
  Timer? _refreshTimer;
  bool _isVisible = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadBanner();
      _refreshTimer = Timer.periodic(
        AdService.bannerRefreshInterval,
        (_) => _loadBanner(),
      );
    });
  }

  Future<void> _loadBanner() async {
    if (!mounted || _premiumViewModel.removeAds.value || _isLoading) {
      return;
    }

    _isLoading = true;
    final previousAd = _bannerAd;
    _bannerAd = await _adService.createAdaptiveBannerAd(
      context: context,
      placement: widget.placement,
    );
    previousAd?.dispose();

    if (!mounted) {
      _bannerAd?.dispose();
      _bannerAd = null;
      _isLoading = false;
      return;
    }

    setState(() {
      _isVisible = _bannerAd != null;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_premiumViewModel.removeAds.value || !_isVisible || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return SafeArea(
      top: false,
      child: Container(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        alignment: Alignment.center,
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/components/movies_series_modern_grid_view.dart';
import '../../src/colors/colors.dart';
import '../../utils/purchase_helper.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';
import '../../view_models/premium_view_model.dart';

class SeeAllSeriesView extends StatefulWidget {
  const SeeAllSeriesView({super.key});

  @override
  State<SeeAllSeriesView> createState() => _SeeAllSeriesViewState();
}

class _SeeAllSeriesViewState extends State<SeeAllSeriesView> {
  final List arguments = Get.arguments;
  final LoginViewModel loginViewModel = Get.find();
  final PremiumViewModel premiumViewModel = Get.find();
  final FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'see_all_series_screen');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: Text(
          arguments[0],
          style: const TextStyle(
              color: Colors.white, fontFamily: 'youtubeSansBold'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.sort, color: Colors.white),
            onPressed: () {
              // Sorting logic can be added here
            },
          ),
          Obx(() {
            if (premiumViewModel.removeAds.value) {
              return const SizedBox.shrink();
            }
            return IconButton(
              icon: const Icon(Icons.workspace_premium, color: Colors.amber),
              onPressed: () async {
                await PurchaseHelper.requirePremiumAccess(
                  premiumViewModel: premiumViewModel,
                  featureName: 'Premium Plan',
                  featureDescription:
                      'Upgrade to remove ads and keep premium features synced across devices.',
                );
              },
            );
          }),
        ],
      ),
      body: SafeArea(
        child: MoviesSeriesModernGridView(
          categoryKey: arguments[0],
          type: 'series',
          items: loginViewModel.seriesDetailAllData[arguments[0]] ?? [],
        ),
      ),
    );
  }
}

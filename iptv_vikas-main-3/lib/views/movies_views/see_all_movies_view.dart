import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';
import 'package:quick_iptv_player/components/movies_series_modern_grid_view.dart';
import '../../src/colors/colors.dart';
import '../../utils/purchase_helper.dart';
import '../../view_models/firebase_event_view_model.dart';
import '../../view_models/login_view_model.dart';
import '../../view_models/premium_view_model.dart';

class SeeAllMoviesView extends StatefulWidget {
  const SeeAllMoviesView({super.key});

  @override
  State<SeeAllMoviesView> createState() => _SeeAllMoviesViewState();
}

class _SeeAllMoviesViewState extends State<SeeAllMoviesView> {
  var arguments = Get.arguments;

  LoginViewModel loginViewModel = Get.find();

  SearchViewModel searchViewModel = Get.find();

  PremiumViewModel premiumViewModel = Get.find();

  FirebaseEventViewModel firebaseEventViewModel = Get.find();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(
        screenName: 'see_all_movie_screen');
  }

  @override
  void dispose() {
    // TODO: implement dispose
    searchViewModel.moviesSearchedData.clear();
    searchViewModel.moviesSearchDataType.value = '';
    searchViewModel.moviesSearchTextEditingController!.clear();
    super.dispose();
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
              // Existing sort logic can be added here if needed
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
          type: 'movies',
          items: loginViewModel.moviesDetailAllData[arguments[0]] ?? [],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/src/colors/colors.dart';
import 'package:quick_iptv_player/src/strings/strings.dart';
import 'package:quick_iptv_player/services/ad_service.dart';
import 'package:quick_iptv_player/view_models/connectivity_view_model.dart';
import 'package:quick_iptv_player/view_models/firebase_event_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';
import 'package:quick_iptv_player/view_models/premium_view_model.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with WidgetsBindingObserver {
  final loginViewModel = Get.find<LoginViewModel>();
  final connectivityViewModel = Get.find<ConnectivityViewModel>();
  final premiumViewModel = Get.find<PremiumViewModel>();
  final firebaseEventViewModel = Get.find<FirebaseEventViewModel>();

  String loadingText = "Fetching Setting  ...";

  @override
  void initState() {
    super.initState();
    firebaseEventViewModel.firebaseCustomEvent(screenName: 'splash_screen');
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _handleInitialization();
    });
  }

  Future<void> _handleInitialization() async {
    try {
      setState(() => loadingText = "Checking Subscription...");
      await premiumViewModel.initialize(context);
      await AdService.to.init();

      // Skip delay if user has premium
      if (premiumViewModel.removeAds.value) {
        _navigateToNextScreen();
        return;
      }

      // Optional: add small delay to show splash screen even without ads
      await Future.delayed(const Duration(seconds: 2));
      _navigateToNextScreen();
    } catch (e, stackTrace) {
      debugPrint('Initialization Error: $e\n$stackTrace');
      _navigateToNextScreen(); // fallback
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Optional: You can keep connectivity check here if needed
  }

  void _navigateToNextScreen() {
    Future.delayed(const Duration(milliseconds: 200), () {
      AdService.to.markFirstOpenCompleted();
      loginViewModel.checkLoginStatus(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: Stack(
            children: [
              backgroundImageWidget(),
              Positioned(
                bottom: 50.0,
                left: 16.0,
                right: 16.0,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    appNameWidget(),
                    const SizedBox(height: 16.0),
                    tagLineTextWidget(),
                    const SizedBox(height: 40.0),
                    SizedBox(
                      height: 112,
                      width: Get.size.width * 0.6,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            loadingText,
                            style: const TextStyle(
                              color: AppColors.greyColor,
                              fontFamily: "youtubeSansSemiBold",
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 20.0),
                          const Center(
                            child: LinearProgressIndicator(
                              color: AppColors.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget appNameWidget() {
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        children: [
          TextSpan(
            text: '${AppStrings.quick(context)} ',
            style: const TextStyle(
              color: AppColors.primaryColor,
              fontSize: 24,
              fontFamily: 'gimbal',
            ),
          ),
          TextSpan(
            text: '${AppStrings.iptvPlayer(context)} ',
            style: const TextStyle(
              color: AppColors.whiteColor,
              fontSize: 28,
              fontFamily: 'youtubeSansBold',
            ),
          ),
        ],
      ),
    );
  }

  Widget tagLineTextWidget() {
    return Text(
      AppStrings.tagLine(context),
      maxLines: 2,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: AppColors.greyColor,
        fontSize: 14,
        fontFamily: 'youtubeSansMedium',
      ),
    );
  }

  Widget backgroundImageWidget() {
    return Image.asset(
      'assets/images/bg_img.png',
      fit: BoxFit.fitWidth,
    );
  }
}

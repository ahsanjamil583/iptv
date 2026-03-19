import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/components/small_button_custom_widget.dart';
import 'package:quick_iptv_player/view_models/dashboard_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../components/sort_by_bottom_sheet_custom_widget.dart';
import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../src/strings/strings.dart';
import '../../../utils/purchase_helper.dart';
import '../../../view_models/premium_view_model.dart';
import '../../../view_models/settings_view_model.dart';

DashboardViewModel dashboardViewModel = Get.find();

LoginViewModel loginViewModel = Get.find();

SettingsViewModel settingsViewModel = Get.find();

PremiumViewModel premiumViewModel = Get.find();

class AppBarWidget extends StatelessWidget {
  const AppBarWidget({
    super.key,
    required this.currentTab,
    required this.removeAds,
  });

  final int currentTab;
  final bool removeAds;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SmallButtonCustomWidget(
                icon: 'menu_icon',
                height: 40.0,
                width: 40.0,
                iconColor: AppColors.whiteColor,
                onTap: () {
                  dashboardViewModel.scaffoldKey.currentState!.openDrawer();
                },
              ),
              const SizedBox(width: 10.0),
              Expanded(
                  child: currentTab == 0
                      ? appNameWidget(context)
                      : Text(
                          currentTab == 1
                              ? AppStrings.movies(context)
                              : currentTab == 2
                                  ? AppStrings.series(context)
                                  : AppStrings.liveTv(context),
                          maxLines: 1,
                          textAlign: TextAlign.start,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 22,
                              color: AppColors.whiteColor,
                              fontFamily: 'youtubeSansBold'),
                        )),
              const SizedBox(width: 10.0),
              currentTab == 1 && loginViewModel.moviesDetailAllData.isEmpty
                  ? const Offstage()
                  : currentTab == 2 &&
                          loginViewModel.seriesDetailAllData.isEmpty
                      ? const Offstage()
                      : currentTab == 3 &&
                              loginViewModel.liveTvDetailAllData.isEmpty
                          ? const Offstage()
                          : Row(
                              children: [
                                currentTab == 0
                                    ? const Offstage()
                                    : SmallButtonCustomWidget(
                                        icon: 'favorite_filled_icon',
                                        height: 30.0,
                                        width: 30.0,
                                        iconColor: AppColors.whiteColor,
                                        onTap: () {
                                          Get.toNamed(Routes.favoriteView);
                                        },
                                      ),
                                currentTab == 0
                                    ? const Offstage()
                                    : const SizedBox(width: 8.0),
                                currentTab == 0
                                    ? const Offstage()
                                    : SmallButtonCustomWidget(
                                        icon: 'sortby_icon',
                                        height: 30.0,
                                        width: 30.0,
                                        iconColor: AppColors.whiteColor,
                                        onTap: () {
                                          if (currentTab == 1) {
                                            sortByBottomSheetCustomWidget(
                                                context: context,
                                                selectedValue: settingsViewModel
                                                    .moviesCategoriesSortType
                                                    .value,
                                                type: "movies",
                                                sortDatatype: "categories");
                                          } else if (currentTab == 2) {
                                            sortByBottomSheetCustomWidget(
                                                context: context,
                                                selectedValue: settingsViewModel
                                                    .seriesCategoriesSortType
                                                    .value,
                                                type: "series",
                                                sortDatatype: "categories");
                                          } else if (currentTab == 3) {
                                            sortByBottomSheetCustomWidget(
                                                context: context,
                                                selectedValue: settingsViewModel
                                                    .liveTvCategoriesSortType
                                                    .value,
                                                type: "live tv",
                                                sortDatatype: "categories");
                                          }
                                        },
                                      ),
                                currentTab == 0
                                    ? const Offstage()
                                    : const SizedBox(width: 8.0),
                                removeAds
                                    ? const Offstage()
                                    : SmallButtonCustomWidget(
                                        icon: 'premium_icon',
                                        height: 30.0,
                                        width: 30.0,
                                        onTap: () async {
                                          await PurchaseHelper
                                              .requirePremiumAccess(
                                            premiumViewModel: premiumViewModel,
                                            featureName: 'Premium Plan',
                                            featureDescription:
                                                'Upgrade to remove ads and unlock premium streaming benefits.',
                                          );
                                        },
                                      ),
                              ],
                            )
            ],
          ),
          if (loginViewModel.userProfileInformation.value!.loginType != "api")
            SmallButtonCustomWidget(
              icon: 'add_icon',
              height: 30.0,
              width: 30.0,
              iconColor: AppColors.whiteColor,
              onTap: () {
                Get.toNamed(Routes.authMainView,
                    arguments: {'showBackButton': true});
                FocusScope.of(context).unfocus();
              },
            ),
        ],
      ),
    );
  }

  Widget appNameWidget(BuildContext context) {
    return Text.rich(
      textAlign: TextAlign.start,
      TextSpan(
        children: [
          TextSpan(
            text: '${AppStrings.quick(context)} ',
            style: const TextStyle(
                color: AppColors.primaryColor,
                fontSize: 15,
                fontWeight: FontWeight.normal,
                fontFamily: 'gimbal'),
          ),
          TextSpan(
            text: '${AppStrings.iptvPlayer(context)} ',
            style: const TextStyle(
                color: AppColors.whiteColor,
                fontSize: 18,
                fontFamily: 'youtubeSansBold'),
          ),
        ],
      ),
    );
  }
}

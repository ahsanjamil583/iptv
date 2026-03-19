import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/search_view_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../../../routes/app_pages.dart';
import '../../../src/colors/colors.dart';
import '../../../src/strings/strings.dart';
import '../../../view_models/dashboard_view_model.dart';

DashboardViewModel dashboardViewModel = Get.find();
LoginViewModel loginViewModel = Get.find();
SearchViewModel searchViewModel = Get.find();

class BottomTabBarWidget extends StatelessWidget {
  const BottomTabBarWidget({
    super.key,
    required this.currentIndex,
  });

  final int currentIndex;

  void _switchTab(BuildContext context, int index) {
    if (dashboardViewModel.selectedTabIndex.value == index) {
      return;
    }

    dashboardViewModel.selectedTabIndex.value = index;
    searchViewModel.searchDataType.value = '';
    searchViewModel.searchTextEditingController!.clear();
    searchViewModel.searchedData.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8.0, 6.0, 8.0, 8.0),
      decoration: BoxDecoration(
        color: AppColors.darkGreyColor,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14.0),
          topRight: Radius.circular(14.0),
        ),
        border: Border(
          top: BorderSide(
            color: AppColors.primaryColor.withValues(alpha: 0.40),
            width: 1.1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.40),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: _bottomTabBarItemWidget(
              icon: 'home_icon',
              index: 0,
              label: AppStrings.home(context),
              hideTitle: false,
              onTap: () => _switchTab(context, 0),
              currentIndex: currentIndex,
            ),
          ),
          Expanded(
            flex: 3,
            child: _bottomTabBarItemWidget(
              icon: 'live_tv_icon',
              index: 3,
              hideTitle: false,
              label: AppStrings.liveTv(context),
              onTap: () => _switchTab(context, 3),
              currentIndex: currentIndex,
            ),
          ),
          Expanded(
            flex: 2,
            child: _bottomTabBarItemWidget(
              icon: 'add_icon',
              index: 4,
              hideTitle: true,
              onTap: () {
                Get.toNamed(
                  Routes.authMainView,
                  arguments: {'showBackButton': true},
                );
                FocusScope.of(context).unfocus();
              },
              currentIndex: currentIndex,
            ),
          ),
          Expanded(
            flex: 3,
            child: _bottomTabBarItemWidget(
              icon: 'movies_icon',
              index: 1,
              hideTitle: false,
              label: AppStrings.movies(context),
              onTap: () => _switchTab(context, 1),
              currentIndex: currentIndex,
            ),
          ),
          Expanded(
            flex: 3,
            child: _bottomTabBarItemWidget(
              icon: 'series_icon',
              index: 2,
              hideTitle: false,
              label: AppStrings.series(context),
              onTap: () => _switchTab(context, 2),
              currentIndex: currentIndex,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomTabBarItemWidget({
    required VoidCallback onTap,
    required bool hideTitle,
    required int currentIndex,
    required int index,
    required String icon,
    String? label,
  }) {
    final bool isActive = currentIndex == index;
    final bool isActionButton = hideTitle;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3.0),
      child: InkWell(
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: isActionButton ? 8.0 : 6.0,
            vertical: 6.0,
          ),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primaryColor.withValues(alpha: 0.20)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12.0),
            border: Border.all(
              color: isActive
                  ? AppColors.primaryColor
                  : AppColors.greyColor.withValues(alpha: 0.35),
              width: isActive ? 1.2 : 0.8,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: isActionButton ? 18 : 20,
                width: isActionButton ? 18 : 20,
                child: SvgPicture.asset(
                  'assets/icons/$icon.svg',
                  colorFilter: ColorFilter.mode(
                    isActive
                        ? AppColors.primaryColor
                        : AppColors.whiteColor,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              if (!hideTitle) const SizedBox(height: 3),
              if (!hideTitle)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$label',
                    style: TextStyle(
                      color: isActive
                          ? AppColors.primaryColor
                          : AppColors.whiteColor,
                      fontSize: 10,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

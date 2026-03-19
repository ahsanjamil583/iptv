import 'package:get/get.dart';
import 'package:quick_iptv_player/views/switch_profile/switch_profile_widget.dart';

import '../splash_view.dart';
import '../views/auth_views/add_api_view.dart';
import '../views/auth_views/auth_main_view.dart';
import '../views/auth_views/load_m3u_view.dart';
import '../views/dashboard_views/dashboard_view.dart';
import '../views/epg/epg_view.dart';
import '../views/epg/single_epg_view.dart';
import '../views/favorite_views/favorite_view.dart';
import '../views/live_tv_views/see_all_live_tv_view.dart';
import '../views/live_tv_views/live_tv_split_view.dart';
import '../views/live_tv_views/live_tv_epg_view.dart';
import '../views/movie_detail_views/movie_detail_view.dart';
import '../views/movies_views/see_all_movies_view.dart';
import '../views/multi_screen_view/multi_screen_view.dart';
import '../views/multi_screen_view/show_live_tv_categories_view.dart';
import '../views/multi_screen_view/show_single_category_data_view.dart';
import '../views/onboard_views/onboard_view.dart';
import '../views/premium_views/premium_view.dart';
import '../views/profile_views/profile_view.dart';
import '../views/series_detail_views/series_detail_view.dart';
import '../views/series_views/see_all_series_view.dart';
import '../views/setting_views/setting_view.dart';
import '../views/video_player_views/video_player_view.dart';


part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const initial = Routes.splashView;

  static final routes = [
    GetPage(
      name: Routes.splashView,
      page: () => const SplashView(),
    ),
    GetPage(
      name: Routes.authMainView,
      page: () => const AuthMainView(),
    ),
    GetPage(
      name: Routes.addApiView,
      page: () => const AddApiView(),
    ),
    GetPage(
      name: Routes.loadM3uView,
      page: () => const LoadM3uView(),
    ),
    GetPage(
      name: Routes.dashboardView,
      page: () => const DashboardView(),
    ),
    GetPage(
      name: Routes.seeAllLiveTvView,
      page: () => const SeeAllLiveTvView(),
    ),
    GetPage(
      name: Routes.seeAllMoviesView,
      page: () => const SeeAllMoviesView(),
    ),
    GetPage(
      name: Routes.seeAllSeriesView,
      page: () => const SeeAllSeriesView(),
    ),
    GetPage(
      name: Routes.movieDetailView,
      page: () => const MovieDetailView(),
    ),
    GetPage(
      name: Routes.seriesDetailView,
      page: () => const SeriesDetailView(),
    ),
    GetPage(
      name: Routes.videoPlayerView,
      page: () => const VideoPlayerView(),
    ),
    GetPage(
      name: Routes.favoriteView,
      page: () => const FavoriteView(),
    ),
    GetPage(
      name: Routes.settingView,
      page: () => const SettingView(),
    ),
    GetPage(
      name: Routes.profileView,
      page: () => const ProfileView(),
    ),
    GetPage(
      name: Routes.switchProfile,
      page: () => const SwitchProfileWidget(),
    ),
    GetPage(
      name: Routes.premiumView,
      page: () => const PremiumView(),
    ),
    GetPage(
      name: Routes.epgView,
      page: () => const EpgView(),
    ),
    GetPage(
      name: Routes.singleEpgView,
      page: () => const SingleEpgView(),
    ),
    GetPage(
      name: Routes.multiScreenView,
      page: () => const MultiScreenView(),
    ),
    GetPage(
      name: Routes.showLiveTvCategoriesView,
      page: () => const ShowLiveTvCategoriesView(),
    ),
    GetPage(
      name: Routes.showSingleCategoryDataView,
      page: () => const ShowSingleCategoryDataView(),
    ),
    GetPage(
      name: Routes.onboardView,
      page: () => const OnboardView(),
    ),
    GetPage(
      name: Routes.liveTvSplitView,
      page: () => const LiveTvSplitScreenView(),
    ),
    GetPage(
      name: Routes.liveTvEpgView,
      page: () => const LiveTvEpgView(),
    ),
  ];
}

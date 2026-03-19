import 'dart:async';
import 'dart:io';

import 'package:quick_iptv_player/services/cast_service.dart';
import 'package:quick_iptv_player/services/pip_service.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quick_iptv_player/app_constant.dart';
import 'package:quick_iptv_player/services/firebase_service.dart';

import 'bindings/initial_bindings.dart';
import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'models/custom_models/all_detail_data_models/movie_all_detail_data_model.dart';
import 'models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import 'models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import 'models/custom_models/favorites_data_models/favorite_model.dart';
import 'models/custom_models/favorites_data_models/profile_favorite_model.dart';
import 'models/custom_models/resume_video_models/profile_resume_video_model.dart';
import 'models/custom_models/resume_video_models/resume_video_model.dart';
import 'models/custom_models/setting_models/settings_model.dart';
import 'models/custom_models/user_account_detail_models/user_account_detail_model.dart';
import 'models/custom_models/user_profile_data_models/user_profile_data_model.dart';
import 'models/recently_watched_model.dart';
import 'routes/app_pages.dart';
import 'src/colors/colors.dart';
import 'package:quick_iptv_player/services/performance_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ✅ Enable Crashlytics collection (important!)
  if (!kDebugMode) {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  }

  // Initialize Firebase
  final firebaseService = FirebaseService();
  await firebaseService.initialize();
  Get.put(firebaseService);

  // ✅ STEP 3: Initialize CastService
  Get.put(CastService(), permanent: true);

  Get.put(PipService(), permanent: true);

  Get.put(PerformanceService(), permanent: true);

  // Initialize media_kit for iOS video playback
  if (Platform.isIOS) {
    MediaKit.ensureInitialized();
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: AppColors.blackColor,
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  if (!kDebugMode) {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

    FirebaseAnalytics analytics = FirebaseAnalytics.instance;

    analytics.setAnalyticsCollectionEnabled(true);

    FirebaseAnalyticsObserver(analytics: analytics);
  }

  await Hive.initFlutter();

  var dir = await getApplicationDocumentsDirectory();

  Hive
    ..registerAdapter(UserAccountDetailModelAdapter())
    ..registerAdapter(MoviesSeriesDetailDataModelAdapter())
    ..registerAdapter(LiveTvDetailDataModelAdapter())
    ..registerAdapter(UserProfileDataModelAdapter())
    ..registerAdapter(FavoriteModelAdapter())
    ..registerAdapter(ProfileFavoriteModelAdapter())
    ..registerAdapter(SettingsModelAdapter())
    ..registerAdapter(ProfileResumeVideoModelAdapter())
    ..registerAdapter(RecentlyWatchedModelAdapter())
    ..registerAdapter(ResumeVideoModelAdapter())
    ..registerAdapter(MovieAllDetailDataModelAdapter())
    ..registerAdapter(InfoAdapter())
    ..registerAdapter(AudioAdapter())
    ..registerAdapter(TagsAdapter())
    ..registerAdapter(VideoAdapter())
    ..registerAdapter(MovieDataAdapter());

  await Hive.openBox(
    "removeAds",
  );
  await Hive.openBox("language");
  await Hive.openBox<UserProfileDataModel>('profiles', path: dir.path);
  await Hive.openBox<UserAccountDetailModel>('userAccountDetail',
      path: dir.path);
  await Hive.openBox<ProfileFavoriteModel>('favoriteMovies', path: dir.path);
  await Hive.openBox<ProfileFavoriteModel>('favoriteSeries', path: dir.path);
  await Hive.openBox<ProfileFavoriteModel>('favoriteLiveTv', path: dir.path);
  await Hive.openBox<SettingsModel>('settings', path: dir.path);
  await Hive.openBox<ProfileResumeVideoModel>('continueWatchingMovies',
      path: dir.path);
  await Hive.openBox<RecentlyWatchedModel>(AppConstant.recentlyWatchedMovies,
      path: dir.path);
  await Hive.openBox<RecentlyWatchedModel>(AppConstant.recentlyWatchedSeries,
      path: dir.path);
  await Hive.openBox<RecentlyWatchedModel>(AppConstant.recentlyWatchedLiveTv,
      path: dir.path);

  runApp(MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeResolutionCallback: (locale, supportedLocales) {
        for (var supportedLocale in supportedLocales) {
          if (supportedLocale.languageCode == locale?.languageCode) {
            return supportedLocale;
          }
        }
        // Fallback to first locale if device language is not supported
        return supportedLocales.first;
      },
      navigatorObservers: [
        FirebaseService.to.observer, // ✅ Use FirebaseService's observer
      ],
      title: "Quick IPTV Player",
      initialRoute: AppPages.initial,
      initialBinding: InitialBinding(),
      getPages: AppPages.routes,
      theme: ThemeData(
        primaryColor: AppColors.primaryColor,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

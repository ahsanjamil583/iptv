import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';

import '../../components/image_custom_widget.dart';
import '../../components/small_button_custom_widget.dart';
import '../../components/title_custom_text_widget.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../src/strings/strings.dart';
import '../../view_models/login_view_model.dart';
import '../../view_models/multi_screen_view_model.dart';

class ShowLiveTvCategoriesView extends StatefulWidget {
  const ShowLiveTvCategoriesView({super.key});

  @override
  State<ShowLiveTvCategoriesView> createState() =>
      _ShowLiveTvCategoriesViewState();
}

class _ShowLiveTvCategoriesViewState extends State<ShowLiveTvCategoriesView> {
  final LoginViewModel loginViewModel = Get.find();
  final MultiScreenViewModel multiScreenViewModel = Get.find();

  late final Map<String, dynamic> dataValue;

  @override
  void initState() {
    super.initState();
    dataValue = _normalizeArguments(Get.arguments);
  }

  Map<String, dynamic> _normalizeArguments(dynamic rawArguments) {
    if (rawArguments is Map<String, dynamic>) {
      return rawArguments;
    }
    if (rawArguments is List) {
      return <String, dynamic>{
        'slotIndex': rawArguments.isNotEmpty ? rawArguments[0] : 0,
        'whichScreen': rawArguments.length > 1 ? rawArguments[1] : null,
        'contentType': 'live tv',
      };
    }
    return const <String, dynamic>{
      'slotIndex': 0,
      'whichScreen': null,
      'contentType': 'live tv',
    };
  }

  String get _contentType =>
      multiScreenViewModel.normalizeContentType(dataValue['contentType']);

  String get _screenTitle {
    switch (_contentType) {
      case 'movies':
        return 'Movies';
      case 'series':
        return 'Series';
      default:
        return 'Live Tv';
    }
  }

  String get _errorIcon {
    switch (_contentType) {
      case 'movies':
        return 'movies_icon';
      case 'series':
        return 'series_icon';
      default:
        return 'live_tv_icon';
    }
  }

  BoxFit get _imageFit =>
      _contentType == 'live tv' ? BoxFit.contain : BoxFit.cover;

  String? get _imageType => _contentType == 'live tv' ? 'Live Tv' : null;

  Map<String, List<dynamic>> get _categoryData {
    switch (_contentType) {
      case 'movies':
        return loginViewModel.moviesDetailAllData.map(
          (key, value) => MapEntry(key, List<dynamic>.from(value)),
        );
      case 'series':
        return loginViewModel.seriesDetailAllData.map(
          (key, value) => MapEntry(key, List<dynamic>.from(value)),
        );
      default:
        return loginViewModel.liveTvDetailAllData.map(
          (key, value) => MapEntry(key, List<dynamic>.from(value)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryData = _categoryData;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: SizedBox(
          height: Get.size.height,
          width: Get.size.width,
          child: Column(
            children: [
              appBarWidget(),
              Expanded(
                child: categoryData.isEmpty
                    ? noDataFoundWidget()
                    : ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 10.0),
                        itemCount: categoryData.length,
                        itemBuilder: (context, index) {
                          final categoryKey =
                              categoryData.keys.elementAt(index);
                          final categoryItems = categoryData[categoryKey] ?? [];
                          return SizedBox(
                            height: 136,
                            child: Column(
                              children: [
                                TitleCustomTextWidget(
                                  title: categoryKey,
                                  subTitle: AppStrings.seeAll(context),
                                  onTapSubTitle: () {
                                    Get.toNamed(
                                      Routes.showSingleCategoryDataView,
                                      arguments: <String, dynamic>{
                                        'categoryKey': categoryKey,
                                        'slotIndex': dataValue['slotIndex'],
                                        'whichScreen': dataValue['whichScreen'],
                                        'contentType': _contentType,
                                      },
                                    );
                                  },
                                ),
                                const SizedBox(height: 4.0),
                                Expanded(
                                  child: ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    scrollDirection: Axis.horizontal,
                                    itemCount: categoryItems.length > 10
                                        ? 10
                                        : categoryItems.length,
                                    itemBuilder: (context, itemIndex) {
                                      final item = categoryItems[itemIndex];
                                      return Row(
                                        children: [
                                          cardWidget(
                                            item: item,
                                            categoryKey: categoryKey,
                                            index: itemIndex,
                                          ),
                                          const SizedBox(width: 10.0),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget noDataFoundWidget() {
    return InkWell(
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      onTap: () {},
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SvgPicture.asset("assets/icons/empty_icon.svg"),
          const SizedBox(height: 10.0),
          const Text(
            "No Data Found",
            style: TextStyle(
              color: AppColors.greyColor,
              fontSize: 14,
              fontFamily: 'youtubeSansSemiBold',
            ),
          ),
        ],
      ),
    );
  }

  Widget cardWidget({
    required dynamic item,
    required String categoryKey,
    required int index,
  }) {
    return Stack(
      children: [
        Container(
          width: 125,
          height: Get.size.height,
          padding: const EdgeInsets.all(6.0),
          decoration: BoxDecoration(
            color: AppColors.whiteColor,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: ImageCustomWidget(
            url: item.logo?.toString(),
            errorIcon: _errorIcon,
            boxFit: _imageFit,
            type: _imageType,
          ),
        ),
        Positioned.fill(
          child: InkWell(
            hoverColor: Colors.transparent,
            highlightColor: Colors.transparent,
            focusColor: Colors.transparent,
            splashColor: Colors.transparent,
            onTap: () async {
              debugPrint(
                '[MultiScreenPicker] Slot ${dataValue['slotIndex']} selected '
                '${item.name} from category $categoryKey type=$_contentType',
              );

              await multiScreenViewModel.initializeSelection(
                index: dataValue['slotIndex'] as int? ?? 0,
                contentType: _contentType,
                selectedItem: item,
                category: categoryKey,
              );

              Get.until(
                  (route) => route.settings.name == Routes.multiScreenView);
            },
            child: Container(
              color: AppColors.blackColor.withValues(alpha: 0.2),
            ),
          ),
        ),
      ],
    );
  }

  Widget appBarWidget() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8.0, 16.0, 8.0, 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SmallButtonCustomWidget(
            icon: 'back_icon',
            height: 40.0,
            width: 40.0,
            iconColor: AppColors.whiteColor,
            onTap: () {
              Get.back();
            },
          ),
          const SizedBox(width: 10.0),
          Expanded(
            child: Text(
              _screenTitle,
              maxLines: 1,
              textAlign: TextAlign.start,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                color: AppColors.whiteColor,
                fontFamily: 'youtubeSansBold',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

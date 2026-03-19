import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../components/image_custom_widget.dart';
import '../../components/small_button_custom_widget.dart';
import '../../routes/app_pages.dart';
import '../../src/colors/colors.dart';
import '../../view_models/login_view_model.dart';
import '../../view_models/multi_screen_view_model.dart';

class ShowSingleCategoryDataView extends StatefulWidget {
  const ShowSingleCategoryDataView({super.key});

  @override
  State<ShowSingleCategoryDataView> createState() =>
      _ShowSingleCategoryDataViewState();
}

class _ShowSingleCategoryDataViewState
    extends State<ShowSingleCategoryDataView> {
  final LoginViewModel loginViewModel = Get.find();
  final MultiScreenViewModel multiScreenViewModel = Get.find();

  late final Map<String, dynamic> arguments;

  @override
  void initState() {
    super.initState();
    arguments = _normalizeArguments(Get.arguments);
  }

  Map<String, dynamic> _normalizeArguments(dynamic rawArguments) {
    if (rawArguments is Map<String, dynamic>) {
      return rawArguments;
    }
    if (rawArguments is List) {
      return <String, dynamic>{
        'categoryKey': rawArguments.isNotEmpty ? rawArguments[0] : '',
        'slotIndex': rawArguments.length > 1 && rawArguments[1] is List
            ? rawArguments[1][0]
            : 0,
        'whichScreen': rawArguments.length > 1 && rawArguments[1] is List
            ? rawArguments[1][1]
            : null,
        'contentType': 'live tv',
      };
    }
    return const <String, dynamic>{
      'categoryKey': '',
      'slotIndex': 0,
      'whichScreen': null,
      'contentType': 'live tv',
    };
  }

  String get _contentType =>
      multiScreenViewModel.normalizeContentType(arguments['contentType']);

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

  List<dynamic> get _items {
    final key = arguments['categoryKey']?.toString() ?? '';
    switch (_contentType) {
      case 'movies':
        return List<dynamic>.from(
            loginViewModel.moviesDetailAllData[key] ?? const []);
      case 'series':
        return List<dynamic>.from(
            loginViewModel.seriesDetailAllData[key] ?? const []);
      default:
        return List<dynamic>.from(
            loginViewModel.liveTvDetailAllData[key] ?? const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            appBarWidget(),
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                scrollDirection: Axis.vertical,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return cardWidget(
                    logoUrl: item.logo?.toString(),
                    name: item.name?.toString() ?? '',
                    onTap: () async {
                      debugPrint(
                        '[MultiScreenPicker] Slot ${arguments['slotIndex']} selected '
                        '${item.name} from category ${arguments['categoryKey']} '
                        'type=$_contentType',
                      );

                      await multiScreenViewModel.initializeSelection(
                        index: arguments['slotIndex'] as int? ?? 0,
                        contentType: _contentType,
                        selectedItem: item,
                        category: arguments['categoryKey']?.toString() ?? '',
                      );

                      Get.until(
                        (route) =>
                            route.settings.name == Routes.multiScreenView,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cardWidget({String? logoUrl, String? name, VoidCallback? onTap}) {
    return InkWell(
      hoverColor: Colors.transparent,
      highlightColor: Colors.transparent,
      focusColor: Colors.transparent,
      splashColor: Colors.transparent,
      onTap: onTap,
      child: SizedBox(
        height: 98,
        width: Get.size.width,
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(6.0),
              decoration: BoxDecoration(
                color: AppColors.whiteColor,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: ImageCustomWidget(
                url: logoUrl,
                errorIcon: _errorIcon,
                boxFit: _imageFit,
                type: _imageType,
              ),
            ),
            const SizedBox(width: 18.0),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.whiteColor,
                      fontFamily: 'youtubeSansSemiBold',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
              "${arguments['categoryKey'] ?? ''}",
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

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:math' as math;

import '../../../components/image_custom_widget.dart';
import '../../../components/small_button_custom_widget.dart';
import '../../../src/colors/colors.dart';
import '../../../view_models/favorite_view_model.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

FavoriteViewModel favoriteViewModel = Get.find();

class TopWidget extends StatefulWidget {
  final String? keyValue;
  final int? index;
  const TopWidget({super.key, this.keyValue, this.index});

  @override
  State<TopWidget> createState() => _TopWidgetState();
}

class _TopWidgetState extends State<TopWidget> {
  bool? isFavorite;

  @override
  void initState() {
    // TODO: implement initState
    isFavorite = favoriteViewModel.checkFavoriteItem(
        name: loginViewModel
            .moviesDetailAllData[widget.keyValue]![widget.index!].name,
        dataType: 'favoriteMovies');
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : Get.size.width;
        final maxHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : Get.size.height * 0.4;
        final isLandscape = maxWidth > maxHeight;
        final portraitMaxHeight = math.max(140.0, Get.size.height * 0.46);
        final portraitMinHeight = math.min(220.0, portraitMaxHeight);
        final headerHeight = isLandscape
            ? maxHeight
            : (maxHeight < portraitMinHeight
                ? maxHeight
                : (maxHeight.clamp(portraitMinHeight, portraitMaxHeight)
                    as double));

        return SizedBox(
          height: headerHeight,
          width: maxWidth,
          child: Container(
            color: AppColors.greyColor.withOpacity(0.3),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImageCustomWidget(
                  url: loginViewModel.moviesDetailAllData[widget.keyValue] ==
                          null
                      ? ""
                      : loginViewModel
                          .moviesDetailAllData[widget.keyValue]![widget.index!]
                          .logo
                          .toString(),
                  errorIcon: "movies_icon",
                  boxFit: BoxFit.cover,
                ),
                Container(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [
                      0.2,
                      0.5,
                      0.7,
                    ],
                    colors: [
                      AppColors.blackColor.withOpacity(0.7),
                      AppColors.blackColor.withOpacity(0.0),
                      AppColors.blackColor.withOpacity(0.7),
                    ],
                  )),
                ),
                Positioned(
                  top: 16.0,
                  left: 16.0,
                  right: 16.0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SmallButtonCustomWidget(
                        icon: 'back_icon',
                        height: 30.0,
                        bgColor: AppColors.whiteColor.withOpacity(0.2),
                        width: 30.0,
                        iconColor: AppColors.whiteColor,
                        onTap: () {
                          Get.back();
                        },
                      ),
                      SmallButtonCustomWidget(
                        icon: 'favorite_small_filled_icon',
                        height: 30.0,
                        addBg: true,
                        bgColor: AppColors.whiteColor.withOpacity(0.2),
                        width: 30.0,
                        iconColor: isFavorite!
                            ? AppColors.primaryColor
                            : AppColors.whiteColor,
                        onTap: () {
                          favoriteViewModel.addOrRemoveFromFavorites(
                              key: widget.keyValue,
                              index: widget.index!,
                              name: loginViewModel
                                  .moviesDetailAllData[widget.keyValue]![
                                      widget.index!]
                                  .name,
                              type: 'movies',
                              dataType: 'favoriteMovies',
                              context: context,
                              action: isFavorite! ? "Remove" : "Add");

                          setState(() {
                            isFavorite = !isFavorite!;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 16.0,
                  left: 18.0,
                  right: 18.0,
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                              loginViewModel.moviesDetailAllData[
                                          widget.keyValue] ==
                                      null
                                  ? ""
                                  : loginViewModel
                                      .moviesDetailAllData[widget.keyValue]![
                                          widget.index!]
                                      .name,
                              style: TextStyle(
                                  color: AppColors.whiteColor,
                                  fontSize: isLandscape ? 20 : 16,
                                  fontFamily: 'youtubeSansBold'),
                              maxLines: isLandscape ? 3 : 2,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

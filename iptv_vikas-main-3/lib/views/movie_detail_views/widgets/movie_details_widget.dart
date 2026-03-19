import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

class MovieDetailsWidget extends StatelessWidget {
  final String? keyValue;
  final int? index;
  const MovieDetailsWidget({super.key, this.keyValue, this.index});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return Column(
        children: [
          tileWidget(
            title: 'Release Date',
            value:
                "${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.releasedate.toString().isEmpty ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.releasedate == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.releasedate.toString()}",
          ),
          tileWidget(
            title: 'Duration',
            value:
                "${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.duration.toString().isEmpty ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.duration == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.duration}",
          ),
          tileWidget(
            title: 'Genre',
            value:
                "${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.genre.toString().isEmpty ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.genre == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.genre}",
          ),
          tileWidget(
            title: 'Rating',
            value:
                "${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString() == "0" ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString() == "null" ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.isEmpty ? "N/A" : double.parse(loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().contains(',') ? loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().replaceAll(',', '.') : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().contains('/') ? loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().split('/').first.toString() : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().contains(r"\") ? loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString().split(r"\").first.toString() : loginViewModel.moviesDetailAllData[keyValue]![index!].rating.toString()).toStringAsFixed(1)}",
          ),
          tileWidget(
            title: 'Cast',
            value:
                "${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.actors.toString().isEmpty ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.actors == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].videoAllDetail.info.actors}",
          ),
          tileWidget(
            title: 'Overview',
            value:
                '${loginViewModel.moviesDetailAllData[keyValue] == null ? "N/A" : loginViewModel.moviesDetailAllData[keyValue]![index!].overview}',
          )
        ],
      );
    });
  }

  Widget tileWidget({title, value}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth = constraints.maxWidth > 520 ? 132.0 : 108.0;

          return Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelWidth,
                child: Text(
                  "$title :",
                  style: const TextStyle(
                    color: AppColors.whiteColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansBold',
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  "$value",
                  style: const TextStyle(
                    color: AppColors.greyColor,
                    fontSize: 14,
                    fontFamily: 'youtubeSansSemiBold',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../src/colors/colors.dart';
import '../../../view_models/login_view_model.dart';

LoginViewModel loginViewModel = Get.find();

class SeriesDetailsWidget extends StatelessWidget {
  final String? keyValue;
  final int? index;
  const SeriesDetailsWidget({super.key,this.keyValue,this.index});

  @override
  Widget build(BuildContext context) {
    return Obx((){
      return Column(
        children: [
          tileWidget(
            title: 'Directed By',
            value: '${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.director.toString().isEmpty?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.director==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.director}',
          ),
          tileWidget(
            title: 'Release Date',
            value: "${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.releaseDate.toString().isEmpty?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.releaseDate==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.releaseDate.toString()}",
          ),
          tileWidget(
            title: 'Genre',
            value: "${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.genre.toString().isEmpty?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.genre==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.genre}",
          ),
          tileWidget(
            title: 'Rating',
            value: "${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString()=="0"?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString()=="null"?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].rating.isEmpty?"N/A":double.parse(loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString().contains(',')?loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString().replaceAll(',', '.'):loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString().contains('/')?loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString().split('/').first.toString():loginViewModel.seriesDetailAllData[keyValue]![index!].rating.toString()).toStringAsFixed(1)}",
          ),
          tileWidget(
            title: 'Cast',
            value: "${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.cast.toString().isEmpty?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.cast==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].videoAllDetail.info.cast}",
          ),
          tileWidget(
            title: 'Overview',
            value: '${loginViewModel.seriesDetailAllData[keyValue]==null?"N/A":loginViewModel.seriesDetailAllData[keyValue]![index!].overview}',
          )

        ],
      );
    });
  }

  Widget tileWidget({title,value}){
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 1,child: Text("${title} :",style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),)),
        Expanded(flex: 2,child: Text("${value}",style: const TextStyle(color: AppColors.greyColor,fontSize: 14,fontFamily: 'youtubeSansSemiBold'))),
      ],
    );
  }
}

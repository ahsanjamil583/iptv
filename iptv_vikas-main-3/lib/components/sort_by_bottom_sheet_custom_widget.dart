import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../src/colors/colors.dart';
import '../src/strings/strings.dart';
import '../view_models/settings_view_model.dart';

SettingsViewModel settingsViewModel = Get.find();

void sortByBottomSheetCustomWidget({context,selectedValue,type,sortDatatype}){
  showModalBottomSheet(
      backgroundColor: AppColors.backgroundColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
              topRight: Radius.circular(25.0),
              topLeft: Radius.circular(25.0))),
      context: context,
      builder: (BuildContext bc) {
        return WillPopScope(
          onWillPop: () async {
            return true;
          },
          child: Container(
            height: Get.size.height * 0.24,
            width: Get.size.width,
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  textAlign: TextAlign.center,
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${AppStrings.sort(context)} ',
                        style: const TextStyle(color: AppColors.primaryColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                      ),
                      TextSpan(
                        text: '${AppStrings.by(context)} ',
                        style: const TextStyle(color: AppColors.whiteColor,fontSize: 20,fontFamily: 'youtubeSansBold'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10.0,),
                cardWidget(
                  value: "Default",
                  selectedValue: selectedValue,
                  onTap: (){
                    if(sortDatatype=="categories"){
                      if(type=="movies"){
                        settingsViewModel.moviesCategoriesSortType.value = "Default";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesCategoriesSortType.value = "Default";
                      }
                      else if(type=="live tv"){
                        settingsViewModel.liveTvCategoriesSortType.value = "Default";
                      }
                      settingsViewModel.sortCategoryAccordingTo(type: type, value: "Default",);
                    }
                    else if(sortDatatype=="data"){
                      if(type=="movies"){
                        settingsViewModel.moviesDataSortType.value = "Default";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesDataSortType.value = "Default";
                      }
                      settingsViewModel.sortDataAccordingTo(type: type, value: "Default",);
                    }
                  }
                ),
                cardWidget(
                  value: "Ascending (A-Z)",
                  selectedValue: selectedValue,
                  onTap: (){
                    if(sortDatatype=="categories"){
                      if(type=="movies"){
                        settingsViewModel.moviesCategoriesSortType.value = "Ascending (A-Z)";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesCategoriesSortType.value = "Ascending (A-Z)";
                      }
                      else if(type=="live tv"){
                        settingsViewModel.liveTvCategoriesSortType.value = "Ascending (A-Z)";
                      }
                      settingsViewModel.sortCategoryAccordingTo(type: type, value: "Ascending (A-Z)",);
                    }
                    else if(sortDatatype=="data"){
                      if(type=="movies"){
                        settingsViewModel.moviesDataSortType.value = "Ascending (A-Z)";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesDataSortType.value = "Ascending (A-Z)";
                      }
                      settingsViewModel.sortDataAccordingTo(type: type, value: "Ascending (A-Z)",);
                    }

                  }
                ),
                cardWidget(
                  value: "Descending (Z-A)",
                  selectedValue: selectedValue,
                  onTap: (){
                    if(sortDatatype=="categories"){
                      if(type=="movies"){
                        settingsViewModel.moviesCategoriesSortType.value = "Descending (Z-A)";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesCategoriesSortType.value = "Descending (Z-A)";
                      }
                      else if(type=="live tv"){
                        settingsViewModel.liveTvCategoriesSortType.value = "Descending (Z-A)";
                      }
                      settingsViewModel.sortCategoryAccordingTo(type: type, value: "Descending (Z-A)",);
                    }
                    else if(sortDatatype=="data"){
                      if(type=="movies"){
                        settingsViewModel.moviesDataSortType.value = "Descending (Z-A)";
                      }
                      else if(type=="series"){
                        settingsViewModel.seriesDataSortType.value = "Descending (Z-A)";
                      }
                      settingsViewModel.sortDataAccordingTo(type: type, value: "Descending (Z-A)",);
                    }
                  }
                )
              ],
            ),
          ),
        );
      }).then((result) {
  });
}

Widget cardWidget({onTap,value,selectedValue}){
  return InkWell(
    hoverColor: Colors.transparent,
    highlightColor: Colors.transparent,
    focusColor: Colors.transparent,
    splashColor: Colors.transparent,
    onTap:onTap,
    child: Container(
      height: 45,
      width: Get.size.width,
      padding: const EdgeInsets.symmetric(horizontal: 10.0),
      decoration: BoxDecoration(
        color: selectedValue==value?AppColors.primaryColor:null,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Row(
        children: [
          const Icon(Icons.circle,color: AppColors.whiteColor,size: 6.0,),
          const SizedBox(width: 10.0,),
          Text(value,style: const TextStyle(color: AppColors.whiteColor,fontSize: 14,fontFamily: 'youtubeSansBold'),)
        ],
      ),
    ),
  );
}

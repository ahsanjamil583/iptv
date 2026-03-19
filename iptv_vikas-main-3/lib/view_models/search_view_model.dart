import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../models/general_models/search_models/live_tv_search_data_detail_model.dart';
import '../models/general_models/search_models/movies_series_search_data_detail_model.dart';

LoginViewModel loginViewModel = Get.find();

class SearchViewModel extends GetxController{

  TextEditingController? searchTextEditingController = TextEditingController();

  // RxBool searchingData = false.obs;

  var searchedData = <dynamic>[].obs;

  RxString searchDataType = ''.obs;

  FocusNode focusNode = FocusNode();

  void getLiveTvSearchedData(value){

    //searchingData.value=true;

    searchedData.clear();

    for(int i=0 ; i<loginViewModel.liveTvDetailAllData.length ; i++){

      String? liveTvKey = loginViewModel.liveTvDetailAllData.keys.elementAt(i);

      if(liveTvKey!="All" && liveTvKey!="Recently Added"){
        for(int j=0 ; j<loginViewModel.liveTvDetailAllData[liveTvKey]!.length ; j++){

          if(loginViewModel.liveTvDetailAllData[liveTvKey]![j].name.toLowerCase().toString().contains(value.toString().toLowerCase().trim())){
            searchedData.add(
                LiveTvSearchDataDetailModel(
                  index: j,
                  type: "live tv",
                  epgChannelId: loginViewModel.liveTvDetailAllData[liveTvKey]![j].epgChannelId,
                  categoryId: loginViewModel.liveTvDetailAllData[liveTvKey]![j].categoryId,
                  categoryName: loginViewModel.liveTvDetailAllData[liveTvKey]![j].categoryName,
                  streamId: loginViewModel.liveTvDetailAllData[liveTvKey]![j].streamId,
                  name: loginViewModel.liveTvDetailAllData[liveTvKey]![j].name,
                  logo: loginViewModel.liveTvDetailAllData[liveTvKey]![j].logo,
                  m3uPlayUrl: loginViewModel.liveTvDetailAllData[liveTvKey]![j].m3uPlayUrl,
                  httpReferrer: loginViewModel.liveTvDetailAllData[liveTvKey]![j].httpReferrer,
                  httpUserAgent: loginViewModel.liveTvDetailAllData[liveTvKey]![j].httpUserAgent,
                )
            );
          }

        }
      }

    }

    searchedData.sort((a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()));

    //searchingData.value=false;

  }

  void getMoviesSearchedData(value){

    //searchingData.value=true;

    searchedData.clear();

    for(int i=0 ; i<loginViewModel.moviesDetailAllData.length ; i++){

      String? movieKey = loginViewModel.moviesDetailAllData.keys.elementAt(i);

      if(movieKey!="All"  && movieKey!="Recently Added"){
        for(int j=0 ; j<loginViewModel.moviesDetailAllData[movieKey]!.length ; j++){

          if(loginViewModel.moviesDetailAllData[movieKey]![j].name.toLowerCase().toString().contains(value.toString().toLowerCase().trim())){
            searchedData.add(
                MoviesSeriesSearchDataDetailModel(
                  index: j,
                  type: "movies",
                  rating: loginViewModel.moviesDetailAllData[movieKey]![j].rating,
                  categoryId: loginViewModel.moviesDetailAllData[movieKey]![j].categoryId,
                  categoryName: loginViewModel.moviesDetailAllData[movieKey]![j].categoryName,
                  extension: loginViewModel.moviesDetailAllData[movieKey]![j].extension,
                  streamId: loginViewModel.moviesDetailAllData[movieKey]![j].streamId,
                  videoAllDetail: loginViewModel.moviesDetailAllData[movieKey]![j].videoAllDetail,
                  name: loginViewModel.moviesDetailAllData[movieKey]![j].name,
                  logo: loginViewModel.moviesDetailAllData[movieKey]![j].logo,

                )
            );
          }

        }
      }

    }

    searchedData.sort((a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()));

    //searchingData.value=false;

  }

  void getSeriesSearchedData(value){

    //searchingData.value=true;

    searchedData.clear();

    for(int i=0 ; i<loginViewModel.seriesDetailAllData.length ; i++){

      String? seriesKey = loginViewModel.seriesDetailAllData.keys.elementAt(i);

      if(seriesKey!="All" && seriesKey!="Recently Added"){
        for(int j=0 ; j<loginViewModel.seriesDetailAllData[seriesKey]!.length ; j++){

          if(loginViewModel.seriesDetailAllData[seriesKey]![j].name.toLowerCase().toString().contains(value.toString().toLowerCase().trim())){

            if(searchedData.where((val)=> val.name==value.toString().trim()).toList().isEmpty){
              searchedData.add(
                  MoviesSeriesSearchDataDetailModel(
                    index: j,
                    type: "series",
                    rating: loginViewModel.seriesDetailAllData[seriesKey]![j].rating,
                    categoryId: loginViewModel.seriesDetailAllData[seriesKey]![j].categoryId,
                    categoryName: loginViewModel.seriesDetailAllData[seriesKey]![j].categoryName,
                    extension: loginViewModel.seriesDetailAllData[seriesKey]![j].extension,
                    streamId: loginViewModel.seriesDetailAllData[seriesKey]![j].streamId,
                    videoAllDetail: loginViewModel.seriesDetailAllData[seriesKey]![j].videoAllDetail,
                    name: loginViewModel.seriesDetailAllData[seriesKey]![j].name,
                    logo: loginViewModel.seriesDetailAllData[seriesKey]![j].logo,

                  )
              );
            }

          }

        }
      }

    }

    searchedData.sort((a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()));

    //searchingData.value=false;

  }

  TextEditingController? moviesSearchTextEditingController = TextEditingController();

  var moviesSearchedData = <dynamic>[].obs;

  RxString moviesSearchDataType = ''.obs;

  FocusNode moviesFocusNode = FocusNode();

  void getMoviesSearchedDataFromCategory(value , keyValue){

    //searchingData.value=true;

    moviesSearchedData.clear();

    if(loginViewModel.moviesDetailAllData[keyValue]!=null){

      for(int j=0 ; j<loginViewModel.moviesDetailAllData[keyValue]!.length ; j++){

        if(loginViewModel.moviesDetailAllData[keyValue]![j].name.toLowerCase().toString().contains(value.toString().toLowerCase().trim())){

          moviesSearchedData.add(
              MoviesSeriesSearchDataDetailModel(
                index: j,
                type: "movies",
                rating: loginViewModel.moviesDetailAllData[keyValue]![j].rating,
                categoryId: loginViewModel.moviesDetailAllData[keyValue]![j].categoryId,
                categoryName: keyValue,
                extension: loginViewModel.moviesDetailAllData[keyValue]![j].extension,
                streamId: loginViewModel.moviesDetailAllData[keyValue]![j].streamId,
                videoAllDetail: loginViewModel.moviesDetailAllData[keyValue]![j].videoAllDetail,
                name: loginViewModel.moviesDetailAllData[keyValue]![j].name,
                logo: loginViewModel.moviesDetailAllData[keyValue]![j].logo,
              )
          );
        }

      }
    }

    //searchingData.value=false;

  }

  TextEditingController? seriesSearchTextEditingController = TextEditingController();

  var seriesSearchedData = <dynamic>[].obs;

  RxString seriesSearchDataType = ''.obs;

  FocusNode seriesFocusNode = FocusNode();

  void getSeriesSearchedDataFromCategory(value , keyValue){

    //searchingData.value=true;

    seriesSearchedData.clear();

    if(loginViewModel.seriesDetailAllData[keyValue]!=null){

      for(int j=0 ; j<loginViewModel.seriesDetailAllData[keyValue]!.length ; j++){

        if(loginViewModel.seriesDetailAllData[keyValue]![j].name.toLowerCase().toString().contains(value.toString().toLowerCase().trim())){

          seriesSearchedData.add(
              MoviesSeriesSearchDataDetailModel(
                index: j,
                type: "series",
                rating: loginViewModel.seriesDetailAllData[keyValue]![j].rating,
                categoryId: loginViewModel.seriesDetailAllData[keyValue]![j].categoryId,
                categoryName: keyValue,
                extension: loginViewModel.seriesDetailAllData[keyValue]![j].extension,
                streamId: loginViewModel.seriesDetailAllData[keyValue]![j].streamId,
                videoAllDetail: loginViewModel.seriesDetailAllData[keyValue]![j].videoAllDetail,
                name: loginViewModel.seriesDetailAllData[keyValue]![j].name,
                logo: loginViewModel.seriesDetailAllData[keyValue]![j].logo,

              )
          );

        }

      }
    }

    //searchingData.value=false;

  }

}
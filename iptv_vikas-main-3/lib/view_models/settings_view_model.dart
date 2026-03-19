import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:quick_iptv_player/components/toast_custom_widget.dart';
import 'package:quick_iptv_player/models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../models/custom_models/setting_models/settings_model.dart';
import '../src/strings/strings.dart';

Map<String, List<MoviesSeriesDetailDataModel>> sortedMovieAndSeriesDetailData = {};
Map<String, List<LiveTvDetailDataModel>> sortedLiveTvDetailData = {};

sortDataIsolate(argument) {

  var data = argument['data'];
  var type = argument['type'];
  var sortType = argument['sortType'];

  if(type=='movies' || type=='series'){

    sortedMovieAndSeriesDetailData = data;

    if(sortType=='Descending'){
      sortedMovieAndSeriesDetailData.forEach((key, value) {
        var aa = sortedMovieAndSeriesDetailData[key];
        aa!.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        sortedMovieAndSeriesDetailData[key] = aa;

      });
    }
    else if(sortType=='Ascending'){
      sortedMovieAndSeriesDetailData.forEach((key, value) {
        var aa = sortedMovieAndSeriesDetailData[key];
        aa!.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        sortedMovieAndSeriesDetailData[key] = aa;
      });
    }

    final returnedData = {
      'data': sortedMovieAndSeriesDetailData,
    };

    return returnedData;
  }
  else{
    sortedLiveTvDetailData = data;

    if(sortType=='Descending'){
      sortedLiveTvDetailData.forEach((key, value) {
        var aa = sortedLiveTvDetailData[key];
        aa!.sort((a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
        sortedLiveTvDetailData[key] = aa;
      });
    }
    else if(sortType=='Ascending'){
      sortedLiveTvDetailData.forEach((key, value) {
        var aa = sortedLiveTvDetailData[key];
        aa!.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        sortedLiveTvDetailData[key] = aa;
      });
    }

    final returnedData = {
      'data': sortedLiveTvDetailData,
    };

    return returnedData;
  }

}

LoginViewModel loginViewModel = Get.find();

class SettingsViewModel extends GetxController{

  RxString moviesCategoriesSortType = "Default".obs;

  RxString seriesCategoriesSortType = "Default".obs;

  RxString liveTvCategoriesSortType = "Default".obs;

  RxString moviesDataSortType = "Default".obs;

  RxString seriesDataSortType = "Default".obs;

  RxString liveTvDataSortType = "Default".obs;

  RxBool enablePip = true.obs;

  RxString selectedChannelHistoryLimit='10'.obs;

  RxList<String> channelHistoryLimits=["5","10","20",'30','40','50'].obs;

  RxList<String> days=["1","2","3",'4','5','6','7'].obs;

  RxString selectedDay='1'.obs;

  RxString selectedStreamFormat='Default'.obs;

  sortCategoryAccordingTo({type,value}) async {

    if(value=="Default"){
      if(type=="movies"){
        loginViewModel.moviesDetailAllData.value = loginViewModel.oldMoviesDetailAllData;
      }
      else if(type=='series'){
        loginViewModel.seriesDetailAllData.value = loginViewModel.oldSeriesDetailAllData;
      }
      else if(type=='live tv'){
        loginViewModel.liveTvDetailAllData.value = loginViewModel.oldLiveTvDetailAllData;
      }
    }
    else if(value=="Descending (Z-A)"){

      if(type=="movies"){
        var sortDescending = Map.fromEntries(
            loginViewModel.moviesDetailAllData.entries.toList()..sort((e1, e2) => e2.key.toLowerCase().trim().compareTo(e1.key.toLowerCase().trim())));
        loginViewModel.moviesDetailAllData.value = sortDescending;

      }
      else if(type=='series'){
        var sortDescending = Map.fromEntries(
            loginViewModel.seriesDetailAllData.entries.toList()..sort((e1, e2) => e2.key.toLowerCase().trim().compareTo(e1.key.toLowerCase().trim())));
        loginViewModel.seriesDetailAllData.value = sortDescending;
      }
      else if(type=='live tv'){
        var sortDescending = Map.fromEntries(
            loginViewModel.liveTvDetailAllData.entries.toList()..sort((e1, e2) => e2.key.toString().toLowerCase().trim().compareTo(e1.key.toString().toLowerCase().trim())));
        loginViewModel.liveTvDetailAllData.value = sortDescending;
      }
    }
    else if(value=="Ascending (A-Z)"){

      if(type=="movies"){
        var sortAscending = Map.fromEntries(
            loginViewModel.moviesDetailAllData.entries.toList()..sort((e1, e2) => e1.key.toLowerCase().trim().compareTo(e2.key.toLowerCase().trim())));
        loginViewModel.moviesDetailAllData.value = sortAscending;
      }
      else if(type=='series'){
        var sortAscending = Map.fromEntries(
            loginViewModel.seriesDetailAllData.entries.toList()..sort((e1, e2) => e1.key.toLowerCase().trim().compareTo(e2.key.toLowerCase().trim())));
        loginViewModel.seriesDetailAllData.value = sortAscending;
      }
      else if(type=='live tv'){
        var sortAscending = Map.fromEntries(
            loginViewModel.liveTvDetailAllData.entries.toList()..sort((e1, e2) => e1.key.toString().toLowerCase().trim().compareTo(e2.key.toString().toLowerCase().trim())));
        loginViewModel.liveTvDetailAllData.value = sortAscending;
      }
    }

    Get.back();
    showToast(title: AppStrings.listsOrderSettingsUpdatedS,type: "Success");

  }

  sortDataAccordingTo({type,value}) async {

    if(value=="Default"){
      if(type=="movies"){
        loginViewModel.moviesDetailAllDataCopyMap.forEach((key, value) {
          var aa = loginViewModel.moviesDetailAllDataCopyMap[key];
          loginViewModel.moviesDetailAllData[key] = aa!;
        });

        loginViewModel.moviesDetailAllData.forEach((key, value) {
          loginViewModel.moviesDetailAllDataCopyMap[key] = List.from(value); // create a copy of the list
        });
      }
      else if(type=='series'){
        loginViewModel.seriesDetailAllDataCopyMap.forEach((key, value) {
          var aa = loginViewModel.seriesDetailAllDataCopyMap[key];
          loginViewModel.seriesDetailAllData[key] = aa!;
        });

        loginViewModel.seriesDetailAllData.forEach((key, value) {
          loginViewModel.seriesDetailAllDataCopyMap[key] = List.from(value); // create a copy of the list
        });
      }
      else if(type=='live tv'){
        loginViewModel.liveTvDetailAllDataCopyMap.forEach((key, value) {
          var aa = loginViewModel.liveTvDetailAllDataCopyMap[key];
          loginViewModel.liveTvDetailAllData[key] = aa!;
        });

        loginViewModel.liveTvDetailAllData.forEach((key, value) {
          loginViewModel.liveTvDetailAllDataCopyMap[key] = List.from(value); // create a copy of the list
        });
      }
    }
    else if(value=="Descending (Z-A)"){
      if(type=="movies"){
        final data = loginViewModel.oldMoviesDetailAllData;

        var argument = {
          'data':data,
          'type':'movies',
          'sortType':'Descending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.moviesDetailAllData.value = returnedData['data'];


      }
      else if(type=='series'){

        final data = loginViewModel.oldSeriesDetailAllData;

        var argument = {
          'data':data,
          'type':'series',
          'sortType':'Descending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.seriesDetailAllData.value = returnedData['data'];

      }
      else if(type=='live tv'){

        final data = loginViewModel.oldLiveTvDetailAllData;

        var argument = {
          'data':data,
          'type':'live tv',
          'sortType':'Descending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.liveTvDetailAllData.value = returnedData['data'];

      }
    }
    else if(value=="Ascending (A-Z)"){
      if(type=="movies"){

        final data = loginViewModel.oldMoviesDetailAllData;

        var argument = {
          'data':data,
          'type':'movies',
          'sortType':'Ascending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.moviesDetailAllData.value = returnedData['data'];

      }
      else if(type=='series'){

        final data = loginViewModel.oldSeriesDetailAllData;

        var argument = {
          'data':data,
          'type':'series',
          'sortType':'Ascending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.seriesDetailAllData.value = returnedData['data'];

      }
      else if(type=='live tv'){

        final data = loginViewModel.oldLiveTvDetailAllData;

        var argument = {
          'data':data,
          'type':'live tv',
          'sortType':'Ascending'
        };

        final returnedData = await compute(sortDataIsolate, argument);

        loginViewModel.liveTvDetailAllData.value = returnedData['data'];

      }
    }

    Get.back();
    showToast(title: AppStrings.listsOrderSettingsUpdatedS,type: "Success");

  }

  getSettingsData() async {

    var settingsBox = Hive.box<SettingsModel>('settings');


    if(settingsBox.isNotEmpty){

      var index=settingsBox.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

      if(index>=0){
        SettingsModel settingsData = settingsBox.values.toList()[index];
        enablePip.value = settingsData.pictureInPicture;
        selectedChannelHistoryLimit.value = settingsData.channelHistoryLimit;
        selectedDay.value = settingsData.autoUpdateDays;
        selectedStreamFormat.value = settingsData.streamFormat;

      }
      else{
        SettingsModel settingsData = SettingsModel(
          pictureInPicture: enablePip.value,
          channelHistoryLimit: selectedChannelHistoryLimit.value,
          autoUpdateDays: selectedDay.value,
          streamFormat: selectedStreamFormat.value,
        );

        settingsBox.put(loginViewModel.userProfileInformation.value!.name, settingsData);
      }

    }
    else{

      SettingsModel settingsData = SettingsModel(
        pictureInPicture: enablePip.value,
        channelHistoryLimit: selectedChannelHistoryLimit.value,
        autoUpdateDays: selectedDay.value,
        streamFormat: selectedStreamFormat.value,
      );


      settingsBox.put(loginViewModel.userProfileInformation.value!.name, settingsData);

    }


  }

  updateSettings(context) async {

    var box = Hive.box<SettingsModel>('settings');

    var index=box.keys.toList().indexOf(loginViewModel.userProfileInformation.value!.name);

    SettingsModel settingsData = SettingsModel(
      pictureInPicture: enablePip.value,
      channelHistoryLimit: selectedChannelHistoryLimit.value,
      autoUpdateDays: selectedDay.value,
      streamFormat: selectedStreamFormat.value,
    );

    box.putAt(index, settingsData).then((value){
      showToast(title: "Settings Updated",type: 'Success');
    });


  }

}
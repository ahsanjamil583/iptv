import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import 'package:quick_iptv_player/view_models/login_view_model.dart';

import '../models/custom_models/all_detail_data_models/movie_all_detail_data_model.dart';
import '../models/custom_models/all_detail_data_models/series_all_detail_data_model.dart';
import '../models/general_models/tmdb_models/tmdb_detail_model.dart';

LoginViewModel loginViewModel = Get.find();

class DetailViewModel extends GetxController{

  Future<int> movieAllDetailApiCalling({userName, password , url ,action , vod_id , index , key}) async {

    var result = 0;

    if(loginViewModel.moviesDetailAllData[key]![index].videoAllDetail==null){
        final dio = Dio();

        try {
          final response = await dio.get(
            '$url/player_api.php?',
            queryParameters: {
              'username': userName,
              'password': password,
              'action': action,
              'vod_id': vod_id,
            },
          );

          var isValidUrl = await checkValidUrl(loginViewModel.moviesDetailAllData[key]![index].logo);

          var logoUrl;

          if(isValidUrl){
            logoUrl = loginViewModel.moviesDetailAllData[key]![index].logo;
          }
          else{
            logoUrl = '';
          }

          if (response.statusCode == 200) {

            try{

              MovieAllDetailDataModel movieAllDetail = MovieAllDetailDataModel.fromJson(response.data);

              await getMovieCastCrewAndVideoData(tmdbId: movieAllDetail.info!.tmdbId,key: key,index: index,logoUrl: logoUrl,movieAllDetail: movieAllDetail);

              result = 1;
            }
            catch(e){
              result = 2;
            }

          }
          else{
            var newData = MoviesSeriesDetailDataModel(
              categoryName: loginViewModel.moviesDetailAllData[key]![index].categoryName,
              name: loginViewModel.moviesDetailAllData[key]![index].name,
              logo: loginViewModel.moviesDetailAllData[key]![index].logo,
              validLogo: logoUrl,
              m3uPlayUrl: loginViewModel.moviesDetailAllData[key]![index].m3uPlayUrl,
              categoryId: loginViewModel.moviesDetailAllData[key]![index].categoryId,
              extension: loginViewModel.moviesDetailAllData[key]![index].extension,
              streamId: loginViewModel.moviesDetailAllData[key]![index].streamId,
              rating: loginViewModel.moviesDetailAllData[key]![index].rating,
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],

            );

            var movieDetail =  loginViewModel.moviesDetailAllData[key];
            loginViewModel.moviesDetailAllData[key] = [];
            loginViewModel.moviesDetailAllData[key]!.addAll(movieDetail!);
            loginViewModel.moviesDetailAllData[key]![index] = newData;

            result = 1;
          }
        } on DioException catch (e) {
          debugPrint(e.toString());
          result = 2;
        }
      }
    else{}

    return result;

  }

  Future<void> getMovieCastCrewAndVideoData({tmdbId,key,index,logoUrl,movieAllDetail}) async {
    try{

      var movieCast = [];
      var movieCrew = [];
      var movieOverview = '';
      var trailerVideos = [];

      final dio = Dio();

      final response = await dio.get(
        'https://api.themoviedb.org/3/movie/$tmdbId?',
        queryParameters: {
          'api_key': "d85eaf55a655aa4e4ec1862e5ef4d2a6",
          'append_to_response': "credits,videos",
        },
      );

      if (response.statusCode == 200) {

        TmdbDetailModel tmdbDetailModel = TmdbDetailModel.fromJson(response.data);
        movieCast = tmdbDetailModel.credits==null?[]:tmdbDetailModel.credits!.cast!.map((c) => c.toJson()).toList();
        movieCrew = tmdbDetailModel.credits==null?[]:tmdbDetailModel.credits!.crew!.map((c) => c.toJson()).toList();
        movieOverview = tmdbDetailModel.overview!;

        if(tmdbDetailModel.videos==null){
          trailerVideos = [];
        }
        else{
          if(tmdbDetailModel.videos!.results!.isNotEmpty){
            var index = tmdbDetailModel.videos!.results!.indexWhere((element) => element.type=="Trailer");
            trailerVideos = [tmdbDetailModel.videos!.results![index].toJson()];
          }
          else{
            trailerVideos = [];
          }
        }

        var newData = MoviesSeriesDetailDataModel(
          categoryName: loginViewModel.moviesDetailAllData[key]![index].categoryName,
          name: loginViewModel.moviesDetailAllData[key]![index].name,
          logo: loginViewModel.moviesDetailAllData[key]![index].logo,
          validLogo: logoUrl,
          m3uPlayUrl: loginViewModel.moviesDetailAllData[key]![index].m3uPlayUrl,
          categoryId: loginViewModel.moviesDetailAllData[key]![index].categoryId,
          extension: loginViewModel.moviesDetailAllData[key]![index].extension,
          streamId: loginViewModel.moviesDetailAllData[key]![index].streamId,
          rating: loginViewModel.moviesDetailAllData[key]![index].rating,
          videoAllDetail: movieAllDetail,
          cast: movieCast,
          crew: movieCrew,
          overview: movieOverview,
          trailerVideos: trailerVideos,

        );

        var movieDetail =  loginViewModel.moviesDetailAllData[key];
        loginViewModel.moviesDetailAllData[key] = [];
        loginViewModel.moviesDetailAllData[key]!.addAll(movieDetail!);
        loginViewModel.moviesDetailAllData[key]![index] = newData;


      }
      else{

        var newData = MoviesSeriesDetailDataModel(
            categoryName: loginViewModel.moviesDetailAllData[key]![index].categoryName,
            name: loginViewModel.moviesDetailAllData[key]![index].name,
            logo: loginViewModel.moviesDetailAllData[key]![index].logo,
            validLogo: logoUrl,
            m3uPlayUrl: loginViewModel.moviesDetailAllData[key]![index].m3uPlayUrl,
            categoryId: loginViewModel.moviesDetailAllData[key]![index].categoryId,
            extension: loginViewModel.moviesDetailAllData[key]![index].extension,
            streamId: loginViewModel.moviesDetailAllData[key]![index].streamId,
            rating: loginViewModel.moviesDetailAllData[key]![index].rating,
            videoAllDetail: movieAllDetail,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],

        );

        var movieDetail =  loginViewModel.moviesDetailAllData[key];
        loginViewModel.moviesDetailAllData[key] = [];
        loginViewModel.moviesDetailAllData[key]!.addAll(movieDetail!);
        loginViewModel.moviesDetailAllData[key]![index] = newData;


      }
    }
    catch(e){
      var newData = MoviesSeriesDetailDataModel(
          categoryName: loginViewModel.moviesDetailAllData[key]![index].categoryName,
          name: loginViewModel.moviesDetailAllData[key]![index].name,
          logo: loginViewModel.moviesDetailAllData[key]![index].logo,
          validLogo: logoUrl,
          m3uPlayUrl: loginViewModel.moviesDetailAllData[key]![index].m3uPlayUrl,
          categoryId: loginViewModel.moviesDetailAllData[key]![index].categoryId,
          extension: loginViewModel.moviesDetailAllData[key]![index].extension,
          streamId: loginViewModel.moviesDetailAllData[key]![index].streamId,
          rating: loginViewModel.moviesDetailAllData[key]![index].rating,
          videoAllDetail: movieAllDetail,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],

      );

      var movieDetail =  loginViewModel.moviesDetailAllData[key];
      loginViewModel.moviesDetailAllData[key] = [];
      loginViewModel.moviesDetailAllData[key]!.addAll(movieDetail!);
      loginViewModel.moviesDetailAllData[key]![index] = newData;

    }
  }

  Future<bool> checkValidUrl(url) async {
    var dio = Dio();
    try{
      var response = await dio.request(
        '${url}',
        options: Options(
          method: 'GET',
        ),
      );

      if (response.statusCode == 200) {
        return true;
      }
      else {
        return false;
      }
    }
    catch(e){

      return false;
    }
  }

  Future<int> seriesAllDetailApiCalling({userName, password , url ,action , series_id , index , key}) async {

    var result = 0;

    var isValidUrl = await checkValidUrl(loginViewModel.seriesDetailAllData[key]![index].logo);

    var logoUrl;

    if(isValidUrl){
        logoUrl = loginViewModel.seriesDetailAllData[key]![index].logo;
      }
    else{
        logoUrl = '';
      }

    if(loginViewModel.seriesDetailAllData[key]![index].videoAllDetail==null){
        final dio = Dio();

        try {
          final response = await dio.get(
            '$url/player_api.php?',
            queryParameters: {
              'username': userName,
              'password': password,
              'action': action,
              'series_id': series_id,
            },
          );

          if (response.statusCode == 200) {

            try{

              SeriesAllDetailDataModel seriesAllDetail = SeriesAllDetailDataModel.fromJson(response.data);

              await getSeriesCastCrewAndVideoData(tmdbId: seriesAllDetail.info!.tmdbId,key: key,index: index,logoUrl: logoUrl,seriesAllDetail: seriesAllDetail,);

              result = 1;

            }
            catch(e){
              result = 2;
            }


          }
          else{

            var newData = MoviesSeriesDetailDataModel(
                categoryName:  loginViewModel.seriesDetailAllData[key]![index].categoryName,
                name:  loginViewModel.seriesDetailAllData[key]![index].name,
                logo: loginViewModel.seriesDetailAllData[key]![index].logo,
                validLogo: logoUrl,
                m3uPlayUrl: loginViewModel.seriesDetailAllData[key]![index].m3uPlayUrl,
                categoryId:  loginViewModel.seriesDetailAllData[key]![index].categoryId,
                extension:  loginViewModel.seriesDetailAllData[key]![index].extension,
                streamId:  loginViewModel.seriesDetailAllData[key]![index].streamId,
                rating:  loginViewModel.seriesDetailAllData[key]![index].rating,
                videoAllDetail: null,
                cast: [],
                crew: [],
                overview: '',
                trailerVideos: [],

            );

            var seriesDetail =  loginViewModel.seriesDetailAllData[key];
            loginViewModel.seriesDetailAllData[key] = [];
            loginViewModel.seriesDetailAllData[key]!.addAll(seriesDetail!);

            loginViewModel.seriesDetailAllData[key]![index] = newData;

            getAllDetailsOfSeason(key,index);

            result = 2;
          }
        } on DioException catch (e) {
          debugPrint(e.toString());
          result = 2;
        }
      }
    else{

        getAllDetailsOfSeason(key,index);

        result = 1;
      }

    return result;

  }

  Future<void> getSeriesCastCrewAndVideoData({tmdbId,key,index,logoUrl,seriesAllDetail}) async {

    try{

      var movieCast = [];
      var movieCrew = [];
      var movieOverview = '';
      var trailerVideos = [];

      final dio = Dio();

      final response = await dio.get(
        'https://api.themoviedb.org/3/tv/$tmdbId?',
        queryParameters: {
          'api_key': "d85eaf55a655aa4e4ec1862e5ef4d2a6",
          'append_to_response': "credits,videos",
        },
      );

      if (response.statusCode == 200) {

        TmdbDetailModel tmdbDetailModel = TmdbDetailModel.fromJson(response.data);
        movieCast = tmdbDetailModel.credits==null?[]:tmdbDetailModel.credits!.cast!.map((c) => c.toJson()).toList();
        movieCrew = tmdbDetailModel.credits==null?[]:tmdbDetailModel.credits!.crew!.map((c) => c.toJson()).toList();
        movieOverview = tmdbDetailModel.overview!;

        if(tmdbDetailModel.videos==null){
          trailerVideos = [];
        }
        else{
          if(tmdbDetailModel.videos!.results!.isNotEmpty){
            var index = tmdbDetailModel.videos!.results!.indexWhere((element) => element.type=="Trailer");
            trailerVideos = [tmdbDetailModel.videos!.results![index].toJson()];
          }
          else{
            trailerVideos = [];
          }
        }


        var newData = MoviesSeriesDetailDataModel(
          categoryName:  loginViewModel.seriesDetailAllData[key]![index].categoryName,
          name:  loginViewModel.seriesDetailAllData[key]![index].name,
          validLogo: logoUrl,
          m3uPlayUrl: loginViewModel.seriesDetailAllData[key]![index].m3uPlayUrl,
          logo: loginViewModel.seriesDetailAllData[key]![index].logo,
          categoryId:  loginViewModel.seriesDetailAllData[key]![index].categoryId,
          extension:  loginViewModel.seriesDetailAllData[key]![index].extension,
          streamId:  loginViewModel.seriesDetailAllData[key]![index].streamId,
          rating:  loginViewModel.seriesDetailAllData[key]![index].rating,
          videoAllDetail: seriesAllDetail,
          cast: movieCast,
          crew: movieCrew,
          overview: movieOverview,
          trailerVideos: trailerVideos,
        );

        var seriesDetail =  loginViewModel.seriesDetailAllData[key];
        loginViewModel.seriesDetailAllData[key] = [];
        loginViewModel.seriesDetailAllData[key]!.addAll(seriesDetail!);

        loginViewModel.seriesDetailAllData[key]![index] = newData;

        getAllDetailsOfSeason(key,index);

      }
      else{

        var newData = MoviesSeriesDetailDataModel(
          categoryName:  loginViewModel.seriesDetailAllData[key]![index].categoryName,
          name:  loginViewModel.seriesDetailAllData[key]![index].name,
          validLogo: logoUrl,
          m3uPlayUrl: loginViewModel.seriesDetailAllData[key]![index].m3uPlayUrl,
          logo: loginViewModel.seriesDetailAllData[key]![index].logo,
          categoryId:  loginViewModel.seriesDetailAllData[key]![index].categoryId,
          extension:  loginViewModel.seriesDetailAllData[key]![index].extension,
          streamId:  loginViewModel.seriesDetailAllData[key]![index].streamId,
          rating:  loginViewModel.seriesDetailAllData[key]![index].rating,
          videoAllDetail: seriesAllDetail,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],

        );

        var seriesDetail =  loginViewModel.seriesDetailAllData[key];
        loginViewModel.seriesDetailAllData[key] = [];
        loginViewModel.seriesDetailAllData[key]!.addAll(seriesDetail!);

        loginViewModel.seriesDetailAllData[key]![index] = newData;

        getAllDetailsOfSeason(key,index);


      }
    }
    catch(e){

      var newData = MoviesSeriesDetailDataModel(
          categoryName:  loginViewModel.seriesDetailAllData[key]![index].categoryName,
          name:  loginViewModel.seriesDetailAllData[key]![index].name,
          validLogo: logoUrl,
          m3uPlayUrl: loginViewModel.seriesDetailAllData[key]![index].m3uPlayUrl,
          logo: loginViewModel.seriesDetailAllData[key]![index].logo,
          categoryId:  loginViewModel.seriesDetailAllData[key]![index].categoryId,
          extension:  loginViewModel.seriesDetailAllData[key]![index].extension,
          streamId:  loginViewModel.seriesDetailAllData[key]![index].streamId,
          rating:  loginViewModel.seriesDetailAllData[key]![index].rating,
          videoAllDetail: seriesAllDetail,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],

      );

      var seriesDetail =  loginViewModel.seriesDetailAllData[key];
      loginViewModel.seriesDetailAllData[key] = [];
      loginViewModel.seriesDetailAllData[key]!.addAll(seriesDetail!);

      loginViewModel.seriesDetailAllData[key]![index] = newData;

      getAllDetailsOfSeason(key,index);
    }
  }

  void getAllDetailsOfSeason(key, index) async{
    loginViewModel.seasonList.clear();
    for (int i = 0; i < loginViewModel.seriesDetailAllData[key]![index].videoAllDetail.episodes!.keys.length; i++) {
      loginViewModel.seasonList[i] = loginViewModel.seriesDetailAllData[key]![index].videoAllDetail.episodes!.keys.toList()[i].toString() ;
    }
    loginViewModel.selectedSeasonIndex.value = 0;
  }
}
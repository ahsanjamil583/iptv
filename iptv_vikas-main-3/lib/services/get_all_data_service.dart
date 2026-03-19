import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:quick_iptv_player/app_constant.dart';
import 'package:xml2json/xml2json.dart';

import '../models/custom_models/detail_data_models/live_tv_detail_data_model.dart';
import '../models/custom_models/detail_data_models/movies_series_detail_data_model.dart';
import '../view_models/login_view_model.dart';

class GetAllDataService extends GetxService {
  Map<String, List<MoviesSeriesDetailDataModel>> movieDetailData = {};

  List<MoviesSeriesDetailDataModel> latestMovieData = [];

  Map<String, List<MoviesSeriesDetailDataModel>> seriesDetailData = {};

  List<MoviesSeriesDetailDataModel> latestSeriesData = [];

  Map<String, List<LiveTvDetailDataModel>> liveTvDetailData = {};

  Map<String, dynamic>? jsonResult;

  Map<String, dynamic> channelProgramMap = {};

  Map<String, dynamic> channelProgramMapFinal = {};

  void debugMoviesAPI() async {
  print('\n🌐 ===== DEBUG: MOVIES API CALL =====');
  
  try {
    // ✅ FIXED: LoginViewModel ko find karo with error handling
    LoginViewModel? loginViewModel;
    try {
      loginViewModel = Get.find<LoginViewModel>();
    } catch (e) {
      print('❌ LoginViewModel not found! Make sure it\'s registered.');
      return;
    }
    
    // ✅ FIXED: Null safety ke saath values lo
     final loginVM = Get.find<LoginViewModel>(); 
    final userName = loginViewModel.userProfileInformation.value?.userName ?? '';
    final password = loginViewModel.userProfileInformation.value?.password ?? '';
    // final baseURL = AppConstant.baseURL;  // ✅ Ab ye kaam karega
      final baseURL = loginViewModel.userProfileInformation.value?.url ?? '';
    
    if (userName.isEmpty || password.isEmpty) {
      print('❌ UserName or password is empty! Please login first.');
      return;
    }
    
    print('🌐 Base URL: $baseURL');
    print('👤 UserName: $userName');
    print('🔑 Password: ${password.substring(0, password.length > 3 ? 3 : password.length)}***');
    
    // Different endpoints try karo
    final endpoints = [
      '$baseURL/player_api.php?action=get_vod_categories',
      '$baseURL/player_api.php?action=get_vod_streams', 
      '$baseURL/get.php?username=$userName&password=$password&type=m2_vod&output=json',
      '$baseURL/get_series_categories',
      '$baseURL/get_vod_categories',
    ];
    
    for (var endpoint in endpoints) {
      print('\n🔄 Trying: $endpoint');
      
      final dio = Dio();
      final response = await dio.get(
        endpoint,
        queryParameters: {
          'userName': userName,
          'password': password,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );
      
      print('📥 Status: ${response.statusCode}');
      print('📦 Size: ${response.data.toString().length} bytes');
      
      if (response.data.toString().length > 0) {
        String responseData = response.data.toString();
        
        // Pehle 500 chars preview
        if (responseData.length > 500) {
          print('📄 Preview (first 500 chars):');
          print(responseData.substring(0, 500));
        } else {
          print('📄 Full Response:');
          print(responseData);
        }
        
        // Check if it's HTML
        if (responseData.contains('<!DOCTYPE html>') || responseData.contains('<html>')) {
          print('❌ Server returned HTML instead of JSON!');
          final titleMatch = RegExp(r'<title>(.*?)</title>').firstMatch(responseData);
          if (titleMatch != null) {
            print('📄 Error Page Title: ${titleMatch.group(1)}');
          }
        } 
        // Check if it's JSON
        else if (responseData.trim().startsWith('{') || responseData.trim().startsWith('[')) {
          try {
            final jsonData = jsonDecode(responseData);
            print('✅ Valid JSON detected!');
            print('📊 Data type: ${jsonData.runtimeType}');
            if (jsonData is List) {
              print('📊 Items count: ${jsonData.length}');
              if (jsonData.isNotEmpty) {
                print('📄 First item sample:');
                print(jsonData[0]);
              }
            } else if (jsonData is Map) {
              print('📊 Map keys: ${jsonData.keys}');
            }
            break; // Working endpoint mil gaya
          } catch (e) {
            print('❌ JSON Parse Error: $e');
          }
        } else {
          print('❌ Unknown response format');
        }
      }
    }
    
  } catch (e) {
    print('❌ API Error: $e');
    if (e is DioException) {
      print('📤 Request: ${e.requestOptions.path}');
      print('📥 Response Status: ${e.response?.statusCode}');
      if (e.response?.data != null) {
        print('📄 Response Data: ${e.response?.data}');
      }
    }
  }
  
  print('🌐 ===== DEBUG ENDED =====\n');
}

  getMoviesLatestDataIsolate(argument) async {

    print('\n🎬 ===== getMoviesDataIsolate STARTED =====');
  
  var movieCategories = argument['movieCategories'];
  var movieData = argument['movieData'];
  
  print('📺 Categories count: ${movieCategories?.length ?? 0}');
  print('🎥 Raw movieData length: ${movieData?.length ?? 0}');
  
  // ✅ AGAR MOVIE DATA EMPTY HAI TO CHECK KARO
  if (movieData == null || movieData.isEmpty) {
    print('⚠️ movieData is empty or null!');
    
    // Yahan API call kar ke check karo
    try {
      final loginVM = Get.find<LoginViewModel>();
      final userName = loginVM.userProfileInformation.value?.userName ?? '';
      final password = loginVM.userProfileInformation.value?.password ?? '';
      final baseURL = loginVM.userProfileInformation.value?.url ?? '';
      
      print('📡 Making direct API call...');
      final dio = Dio();
      final response = await dio.get(
        '$baseURL/player_api.php',
        queryParameters: {
          'username': userName,
          'password': password,
          'action': 'get_vod_streams',
        },
      );
      
      String responseData = response.data.toString();
      print('📦 Response size: ${responseData.length} bytes');
      
      // ✅ TRY TO CLEAN JSON
      if (responseData.contains('}]}')) {
        // Agar multiple JSON objects hain to pehla lo
        int lastIndex = responseData.lastIndexOf('}]}');
        if (lastIndex > 0) {
          responseData = responseData.substring(0, lastIndex + 3);
          print('✅ Cleaned JSON length: ${responseData.length}');
        }
      }
      
      // Remove any null characters
      responseData = responseData.replaceAll(RegExp(r'\x00'), '');
      
      try {
        final cleanedData = jsonDecode(responseData);
        print('✅ JSON parsed successfully after cleaning!');
        print('📊 Cleaned data length: ${cleanedData.length}');
        movieData = cleanedData;
      } catch (e) {
        print('❌ Still failed to parse: $e');
      }
      
    } catch (e) {
      print('❌ Direct API call failed: $e');
    }
  }
  
  // Agar movieData abhi bhi empty hai to empty result return karo
  if (movieData == null || movieData.isEmpty) {
    print('❌ No movie data available');
    return {'movieDetailData': {}};
  }


    // var movieCategories = argument['movieCategories'];

    // var movieData = argument['movieData'];

    for (int i = 0; i < (movieData.length > 30 ? 30 : movieData.length); i++) {
      var index = movieCategories.indexWhere((element) =>
          element['category_id'] == movieData[i]['category_id'].toString());

      if (index >= 0) {
        var cName = movieCategories[index]['category_name'];

        if (movieDetailData.containsKey("Recently Added")) {
          List<MoviesSeriesDetailDataModel>? oldData =
              movieDetailData["Recently Added"];

          oldData!.add(MoviesSeriesDetailDataModel(
            categoryName: cName,
            name: movieData[i]['name'].toString(),
            validLogo: "",
            m3uPlayUrl: "",
            logo: movieData[i]['stream_icon'].toString(),
            categoryId: movieData[i]['category_id'].toString(),
            extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
            streamId: movieData[i]['stream_id'].toString(),
            rating: movieData[i]['rating'].toString(),
            videoAllDetail: null,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],
          ));

          movieDetailData["Recently Added"] = oldData;
        } else {
          movieDetailData["Recently Added"] = [
            MoviesSeriesDetailDataModel(
              categoryName: cName,
              name: movieData[i]['name'].toString(),
              validLogo: "",
              m3uPlayUrl: "",
              logo: movieData[i]['stream_icon'].toString(),
              categoryId: movieData[i]['category_id'].toString(),
              extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
              streamId: movieData[i]['stream_id'].toString(),
              rating: movieData[i]['rating'].toString(),
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],
            )
          ];
        }

        latestMovieData.add(MoviesSeriesDetailDataModel(
          categoryName: cName,
          name: movieData[i]['name'].toString(),
          validLogo: "",
          m3uPlayUrl: "",
          logo: movieData[i]['stream_icon'].toString(),
          categoryId: movieData[i]['category_id'].toString(),
          extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
          streamId: movieData[i]['stream_id'].toString(),
          rating: movieData[i]['rating'].toString(),
          videoAllDetail: null,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],
        ));
      }
    }

    final data = {
      'latestMovieData': latestMovieData,
    };

    return data;
  }

  getMoviesDataIsolate(argument) async {
  // ✅ PEHLE VARIABLES DEFINE KARO
 var movieCategories = argument['movieCategories'] ?? [];
  var movieData = argument['movieData'] ?? [];
  var userName = argument['userName'] ?? '';
  var password = argument['password'] ?? '';
  var baseURL = argument['baseURL'] ?? '';

  print('\n🌐 ===== DEBUG: getMoviesDataIsolate STARTED =====');
  print('📦 Argument keys: ${argument.keys}');
  print('📺 Movie Categories count: ${movieCategories?.length ?? 0}');
  print('🎥 Movie Data count: ${movieData?.length ?? 0}');
  print('👤 UserName: $userName');
  print('🔑 Password: ${password.substring(0, password.length > 3 ? 3 : password.length)}***');

  if (movieData.isEmpty) {
    print('⚠️ Movie data is empty - returning empty result');
    return {'movieDetailData': {}};
  }

  // ✅ API CALL DEBUG
  try {
    final dio = Dio(); // Create Dio instance
    print('📡 URL: $baseURL/player_api.php?username=$userName&password=$password&action=get_vod_categories');
    
    final response = await dio.get(
      '$baseURL/player_api.php',
      queryParameters: {
        'userName': userName,
        'password': password,
        'action': 'get_vod_categories',  // Movies categories ke liye
      },
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    
    print('📥 Status Code: ${response.statusCode}');
    print('📦 Response Size: ${response.data.toString().length} bytes');
    
    if (response.data.toString().length > 0) {
      String responseData = response.data.toString();
      if (responseData.length > 1000) {
        print('📄 Response Preview (first 1000 chars):');
        print(responseData.substring(0, 1000));
      } else {
        print('📄 Full Response:');
        print(responseData);
      }
      
      // Check if valid JSON
      try {
        final jsonData = jsonDecode(responseData);
        print('✅ JSON is valid');
        print('📊 Data type: ${jsonData.runtimeType}');
        if (jsonData is List) {
          print('📊 Items count: ${jsonData.length}');
        }
      } catch (e) {
        print('❌ JSON Error: $e');
      }
    }
    
  } catch (e) {
    print('❌ API Error: $e');
    if (e is DioException) {
      print('📤 Request: ${e.requestOptions.path}');
      print('📥 Response Status: ${e.response?.statusCode}');
      print('📄 Response Data: ${e.response?.data}');
    }
  }
  
  print('🌐 ===== DEBUG ENDED =====\n');

  // ✅ REST OF YOUR EXISTING CODE
  for (int i = 0; i < movieData.length; i++) {
    var index = movieCategories.indexWhere((element) =>
        element['category_id'] == movieData[i]['category_id'].toString());

    if (index >= 0) {
      var categoryName = movieCategories[index]['category_name'];

      if (movieDetailData.containsKey("All")) {
        List<MoviesSeriesDetailDataModel>? oldData = movieDetailData["All"];

        oldData!.add(MoviesSeriesDetailDataModel(
          categoryName: categoryName,
          name: movieData[i]['name'].toString(),
          validLogo: "",
          m3uPlayUrl: "",
          logo: movieData[i]['stream_icon'].toString(),
          categoryId: movieData[i]['category_id'].toString(),
          extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
          streamId: movieData[i]['stream_id'].toString(),
          rating: movieData[i]['rating'].toString(),
          videoAllDetail: null,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],
        ));

        movieDetailData["All"] = oldData;
      } else {
        movieDetailData["All"] = [
          MoviesSeriesDetailDataModel(
            categoryName: categoryName,
            validLogo: "",
            m3uPlayUrl: "",
            name: movieData[i]['name'].toString(),
            logo: movieData[i]['stream_icon'].toString(),
            categoryId: movieData[i]['category_id'].toString(),
            extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
            streamId: movieData[i]['stream_id'].toString(),
            rating: movieData[i]['rating'].toString(),
            videoAllDetail: null,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],
          )
        ];
      }
    }
  }

  for (int categoryIndex = 0;
      categoryIndex < movieCategories.length;
      categoryIndex++) {
    var categoryId = movieCategories[categoryIndex]['category_id'];
    var categoryName = movieCategories[categoryIndex]['category_name'];

    for (int i = 0; i < movieData.length; i++) {
      if (movieData[i]['category_id'] == categoryId) {
        if (movieDetailData.containsKey(categoryName)) {
          List<MoviesSeriesDetailDataModel>? oldData =
              movieDetailData[categoryName];

          oldData!.add(MoviesSeriesDetailDataModel(
            categoryName: categoryName,
            validLogo: "",
            m3uPlayUrl: "",
            name: movieData[i]['name'].toString(),
            logo: movieData[i]['stream_icon'].toString(),
            categoryId: movieData[i]['category_id'].toString(),
            extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
            streamId: movieData[i]['stream_id'].toString(),
            rating: movieData[i]['rating'].toString(),
            videoAllDetail: null,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],
          ));

          movieDetailData[categoryName] = oldData;
        } else {
          movieDetailData[categoryName] = [
            MoviesSeriesDetailDataModel(
              categoryName: categoryName,
              validLogo: "",
              m3uPlayUrl: "",
              name: movieData[i]['name'].toString(),
              logo: movieData[i]['stream_icon'].toString(),
              categoryId: movieData[i]['category_id'].toString(),
              extension: movieData[i]['container_extension'] != null ? movieData[i]['container_extension'].toString() : "mp4",
              streamId: movieData[i]['stream_id'].toString(),
              rating: movieData[i]['rating'].toString(),
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],
            )
          ];
        }
      }
    }
  }

  final data = {
    'movieDetailData': movieDetailData,
  };

  return data;
}

  getSeriesLatestDataIsolate(argument) async {
    var seriesCategories = argument['seriesCategories'];

    var seriesData = argument['seriesData'];

    for (int seriesIndex = 0;
        seriesIndex < (seriesData.length > 30 ? 30 : seriesData.length);
        seriesIndex++) {
      var index = seriesCategories.indexWhere((element) =>
          element['category_id'] ==
          seriesData[seriesIndex]['category_id'].toString());

      if (index >= 0) {
        var cName = seriesCategories[index]['category_name'];

        if (seriesDetailData.containsKey("Recently Added")) {
          List<MoviesSeriesDetailDataModel>? oldData =
              seriesDetailData["Recently Added"];

          oldData!.add(MoviesSeriesDetailDataModel(
            categoryName: cName,
            validLogo: "",
            m3uPlayUrl: "",
            name: seriesData[seriesIndex]['name'].toString(),
            logo: seriesData[seriesIndex]['cover'].toString(),
            categoryId: seriesData[seriesIndex]['category_id'].toString(),
            extension:
                seriesData[seriesIndex]['container_extension'].toString(),
            streamId: seriesData[seriesIndex]['series_id'].toString(),
            rating: seriesData[seriesIndex]['rating'].toString(),
            videoAllDetail: null,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],
          ));

          seriesDetailData["Recently Added"] = oldData;
        } else {
          seriesDetailData["Recently Added"] = [
            MoviesSeriesDetailDataModel(
              categoryName: cName,
              validLogo: "",
              m3uPlayUrl: "",
              name: seriesData[seriesIndex]['name'].toString(),
              logo: seriesData[seriesIndex]['cover'].toString(),
              categoryId: seriesData[seriesIndex]['category_id'].toString(),
              extension:
                  seriesData[seriesIndex]['container_extension'].toString(),
              streamId: seriesData[seriesIndex]['series_id'].toString(),
              rating: seriesData[seriesIndex]['rating'].toString(),
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],
            )
          ];
        }

        latestSeriesData.add(MoviesSeriesDetailDataModel(
          categoryName: cName,
          validLogo: "",
          m3uPlayUrl: "",
          name: seriesData[seriesIndex]['name'].toString(),
          logo: seriesData[seriesIndex]['cover'].toString(),
          categoryId: seriesData[seriesIndex]['category_id'].toString(),
          extension: seriesData[seriesIndex]['container_extension'] != null ? seriesData[seriesIndex]['container_extension'].toString() : "mp4",
          streamId: seriesData[seriesIndex]['series_id'].toString(),
          rating: seriesData[seriesIndex]['rating'].toString(),
          videoAllDetail: null,
          cast: [],
          crew: [],
          overview: '',
          trailerVideos: [],
        ));
      }
    }

    final data = {
      'latestSeriesData': latestSeriesData,
    };

    return data;
  }

  getSeriesDataIsolate(argument) async {

    // ✅ ADD THIS DEBUG CODE
  print('\n📺 ===== DEBUG: getSeriesDataIsolate STARTED =====');
  print('📦 Argument keys: ${argument.keys}');
  
  if (argument.containsKey('seriesCategories')) {
    print('📺 Series Categories count: ${argument['seriesCategories'].length}');
    if (argument['seriesCategories'].isNotEmpty) {
      print('📄 First category sample:');
      print(argument['seriesCategories'][0]);
    }
  }
  
  if (argument.containsKey('seriesData')) {
    print('📼 Series Data count: ${argument['seriesData'].length}');
    if (argument['seriesData'].isNotEmpty) {
      print('📄 First series sample:');
      final sample = argument['seriesData'][0];
      print('   - series_id: ${sample['series_id']}');
      print('   - name: ${sample['name']}');
      print('   - category_id: ${sample['category_id']}');
      print('   - cover: ${sample['cover']}');
    }
  }
  print('📺 ===== DEBUG: getSeriesDataIsolate ENDED =====\n');

    var seriesCategories = argument['seriesCategories'];

    var seriesData = argument['seriesData'];

    for (int seriesIndex = 0; seriesIndex < seriesData.length; seriesIndex++) {
      var index = seriesCategories.indexWhere((element) =>
          element['category_id'] ==
          seriesData[seriesIndex]['category_id'].toString());

      if (index >= 0) {
        var categoryName = seriesCategories[index]['category_name'];

        if (seriesDetailData.containsKey("All")) {
          List<MoviesSeriesDetailDataModel>? oldData = seriesDetailData["All"];

          oldData!.add(MoviesSeriesDetailDataModel(
            validLogo: "",
            m3uPlayUrl: "",
            categoryName: categoryName,
            name: seriesData[seriesIndex]['name'].toString(),
            logo: seriesData[seriesIndex]['cover'].toString(),
            categoryId: seriesData[seriesIndex]['category_id'].toString(),
            extension:
                seriesData[seriesIndex]['container_extension'].toString(),
            streamId: seriesData[seriesIndex]['series_id'].toString(),
            rating: seriesData[seriesIndex]['rating'].toString(),
            videoAllDetail: null,
            cast: [],
            crew: [],
            overview: '',
            trailerVideos: [],
          ));

          seriesDetailData["All"] = oldData;
        } else {
          seriesDetailData["All"] = [
            MoviesSeriesDetailDataModel(
              validLogo: "",
              m3uPlayUrl: "",
              categoryName: categoryName,
              name: seriesData[seriesIndex]['name'].toString(),
              logo: seriesData[seriesIndex]['cover'].toString(),
              categoryId: seriesData[seriesIndex]['category_id'].toString(),
              extension:
                  seriesData[seriesIndex]['container_extension'].toString(),
              streamId: seriesData[seriesIndex]['series_id'].toString(),
              rating: seriesData[seriesIndex]['rating'].toString(),
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],
            )
          ];
        }
      }
    }

    for (int categoryIndex = 0;
        categoryIndex < seriesCategories.length;
        categoryIndex++) {
      var categoryId = seriesCategories[categoryIndex]['category_id'];

      var categoryName = seriesCategories[categoryIndex]['category_name'];

      for (int seriesIndex = 0;
          seriesIndex < seriesData.length;
          seriesIndex++) {
        if (seriesData[seriesIndex]['category_id'] == categoryId) {
          if (seriesDetailData.containsKey(categoryName)) {
            List<MoviesSeriesDetailDataModel>? oldData =
                seriesDetailData[categoryName];

            oldData!.add(MoviesSeriesDetailDataModel(
              validLogo: "",
              m3uPlayUrl: "",
              categoryName: categoryName,
              name: seriesData[seriesIndex]['name'].toString(),
              logo: seriesData[seriesIndex]['cover'].toString(),
              categoryId: seriesData[seriesIndex]['category_id'].toString(),
              extension:
                  seriesData[seriesIndex]['container_extension'].toString(),
              streamId: seriesData[seriesIndex]['series_id'].toString(),
              rating: seriesData[seriesIndex]['rating'].toString(),
              videoAllDetail: null,
              cast: [],
              crew: [],
              overview: '',
              trailerVideos: [],
            ));

            seriesDetailData[categoryName] = oldData;
          } else {
            seriesDetailData[categoryName] = [
              MoviesSeriesDetailDataModel(
                validLogo: "",
                m3uPlayUrl: "",
                categoryName: categoryName,
                name: seriesData[seriesIndex]['name'].toString(),
                logo: seriesData[seriesIndex]['cover'].toString(),
                categoryId: seriesData[seriesIndex]['category_id'].toString(),
                extension:
                    seriesData[seriesIndex]['container_extension'].toString(),
                streamId: seriesData[seriesIndex]['series_id'].toString(),
                rating: seriesData[seriesIndex]['rating'].toString(),
                videoAllDetail: null,
                cast: [],
                crew: [],
                overview: '',
                trailerVideos: [],
              )
            ];
          }
        }
      }
    }

    final data = {
      'seriesDetailData': seriesDetailData,
    };

    return data;
  }

  getLiveTvDataIsolate(argument) async {
    var liveTvCategories = argument['liveTvCategories'];

    var liveTvData = argument['liveTvData'];


    // ✅ ADD THIS DEBUG CODE
  print('\n🔴 ===== DEBUG: getLiveTvDataIsolate STARTED =====');
  print('📦 Argument keys: ${argument.keys}');
  
  if (argument.containsKey('liveTvCategories')) {
    print('📺 Live TV Categories count: ${argument['liveTvCategories'].length}');
    if (argument['liveTvCategories'].isNotEmpty) {
      print('📄 First category sample:');
      print(argument['liveTvCategories'][0]);
    }
  }
  
  if (argument.containsKey('liveTvData')) {
    print('📡 Live TV Data count: ${argument['liveTvData'].length}');
    if (argument['liveTvData'].isNotEmpty) {
      print('📄 First channel sample:');
      print(argument['liveTvData'][0]);
      
      // Check for required fields
      final sample = argument['liveTvData'][0];
      print('   - stream_id: ${sample['stream_id']}');
      print('   - name: ${sample['name']}');
      print('   - category_id: ${sample['category_id']}');
      print('   - stream_icon: ${sample['stream_icon']}');
    }
  }
  print('🔴 ===== DEBUG: getLiveTvDataIsolate ENDED =====\n');
  
  
    for (int liveTvIndex = 0; liveTvIndex < liveTvData.length; liveTvIndex++) {
      var index = liveTvCategories.indexWhere((element) {
        return element['category_id'].trim().toString() ==
            liveTvData[liveTvIndex]['category_id'].trim().toString();
      });

      if (index >= 0) {
        var categoryName = liveTvCategories[index]['category_name'];

        if (liveTvDetailData.containsKey("All")) {
          List<LiveTvDetailDataModel>? oldData = liveTvDetailData["All"];

          oldData!.add(LiveTvDetailDataModel(
              categoryName: categoryName,
              name: liveTvData[liveTvIndex]['name'].toString(),
              logo: liveTvData[liveTvIndex]['stream_icon'].toString(),
              categoryId: liveTvData[liveTvIndex]['category_id'].toString(),
              streamId: liveTvData[liveTvIndex]['stream_id'].toString(),
              epgChannelId:
                  liveTvData[liveTvIndex]['epg_channel_id'].toString(),
              channelNumber: liveTvData[liveTvIndex]['num'].toString(),
              validLogo: liveTvData[liveTvIndex]['stream_icon'].toString(),
              logoValidated: true,
              epgListing: [],
              m3uPlayUrl: "",
            httpReferrer: "",
            httpUserAgent: "",));

          liveTvDetailData["All"] = oldData;
        } else {
          liveTvDetailData["All"] = [
            LiveTvDetailDataModel(
                validLogo: "",
                logoValidated: false,
                categoryName: categoryName,
                name: liveTvData[liveTvIndex]['name'].toString(),
                logo: liveTvData[liveTvIndex]['stream_icon'].toString(),
                categoryId: liveTvData[liveTvIndex]['category_id'].toString(),
                streamId: liveTvData[liveTvIndex]['stream_id'].toString(),
                epgChannelId:
                    liveTvData[liveTvIndex]['epg_channel_id'].toString(),
                channelNumber: liveTvData[liveTvIndex]['num'].toString(),
                epgListing: [],
                m3uPlayUrl: "",
              httpReferrer: "",
              httpUserAgent: "",)
          ];
        }
      }
    }

    for (int categoryIndex = 0;
        categoryIndex < liveTvCategories.length;
        categoryIndex++) {
      var categoryId = liveTvCategories[categoryIndex]['category_id'];
      var categoryName = liveTvCategories[categoryIndex]['category_name'];

      for (var element in liveTvData) {
        if (element['category_id'] == categoryId) {
          if (liveTvDetailData.containsKey(categoryName)) {
            List<LiveTvDetailDataModel>? oldData =
                liveTvDetailData[categoryName];

            oldData!.add(LiveTvDetailDataModel(
                validLogo: "",
                logoValidated: false,
                categoryName: categoryName,
                name: element['name'].toString(),
                logo: element['stream_icon'].toString(),
                categoryId: element['category_id'].toString(),
                streamId: element['stream_id'].toString(),
                epgChannelId: element['epg_channel_id'].toString(),
                channelNumber: element['num'].toString(),
                epgListing: [],
                m3uPlayUrl: "",
              httpReferrer: "",
              httpUserAgent: "",));

            liveTvDetailData[categoryName] = oldData;
          } else {
            liveTvDetailData[categoryName] = [
              LiveTvDetailDataModel(
                  validLogo: "",
                  logoValidated: false,
                  categoryName: categoryName,
                  name: element['name'].toString(),
                  logo: element['stream_icon'].toString(),
                  categoryId: element['category_id'].toString(),
                  streamId: element['stream_id'].toString(),
                  epgChannelId: element['epg_channel_id'].toString(),
                  channelNumber: element['num'].toString(),
                  epgListing: [],
                  m3uPlayUrl: "",
                httpReferrer: "",
                httpUserAgent: "",)
            ];
          }
        }
      }
    }

    final data = {
      'liveTvDetailData': liveTvDetailData,
    };

    return data;
  }

  getEpgDataIsolate(argument) async {

    // ✅ ADD THIS DEBUG CODE
  print('\n📋 ===== DEBUG: getEpgDataIsolate STARTED =====');
  print('📦 Argument keys: ${argument.keys}');
  
  if (argument.containsKey('epgResponse')) {
    final epgResponse = argument['epgResponse'];
    print('📄 EPG Response length: ${epgResponse?.length ?? 0} characters');
    
    if (epgResponse != null && epgResponse.isNotEmpty) {
      // Show first 500 chars
      print('📄 EPG Preview (first 500 chars):');
      print(epgResponse.substring(0, epgResponse.length > 500 ? 500 : epgResponse.length));
      
      // Check if it's valid XML
      if (epgResponse.trim().startsWith('<?xml') || epgResponse.trim().startsWith('<tv>')) {
        print('✅ EPG looks like valid XML');
      } else {
        print('❌ EPG does NOT start with XML header!');
        print('📄 First 50 chars: "${epgResponse.substring(0, 50)}"');
      }
    } else {
      print('❌ EPG Response is empty or null');
    }
  }
  print('📋 ===== DEBUG: getEpgDataIsolate ENDED =====\n');
  
  
  
  
    channelProgramMap = {};

    channelProgramMapFinal = {};

    jsonResult = {};

    var epgResponse = argument['epgResponse'];

    final myTransformer = Xml2Json();

    try {
      myTransformer.parse(epgResponse);

      var jsonString = myTransformer.toBadgerfish();

      jsonResult = await json.decode(jsonString);

      channelProgramMapFinal = _organizeProgramsByChannel(jsonResult);
    } catch (e) {
      debugPrint('Error parsing XML: $e');
    }

    final data = {
      'epgData': channelProgramMapFinal,
    };

    return data;
  }

  getAllDataFromResponse(response) {

 // ✅ ADD THIS DEBUG CODE
  print('\n🚀 ===== DEBUG: getAllDataFromResponse STARTED =====');
  print('📦 Response type: ${response.runtimeType}');
  
  if (response is String) {
    print('📦 Response length: ${response.length} characters');
    print('📄 Preview (first 500 chars):');
    print(response.substring(0, response.length > 500 ? 500 : response.length));
  } else {
    print('📦 Response: $response');
  }
  
  print('🚀 ===== DEBUG: getAllDataFromResponse CALLING parseM3UPlaylist =====\n');
  
  String jsonPlaylist = parseM3UPlaylist(response);
  
  print('\n📊 ===== DEBUG: After parseM3UPlaylist =====');
  print('📦 JSON Playlist length: ${jsonPlaylist.length}');
  print('📄 Preview: ${jsonPlaylist.substring(0, jsonPlaylist.length > 500 ? 500 : jsonPlaylist.length)}');
  
  try {
    List<dynamic> channelList = jsonDecode(jsonPlaylist);
    print('✅ JSON decoded successfully');
    print('📊 Channels found: ${channelList.length}');
    
    if (channelList.isNotEmpty) {
      print('📄 First channel sample:');
      print(channelList[0]);
    }
  } catch (e) {
    print('❌ JSON decode error: $e');
  }
  
  print('🚀 ===== DEBUG: getAllDataFromResponse ENDED =====\n');

    // String jsonPlaylist = parseM3UPlaylist(response);

    List<dynamic> channelList = jsonDecode(jsonPlaylist);

    for (var channel in channelList) {
      if (liveTvDetailData.containsKey('All')) {
        List<LiveTvDetailDataModel>? oldData = liveTvDetailData['All'];

        oldData!.add(LiveTvDetailDataModel(
          validLogo: "",
          logoValidated: false,
          categoryName: channel["groupTitle"].toString().split('"')[0],
          name: channel["name"].toString(),
          logo: channel["logo"],
          categoryId: "",
          streamId: "",
          epgChannelId: channel["epgChannelId"] ?? "",
          channelNumber: "",
          epgListing: [],
          m3uPlayUrl: channel["url"],
          httpReferrer: channel["httpReferrer"],
          httpUserAgent: channel["httpUserAgent"],
        ));

        liveTvDetailData['All'] = oldData;
      } else {
        liveTvDetailData['All'] = [
          LiveTvDetailDataModel(
            validLogo: "",
            logoValidated: false,
            categoryName: channel["groupTitle"].toString().split('"')[0],
            name: channel["name"].toString(),
            logo: channel["logo"],
            categoryId: "",
            streamId: "",
            epgChannelId: channel["epgChannelId"] ?? "",
            channelNumber: "",
            epgListing: [],
            m3uPlayUrl: channel["url"],
            httpReferrer: channel["httpReferrer"],
            httpUserAgent: channel["httpUserAgent"],
          )
        ];
      }
    }

    for (var channel in channelList) {
      if (liveTvDetailData
          .containsKey(channel["groupTitle"].toString().split('"')[0])) {
        List<LiveTvDetailDataModel>? oldData =
            liveTvDetailData[channel["groupTitle"].toString().split('"')[0]];

        oldData!.add(LiveTvDetailDataModel(
          validLogo: "",
          logoValidated: false,
          categoryName: channel["groupTitle"].toString().split('"')[0],
          name: channel["name"].toString(),
          logo: channel["logo"],
          categoryId: "",
          streamId: "",
          epgChannelId: channel["epgChannelId"] ?? "",
          channelNumber: "",
          epgListing: [],
          m3uPlayUrl: channel["url"],
          httpReferrer: channel["httpReferrer"],
          httpUserAgent: channel["httpUserAgent"],
        ));

        liveTvDetailData[channel["groupTitle"].toString().split('"')[0]] =
            oldData;
      } else {
        liveTvDetailData[channel["groupTitle"].toString().split('"')[0]] = [
          LiveTvDetailDataModel(
            validLogo: "",
            logoValidated: false,
            categoryName: channel["groupTitle"].toString().split('"')[0],
            name: channel["name"].toString(),
            logo: channel["logo"],
            categoryId: "",
            streamId: "",
            epgChannelId: channel["epgChannelId"] ?? "",
            channelNumber: "",
            epgListing: [],
            m3uPlayUrl: channel["url"],
            httpReferrer: channel["httpReferrer"],
            httpUserAgent: channel["httpUserAgent"],
          )
        ];
      }
    }

    final data = {
      'moviesList': movieDetailData,
      'seriesList': seriesDetailData,
      'liveTvList': liveTvDetailData,
    };

    return data;
  }

  String parseM3UPlaylist(String playlist) {

// ✅ ADD THIS DEBUG CODE
  print('\n📄 ===== DEBUG: parseM3UPlaylist STARTED =====');
  print('📦 Playlist length: ${playlist.length} characters');
  
  // Show first 500 chars
  print('📄 Playlist preview (first 500 chars):');
  print(playlist.substring(0, playlist.length > 500 ? 500 : playlist.length));
  
  // Check if it starts with #EXTM3U
  if (playlist.trim().startsWith('#EXTM3U')) {
    print('✅ Valid M3U format detected');
  } else {
    print('❌ Not a valid M3U format! First chars: "${playlist.substring(0, 50)}"');
  }
  
  List<String> lines = playlist.split('\n');
  print('📊 Total lines: ${lines.length}');
  
  // Count EXTINF lines
  int extinfCount = lines.where((line) => line.trim().startsWith('#EXTINF:')).length;
  print('📊 EXTINF entries found: $extinfCount');
  
  // Count URLs
  int urlCount = lines.where((line) => line.trim().startsWith('http')).length;
  print('📊 URLs found: $urlCount');
  
  print('📄 ===== DEBUG: parseM3UPlaylist ENDED =====\n');


    // List<String> lines = playlist.split('\n');
    List<Map<String, String>> channels = [];
    Map<String, String>? currentChannel;

    for (String line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF:')) {
        currentChannel = {
          'groupTitle': 'Uncategorized',
          'logo': '',
          'name': 'Unknown Channel',
          'url': '',
          'httpReferrer': '',
          'httpUserAgent': '',
        };

        // Improved Regex to capture attributes more reliably
        RegExp groupRegex = RegExp(r'group-title="([^"]+)"', caseSensitive: false);
        RegExp logoRegex = RegExp(r'tvg-logo="([^"]+)"', caseSensitive: false);
        RegExp epgIdRegex = RegExp(r'tvg-id="([^"]+)"', caseSensitive: false);
        RegExp referrerRegex = RegExp(r'http-referrer="([^"]+)"', caseSensitive: false);
        RegExp uaRegex = RegExp(r'http-user-agent="([^"]+)"', caseSensitive: false);

        var groupMatch = groupRegex.firstMatch(line);
        if (groupMatch != null) {
          currentChannel['groupTitle'] = groupMatch.group(1)!;
        }

        var logoMatch = logoRegex.firstMatch(line);
        if (logoMatch != null) {
          currentChannel['logo'] = logoMatch.group(1)!;
        }

        var epgIdMatch = epgIdRegex.firstMatch(line);
        if (epgIdMatch != null) {
          currentChannel['epgChannelId'] = epgIdMatch.group(1)!;
        }

        var referrerMatch = referrerRegex.firstMatch(line);
        if (referrerMatch != null) {
          currentChannel['httpReferrer'] = referrerMatch.group(1)!;
        }

        var uaMatch = uaRegex.firstMatch(line);
        if (uaMatch != null) {
          currentChannel['httpUserAgent'] = uaMatch.group(1)!;
        }

        // Channel name is after the last comma
        int lastCommaIndex = line.lastIndexOf(',');
        if (lastCommaIndex != -1) {
          currentChannel['name'] = line.substring(lastCommaIndex + 1).trim();
        }

        channels.add(currentChannel);
      } else if (line.startsWith('#EXTVLCOPT:http-referrer=')) {
        currentChannel?['httpReferrer'] =
            line.replaceFirst('#EXTVLCOPT:http-referrer=', '').trim();
      } else if (line.startsWith('#EXTVLCOPT:http-user-agent=')) {
        currentChannel?['httpUserAgent'] =
            line.replaceFirst('#EXTVLCOPT:http-user-agent=', '').trim();
      } else if (line.startsWith('http')) {
        if (currentChannel != null && currentChannel['url']!.isEmpty) {
          currentChannel['url'] = line.trim();
        } else if (currentChannel == null) {
           // Handle case where URL appears without #EXTINF (unlikely but possible)
           channels.add({
            'groupTitle': 'Uncategorized',
            'logo': '',
            'name': 'Untitled',
            'url': line.trim(),
            'httpReferrer': '',
            'httpUserAgent': '',
          });
        }
      }
    }

    return json.encode(channels);
  }

/*  String parseM3UPlaylist(String playlist) {
    List<String> lines = playlist.split('\n');
    List<Map<String, String>> channels = [];
    Map<String, String>? currentChannel;

    for (String line in lines) {
      if (line.startsWith('#EXTINF:')) {
        currentChannel = {};
        currentChannel['groupTitle'] = line.split('group-title="')[1];
        currentChannel['logo'] = line.split('tvg-logo="')[1].split('"')[0];
        currentChannel['name'] = line.split('group-title="')[1].split(',')[1];
        currentChannel['url'] = '';
        channels.add(currentChannel);
      } else if (line.startsWith('http')) {
        currentChannel!['url'] = line;
      }
    }

    return json.encode(channels);
  }*/

  Map<String, dynamic> _organizeProgramsByChannel(jsonResult) {
    if (jsonResult == null) return {};

    var tvData = jsonResult['tv'];
    List<dynamic> channels = tvData['channel'] ?? [];
    List<dynamic> programs = tvData['programme'] ?? [];

    for (var channel in channels) {
      String channelId = channel['@id'];
      if (channelId == null) {
        continue; // Skip channels with null ID
      }
      if (!channelProgramMap.containsKey(channelId)) {
        channelProgramMap[channelId] = {
          'channel': {
            'id': channelId,
            'display-name': channel['display-name']?['\$'] ?? 'No display name',
            'icon': channel['icon']?['@src'] ?? 'No icon'
          },
          'programmes': []
        };
      }
    }

    for (var program in programs) {
      String channelId = program['@channel'];
      if (channelId == null || !channelProgramMap.containsKey(channelId)) {
        continue; // Skip programs with null channel ID or channel ID not in map
      }
      var programInfo = {
        'start': program['@start'] ?? 'No start time',
        'stop': program['@stop'] ?? 'No stop time',
        'title': program['title']?['\$'] ?? 'No title',
        'desc': program['desc']?['\$'] ?? 'No description'
      };

      channelProgramMap[channelId]['programmes'].add(programInfo);
    }

    return channelProgramMap;
  }

  // ✅ ADD THIS HELPER METHOD AT THE END OF FILE
void debugPrintDataStatus() {
  print('\n📊 ===== CURRENT DATA STATUS =====');
  print('🎬 Movies:');
  print('   - Categories count: ${movieDetailData.length}');
  print('   - "All" count: ${movieDetailData["All"]?.length ?? 0}');
  print('   - "Recently Added" count: ${movieDetailData["Recently Added"]?.length ?? 0}');
  print('   - Latest count: ${latestMovieData.length}');
  
  print('📺 Series:');
  print('   - Categories count: ${seriesDetailData.length}');
  print('   - "All" count: ${seriesDetailData["All"]?.length ?? 0}');
  print('   - "Recently Added" count: ${seriesDetailData["Recently Added"]?.length ?? 0}');
  print('   - Latest count: ${latestSeriesData.length}');
  
  print('📡 Live TV:');
  print('   - Categories count: ${liveTvDetailData.length}');
  print('   - "All" count: ${liveTvDetailData["All"]?.length ?? 0}');
  
  print('📋 EPG:');
  print('   - Channel Program Map size: ${channelProgramMapFinal.length}');
  print('📊 ===== END DATA STATUS =====\n');
}

}

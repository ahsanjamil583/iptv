import 'package:dio/dio.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart' as dio;

class NetworkOptimizer {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 10),
  ));
  
  // Cache for API responses
  static final Map<String, CacheEntry> _cache = {};
  
  // Get with caching
  static Future<dio.Response?> getCached({
    required String url,
    Duration cacheDuration = const Duration(minutes: 5),
    Map<String, String>? headers,
  }) async {
    // Check internet first
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) {
      throw Exception('No internet connection');
    }
    
    // Check cache
    final cacheKey = url;
    if (_cache.containsKey(cacheKey)) {
      final entry = _cache[cacheKey]!;
      if (DateTime.now().isBefore(entry.expiryTime)) {
        debugPrint('[Network] Using cached response for: $url');
        return entry.response;
      } else {
        _cache.remove(cacheKey);
      }
    }
    
    // Make network call
    try {
      final response = await _dio.get(
        url,
        options: Options(headers: headers),
      );
      
      // Cache response
      _cache[cacheKey] = CacheEntry(
        response: response,
        expiryTime: DateTime.now().add(cacheDuration),
      );
      
      return response;
    } catch (e) {
      debugPrint('[Network] Error: $e');
      return null;
    }
  }
  
  // Clear cache
  static void clearCache() {
    _cache.clear();
  }
}

class CacheEntry {
  final dio.Response response;
  final DateTime expiryTime;
  
  CacheEntry({required this.response, required this.expiryTime});
}
